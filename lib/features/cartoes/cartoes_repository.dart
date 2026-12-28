import 'dart:math' as math;
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../core/database/app_database.dart';
import '../biblioteca/regras_item.dart';
import '../colecoes/colecoes_repository.dart';
import 'leitner.dart';

const idPraticaRevisao = 'cotidia:revisao-cartoes';
const prefixoNotaRevisao = 'Cartões revisados hoje:';

class CartaoComTopicos {
  const CartaoComTopicos(this.cartao, this.topicos);
  final CartaoLocal cartao;
  final List<String> topicos;
}

String chaveCartao(String frente) => frente.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
bool venceHoje(CartaoLocal c, DateTime hoje) =>
    c.proximaRevisao == null || c.proximaRevisao!.compareTo(dataCivil(hoje)) <= 0;

List<CartaoComTopicos> selecionarRodada(List<CartaoComTopicos> lista, DateTime hoje,
    {bool todos = false}) {
  final ordem = lista.where((c) => todos || venceHoje(c.cartao, hoje)).toList()
    ..sort((a, b) {
      final d1 = a.cartao.proximaRevisao;
      final d2 = b.cartao.proximaRevisao;
      if (d1 == null && d2 != null) return 1;
      if (d1 != null && d2 == null) return -1;
      final d = d1 == null ? 0 : d1.compareTo(d2!);
      return d == 0 ? a.cartao.criadoEm.compareTo(b.cartao.criadoEm) : d;
    });
  return ordem.take(20).toList();
}

class CartoesRepository {
  CartoesRepository(this.db, {DateTime Function()? clock}) : clock = clock ?? DateTime.now;
  final AppDatabase db;
  final DateTime Function() clock;

  Stream<List<CartaoComTopicos>> observar() {
    final query = db.select(db.cartoes).join([
      leftOuterJoin(db.cartaoTopicos, db.cartaoTopicos.cartaoId.equalsExp(db.cartoes.id)),
    ])..orderBy([OrderingTerm.desc(db.cartoes.criadoEm), OrderingTerm.asc(db.cartaoTopicos.nome)]);
    return query.watch().map((rows) {
      final mapa = <String, CartaoComTopicos>{};
      for (final row in rows) {
        final c = row.readTable(db.cartoes);
        final t = row.readTableOrNull(db.cartaoTopicos);
        final grupo = mapa.putIfAbsent(c.id, () => CartaoComTopicos(c, []));
        if (t != null) grupo.topicos.add(t.nome);
      }
      return mapa.values.toList();
    });
  }

  Future<String> salvar({String? id, required String frente, String verso = '',
      String exemplo = '', String referencia = '', String? itemId,
      List<String> topicos = const [], String? colecaoId, bool alterarColecao = false}) => db.transaction(() async {
    if(colecaoId!=null && !(await ColecoesRepository(db).listar()).any((c)=>c.id==colecaoId)) {
      throw const FormatException('Coleção não encontrada.');
    }
    frente = frente.trim();
    verso = verso.trim();
    exemplo = exemplo.trim();
    referencia = referencia.trim();
    if (frente.isEmpty || frente.length > 500) {
      throw const FormatException('A frente precisa ter de 1 a 500 caracteres.');
    }
    if (verso.length > 5000 || exemplo.length > 5000 || referencia.length > 100) {
      throw const FormatException('Texto acima do limite permitido.');
    }
    final nomes = topicos.map((t) => t.trim().toLowerCase()).where((t) => t.isNotEmpty).toSet();
    if (nomes.any((t) => t.length > 80) || nomes.length > 30) {
      throw const FormatException('Use até 30 tópicos com até 80 caracteres cada.');
    }
    final chave = chaveCartao(frente);
    final igual = await (db.select(db.cartoes)..where((t) => t.chave.equals(chave))).getSingleOrNull();
    if (igual != null && igual.id != id) {
      throw const FormatException('Você já tem um cartão com essa frente.');
    }
    final agora = clock().toUtc();
    final cid = id ?? const Uuid().v4();
    final dados = CartoesCompanion(
      id: Value(cid), frente: Value(frente), verso: Value(verso), exemplo: Value(exemplo),
      referencia: Value(referencia), itemId: Value(itemId), chave: Value(chave),
      colecaoId: alterarColecao || colecaoId!=null ? Value(colecaoId) : const Value.absent(),
      criadoEm: id == null ? Value(agora) : const Value.absent(), atualizadoEm: Value(agora));
    if (id == null) {
      await db.into(db.cartoes).insert(dados);
    } else {
      final n = await (db.update(db.cartoes)..where((t) => t.id.equals(cid))).write(dados);
      if (n != 1) throw StateError('Cartão não encontrado.');
      await (db.delete(db.cartaoTopicos)..where((t) => t.cartaoId.equals(cid))).go();
    }
    for (final nome in nomes) {
      await db.into(db.cartaoTopicos).insert(CartaoTopicosCompanion.insert(cartaoId: cid, nome: nome));
    }
    return cid;
  });

