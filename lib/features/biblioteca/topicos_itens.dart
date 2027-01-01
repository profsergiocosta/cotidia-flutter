import 'dart:convert';

/// Mesmo formato e limites dos tópicos na exportação Web.
List<String> normalizarTopicosItens(Iterable<String> valores) {
  final nomes = valores.map((v) => v.trim().toLowerCase())
    .where((v) => v.isNotEmpty).toSet();
  if (nomes.length > 50 || nomes.any((v) => v.length > 80)) {
    throw const FormatException('Até 50 tópicos de 80 caracteres por item.');
  }
  return nomes.toList()..sort();
}

Map<String, List<String>> lerTopicosItens(String? json) {
  if (json == null) return {};
  final dados = jsonDecode(json);
  final registros = dados is Map ? dados['registros'] : null;
  if (registros is! Map) return {};
  final resultado = <String, List<String>>{};
  for (final e in registros.entries) {
    if (e.key is String && e.value is Map && e.value['topicos'] is List) {
      resultado[e.key as String] = (e.value['topicos'] as List).whereType<String>()
        .map((v) => v.trim().toLowerCase()).where((v) => v.isNotEmpty).toSet().toList()..sort();
    }
  }
  return resultado;
}

bool atendeFiltrosOrganizacao({required Iterable<String> topicosItem,
    required Iterable<String> colecoesItem, required Set<String> topicos,
    required Set<String> colecoes}) =>
  (topicos.isEmpty || topicosItem.any(topicos.contains)) &&
  (colecoes.isEmpty || colecoesItem.any(colecoes.contains));
