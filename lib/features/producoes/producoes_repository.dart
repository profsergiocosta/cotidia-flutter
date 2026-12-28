import 'dart:convert';
import 'package:drift/drift.dart';
import '../../core/database/app_database.dart';

enum EtapaProducao {
  indefinida('A definir'), planejada('Planejada'), produzindo('Em produção'),
  pausada('Em espera'), concluida('Concluída'), publicada('Publicada');
  const EtapaProducao(this.rotulo);
  final String rotulo;
  static EtapaProducao ler(dynamic valor) =>
    values.firstWhere((e) => e.name == valor, orElse: () => indefinida);
}

String normalizarNomeAutor(String nome) {
  const grupos = ['áàâãäå','éèêë','íìîï','óòôõö','úùûü','ç','ñ','ýÿ'];
  const letras = ['a','e','i','o','u','c','n','y'];
  var n = nome.toLowerCase();
  for (var i = 0; i < grupos.length; i++) {
    n = n.replaceAll(RegExp('[${grupos[i]}]'), letras[i]);
  }
  return n.replaceAll(RegExp(r'[\u0300-\u036f]'), '')
    .replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

Map<String,dynamic> _map(dynamic v) => v is Map<String,dynamic> ? v : <String,dynamic>{};

class DadosProducao {
  DadosProducao(Map<String,dynamic> extras)
    : nomeAutor = extras['autor_local'] is String ? extras['autor_local'] as String : '',
      _metadados = _map(extras['itens']), _etapas = _map(extras['producao_estados']);
  final String nomeAutor;
  final Map<String,dynamic> _metadados, _etapas;

  EtapaProducao etapa(ItemLocal item) => EtapaProducao.ler(_etapas[item.id]);
  List<String> autores(String id) {
    final autores = _map(_metadados[id])['autores'];
    if (autores is! List) return [];
    return autores.whereType<Map<String,dynamic>>().map((a) =>
      [a['nome'],a['sobrenome']].whereType<String>().join(' ').trim())
      .where((a) => a.isNotEmpty).toList();
  }
  List<ItemLocal> sugerir(Iterable<ItemLocal> itens) {
    final nome = normalizarNomeAutor(nomeAutor);
    if (nome.isEmpty) return [];
    return itens.where((i) => !i.producao && autores(i.id).any((a) =>
      normalizarNomeAutor(a) == nome)).toList();
  }
}

class ProducoesRepository {
  ProducoesRepository(this.db);
  final AppDatabase db;

  Map<String,dynamic> _ler(DadosWebLocal? r) => r == null ? {} :
    _map(jsonDecode(r.json));
  Stream<DadosProducao> observar() => db.select(db.dadosWeb).watchSingleOrNull()
    .map((r) => DadosProducao(_ler(r)));
  Future<Map<String,dynamic>> _extras() async => _ler(await db.select(db.dadosWeb).getSingleOrNull());
  Future<void> _guardar(Map<String,dynamic> extras) => db.into(db.dadosWeb).insertOnConflictUpdate(
    DadosWebCompanion.insert(id: const Value(1), json: jsonEncode(extras))).then((_) {});

  Future<void> definirAutor(String nome) => db.transaction(() async {
    final n = nome.trim();
    if (n.length > 200 || (n.isNotEmpty && normalizarNomeAutor(n).isEmpty)) {
      throw const FormatException('Informe um nome válido, de até 200 caracteres.');
    }
    final extras = await _extras();
    extras['autor_local'] = n;
    await _guardar(extras);
  });

  Future<void> marcar(String id, EtapaProducao? etapa) => db.transaction(() async {
    final extras = await _extras();
    final etapas = _map(extras['producao_estados']);
    final n = await (db.update(db.itens)..where((t) => t.id.equals(id)))
      .write(ItensCompanion(producao: Value(etapa != null)));
    if (n != 1) throw const FormatException('Item não encontrado.');
    if (etapa == null) {
      etapas.remove(id);
    } else {
      etapas[id] = etapa.name;
    }
    extras['producao_estados'] = etapas;
    await _guardar(extras);
  });

  /// Confirma somente os itens selecionados que ainda correspondem ao nome.
  /// Não altera o estado de estudo, progresso, notas ou histórico.
  Future<void> confirmar(Iterable<String> ids) => db.transaction(() async {
    final extras = await _extras();
    final dados = DadosProducao(extras);
    final candidatos = dados.sugerir(await db.select(db.itens).get()).map((i) => i.id).toSet();
    final selecionados = ids.toSet().intersection(candidatos);
    final etapas = _map(extras['producao_estados']);
    for (final id in selecionados) {
      await (db.update(db.itens)..where((t) => t.id.equals(id)))
        .write(const ItensCompanion(producao: Value(true)));
      etapas[id] = EtapaProducao.indefinida.name;
    }
    extras['producao_estados'] = etapas;
    await _guardar(extras);
  });
}