  Future<void> remover(String id) async {
    await (db.delete(db.cartoes)..where((t) => t.id.equals(id))).go();
  }

  Future<bool> responder(String id, bool sabia, {required DateTime quando}) => db.transaction(() async {
    final c = await (db.select(db.cartoes)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (c == null) throw StateError('Cartão não encontrado.');
    final instante = DateTime.fromMillisecondsSinceEpoch(
      quando.millisecondsSinceEpoch ~/ 1000 * 1000, isUtc: true);
    if (c.revisadoEm != null && !instante.isAfter(c.revisadoEm!)) return false;
    final agenda = responderCartao(c.caixa, sabia, quando.toLocal());
    await (db.update(db.cartoes)..where((t) => t.id.equals(id))).write(CartoesCompanion(
      caixa: Value(agenda.caixa), proximaRevisao: Value(agenda.proximaRevisao),
      revisadoEm: Value(instante)));
    return true;
  });

  // Uma rodada ativa conta uma vez. A sessão diária é única.
  Future<int> registrarTempo(String rodadaId, int segundos, {required DateTime quando}) =>
    db.transaction(() async {
      final anterior = await (db.select(db.rodadasRevisao)..where((t) => t.id.equals(rodadaId))).getSingleOrNull();
      if (anterior != null || segundos < 30) return 0;
      final timer = await db.select(db.cronometros).getSingleOrNull();
      if (timer?.trechoUtc != null) return 0;
      final dia = dataCivil(quando.toLocal());
      final minutos = math.max(1, (math.min(segundos, 7200) / 60).round());
      final item = await (db.select(db.itens)..where((t) => t.id.equals(idPraticaRevisao))).getSingleOrNull();
      if (item == null) {
        await db.into(db.itens).insert(ItensCompanion.insert(
          id: idPraticaRevisao, titulo: 'Revisão de cartões', tipo: const Value('pratica'),
          status: const Value('estudando'), iniciadoEm: Value(dia),
          criadoEm: quando.toUtc(), atualizadoEm: quando.toUtc()));
      }
      final sessaoId = 'revisao:$dia';
      final sessao = await (db.select(db.sessoes)..where((t) => t.id.equals(sessaoId))).getSingleOrNull();
      final revisados = (await db.select(db.cartoes).get()).where((c) =>
        c.revisadoEm != null && dataCivil(c.revisadoEm!.toLocal()) == dia).toList();
      final ids = revisados.map((c) => c.id).toSet();
      final topicos = await db.select(db.cartaoTopicos).get();
      final contagem = <String, int>{};
      for (final id in ids) {
        final nomes = topicos.where((t) => t.cartaoId == id).map((t) => t.nome).toList();
        for (final nome in nomes.isEmpty ? ['sem tópico'] : nomes) {
          contagem.update(nome, (n) => n + 1, ifAbsent: () => 1);
        }
      }
      final partes = contagem.entries.toList()..sort((a, b) {
        final n = b.value.compareTo(a.value);
        return n == 0 ? a.key.compareTo(b.key) : n;
      });
      final nota = '$prefixoNotaRevisao ${ids.length} (${partes.take(5).map((e) => '${e.key} ${e.value}').join(', ')}${partes.length > 5 ? ', outros' : ''}).';
      final total = math.min(720, (sessao?.minutos ?? 0) + minutos);
      if (sessao == null) {
        await db.into(db.sessoes).insert(SessoesCompanion.insert(
          id: sessaoId, itemId: idPraticaRevisao, data: dia, minutos: total,
          nota: Value(nota), criadaEm: quando.toUtc(),
          inicioUtc: Value(quando.toUtc().subtract(Duration(minutes: minutos)))));
      } else {
        await (db.update(db.sessoes)..where((t) => t.id.equals(sessaoId))).write(
          SessoesCompanion(minutos: Value(total), nota: sessao.nota.isEmpty ||
              sessao.nota.startsWith(prefixoNotaRevisao) ? Value(nota) : const Value.absent()));
      }
      await db.into(db.rodadasRevisao).insert(RodadasRevisaoCompanion.insert(
        id: rodadaId, criadaEm: quando.toUtc()));
      return total - (sessao?.minutos ?? 0);
    });
}
