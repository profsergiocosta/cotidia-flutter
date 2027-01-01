import 'dart:convert';
import 'package:drift/drift.dart';
import '../../core/database/app_database.dart';
import 'regras_item.dart';

/// Obras citadas são metadados; não são itens da biblioteca.
class ReferenciaLocal {
  const ReferenciaLocal({required this.item, required this.texto, this.doi,
    this.titulo = '', this.alvo, this.manual = false});
  final String item, texto, titulo;
  final String? doi, alvo;
  final bool manual;

  static String? doiValido(dynamic valor) {
    if (valor is! String || valor.length > 200) return null;
    try { return normalizarDoi(valor); } on FormatException { return null; }
  }

  static ReferenciaLocal? ler(dynamic v) {
    if (v is! Map<String, dynamic> || v['item'] is! String ||
        v['texto'] is! String || (v['texto'] as String).length > 4000 ||
        (v['titulo'] != null && (v['titulo'] is! String || (v['titulo'] as String).length > 500)) ||
        (v['alvo'] != null && v['alvo'] is! String)) {
      return null;
    }
    final doi = doiValido(v['doi']);
    final texto = (v['texto'] as String).trim();
    final titulo = (v['titulo'] as String? ?? '').trim();
    if (doi == null && texto.isEmpty && titulo.isEmpty) return null;
    return ReferenciaLocal(item: v['item'] as String, texto: texto, doi: doi,
      titulo: titulo, alvo: v['alvo'] as String?, manual: v['manual'] == true);
  }

  Map<String, dynamic> toJson() => {'item': item, 'texto': texto, 'titulo': titulo,
    'doi': doi, 'alvo': alvo, 'manual': manual};
  String get chave => '$item|${doi ?? (alvo != null ? 'id:$alvo' : 'texto:$texto|$titulo')}';

  ItemLocal? vinculado(List<ItemLocal> itens) {
    for (final i in itens) {
      if (i.id != item && ((alvo != null && i.id == alvo) || (doi != null && i.doi == doi))) return i;
    }
    return null;
  }
}

List<ReferenciaLocal> referenciasLocais(Map<String, dynamic> extras) {
  final lista = extras['referencias'];
  return lista is List ? lista.map(ReferenciaLocal.ler).whereType<ReferenciaLocal>().toList() : [];
}

/// Atualiza só as referências obtidas do Crossref, preservando as manuais.
void substituirReferenciasCrossref(Map<String, dynamic> extras, String item,
    List<Map<String, dynamic>> dados, String? doiFonte) {
  final refs = referenciasLocais(extras).where((r) => r.item != item || r.manual).toList();
  final chaves = refs.map((r) => r.chave).toSet();
  for (final d in dados) {
    final r = ReferenciaLocal.ler({...d, 'item': item, 'manual': false, 'alvo': null});
    if (r != null && (r.doi == null || r.doi != doiFonte) && chaves.add(r.chave)) refs.add(r);
  }
  extras['referencias'] = refs.map((r) => r.toJson()).toList();
}

class ReferenciasRepository {
  ReferenciasRepository(this.db);
  final AppDatabase db;

  Stream<List<ReferenciaLocal>> observar() => db.select(db.dadosWeb).watchSingleOrNull()
    .map((r) => r == null ? <ReferenciaLocal>[] :
      referenciasLocais(jsonDecode(r.json) as Map<String, dynamic>));

  Future<void> _alterar(void Function(Map<String, dynamic>, List<ItemLocal>) acao) =>
    db.transaction(() async {
      final atual = await db.select(db.dadosWeb).getSingleOrNull();
      final extras = atual == null ? <String, dynamic>{} : jsonDecode(atual.json) as Map<String, dynamic>;
      acao(extras, await db.select(db.itens).get());
      await db.into(db.dadosWeb).insertOnConflictUpdate(DadosWebCompanion.insert(
        id: const Value(1), json: jsonEncode(extras)));
    });

  Future<void> atualizar(String item, String doi, List<Map<String, dynamic>> dados) =>
    _alterar((extras, itens) {
      if (!itens.any((i) => i.id == item && i.doi == doi)) {
        throw const FormatException('O DOI do item mudou. Abra novamente as referências.');
      }
      substituirReferenciasCrossref(extras, item, dados, doi);
    });

  Future<void> ligar(String item, String alvo) => _alterar((extras, itens) {
    if (item == alvo || !itens.any((i) => i.id == item)) {
      throw const FormatException('Não é possível ligar este item.');
    }
    final candidatos = itens.where((i) => i.id == alvo);
    if (candidatos.isEmpty) throw const FormatException('Item não encontrado.');
    final i = candidatos.single;
    final refs = referenciasLocais(extras);
    if (refs.any((r) => r.item == item && r.vinculado(itens)?.id == alvo)) {
      throw const FormatException('O item já está nas referências.');
    }
    refs.add(ReferenciaLocal(item: item, texto: i.titulo, titulo: i.titulo,
      doi: i.doi, alvo: i.id, manual: true));
    extras['referencias'] = refs.map((r) => r.toJson()).toList();
  });

  Future<void> desligar(ReferenciaLocal r) => _alterar((extras, _) {
    extras['referencias'] = referenciasLocais(extras)
      .where((v) => !v.manual || v.chave != r.chave).map((v) => v.toJson()).toList();
  });
}
