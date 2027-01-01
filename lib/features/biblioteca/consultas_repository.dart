import 'dart:convert';
import 'package:drift/drift.dart';
import '../../core/database/app_database.dart';
import 'biblioteca_repository.dart';
import 'link_item.dart';
import 'regras_item.dart';

/// Uma consulta registra o que foi utilizado durante o estudo, não uma citação.
class ConsultaLocal {
  const ConsultaLocal({required this.de, this.para, this.url = '',
    this.titulo = '', this.nota = '', this.criadaEm});
  final String de, url, titulo, nota;
  final String? para, criadaEm;

  static ConsultaLocal? ler(dynamic raw) {
    if (raw is! Map || raw['de'] is! String ||
        (raw['para'] != null && raw['para'] is! String)) {
      return null;
    }
    String texto(String chave) => raw[chave] is String ? raw[chave] as String : '';
    final de = raw['de'] as String;
    final para = raw['para'] as String?;
    final url = texto('url');
    if (de.isEmpty || para == de || para == '' ||
        (para == null && (urlDeEstudo(url) == null || url.length > 1000))) {
      return null;
    }
    return ConsultaLocal(de: de, para: para, url: url,
      titulo: texto('titulo'), nota: texto('nota'),
      criadaEm: raw['criada_em'] is String ? raw['criada_em'] as String : null);
  }

  Map<String, dynamic> toJson() => {'de': de, 'para': para,
    'url': url, 'titulo': titulo, 'nota': nota, 'criada_em': criadaEm};
  bool mesmaConsulta(ConsultaLocal outra) => de == outra.de && para == outra.para &&
      (para != null || url == outra.url);
  String get rotulo => titulo.isEmpty ? url : titulo;
}

List<ConsultaLocal> consultasLocais(Map<String, dynamic> extras) {
  final lista = extras['consultas'];
  final resultado = <ConsultaLocal>[];
  if (lista is List) {
    for (final raw in lista) {
      final c = ConsultaLocal.ler(raw);
      if (c != null && !resultado.any(c.mesmaConsulta)) resultado.add(c);
    }
  }
  return resultado;
}

class ConsultasRepository {
  ConsultasRepository(this.db, {DateTime Function()? clock}) : clock = clock ?? DateTime.now;
  final AppDatabase db;
  final DateTime Function() clock;

  Stream<List<ConsultaLocal>> observar() => db.select(db.dadosWeb).watchSingleOrNull()
      .map((r) => r == null ? <ConsultaLocal>[] :
        consultasLocais(jsonDecode(r.json) as Map<String, dynamic>));

  Future<T> _alterar<T>(Future<T> Function(List<ConsultaLocal>, List<ItemLocal>) acao) =>
    db.transaction(() async {
      final atual = await db.select(db.dadosWeb).getSingleOrNull();
      final extras = atual == null ? <String, dynamic>{} : jsonDecode(atual.json) as Map<String, dynamic>;
      final lista = consultasLocais(extras);
      final resultado = await acao(lista, await db.select(db.itens).get());
      extras['consultas'] = lista.map((c) => c.toJson()).toList();
      await db.into(db.dadosWeb).insertOnConflictUpdate(DadosWebCompanion.insert(
        id: const Value(1), json: jsonEncode(extras)));
      return resultado;
    });

  Future<void> adicionar({required String de, String? para, String url = '',
    String titulo = '', String nota = ''}) => _alterar<void>((lista, itens) async {
      url = url.trim(); titulo = titulo.trim(); nota = nota.trim();
      if (!itens.any((i) => i.id == de) || (para != null &&
          (para == de || !itens.any((i) => i.id == para)))) {
        throw const FormatException('Escolha um item diferente e existente.');
      }
      if (para == null && (url.length > 1000 || urlDeEstudo(url) == null)) {
        throw const FormatException('Informe um endereço HTTP ou HTTPS válido (até 1000 caracteres).');
      }
      if (titulo.length > 300 || nota.length > 300) {
        throw const FormatException('Título e nota devem ter até 300 caracteres.');
      }
      final c = ConsultaLocal(de: de, para: para, url: para == null ? url : '',
        titulo: para == null ? titulo : '', nota: nota, criadaEm: clock().toUtc().toIso8601String());
      if (lista.any(c.mesmaConsulta)) throw const FormatException('Esta consulta já existe.');
      lista.add(c);
    });

  Future<void> editarNota(ConsultaLocal consulta, String nota) =>
    _alterar<void>((lista, _) async {
      nota = nota.trim();
      if (nota.length > 300) throw const FormatException('Nota: até 300 caracteres.');
      final indice = lista.indexWhere(consulta.mesmaConsulta);
      if (indice < 0) throw const FormatException('Consulta não encontrada.');
      final c = lista[indice];
      lista[indice] = ConsultaLocal(de: c.de, para: c.para, url: c.url,
        titulo: c.titulo, nota: nota, criadaEm: c.criadaEm);
    });

  Future<void> remover(ConsultaLocal consulta) => _alterar<void>((lista, _) async {
    lista.removeWhere(consulta.mesmaConsulta);
  });

  /// Só cria um item por solicitação explícita. Reutiliza URL já cadastrada
  /// quando há exatamente um item correspondente; mantém a nota da consulta.
  Future<String> converter(ConsultaLocal consulta, TipoItem tipo, String titulo) =>
    _alterar<String>((lista, itens) async {
      final indice = lista.indexWhere(consulta.mesmaConsulta);
      if (indice < 0 || consulta.para != null) {
        throw const FormatException('Consulta avulsa não encontrada.');
      }
      final c = lista[indice];
      final candidatos = itens.where((i) => i.url.trim() == c.url).toList();
      if (candidatos.length > 1 || candidatos.any((i) => i.id == c.de)) {
        throw const FormatException('Já há itens com este endereço. Use Ligar item.');
      }
      final id = candidatos.isNotEmpty ? candidatos.single.id :
        await BibliotecaRepository(db).salvar(titulo: titulo, tipo: tipo,
          status: StatusItem.queroEstudar, url: c.url);
      final novo = ConsultaLocal(de: c.de, para: id, nota: c.nota, criadaEm: c.criadaEm);
      if (lista.any(novo.mesmaConsulta)) {
        throw const FormatException('Este item já está ligado. A consulta avulsa foi mantida.');
      }
      lista[indice] = novo;
      return id;
    });
}
