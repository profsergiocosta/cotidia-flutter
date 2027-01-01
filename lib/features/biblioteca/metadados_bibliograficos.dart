import 'regras_item.dart';

const camposMeta = {'autores','onde','editora','titulo_obra','volume','numero','paginas','edicao','paginas_total'};
const categoriasPublicacao = {
  'periodico':'Periódico', 'evento':'Evento', 'editora':'Editora',
  'plataforma':'Plataforma', 'instituicao':'Instituição', 'organizacao':'Organização',
};

Map<String,dynamic> objetoMeta(dynamic v) => v is Map<String,dynamic> ? v : <String,dynamic>{};
String textoMeta(dynamic v) => v is String ? v : v is num ? v.toString() : '';
String nomeVeiculo(dynamic v) => textoMeta(objetoMeta(v)['nome']);
List<Map<String,dynamic>> autoresMeta(dynamic v) => v is List
  ? v.whereType<Map<String,dynamic>>().map((a) => Map<String,dynamic>.of(a)).toList() : [];
String nomeAutor(Map<String,dynamic> a) =>
  [textoMeta(a['nome']), textoMeta(a['sobrenome'])].where((s)=>s.isNotEmpty).join(' ');

String categoriaSugerida(TipoItem tipo) => switch (tipo) {
  TipoItem.artigo => 'periodico',
  TipoItem.livro || TipoItem.capitulo => 'editora',
  TipoItem.tese => 'instituicao',
  TipoItem.palestra => 'evento',
  TipoItem.documentacao => 'organizacao',
  _ => 'plataforma',
};

/// Consultas preenchem apenas espaços vazios; as edições explícitas prevalecem.
Map<String,dynamic> preencherMetadados(Map<String,dynamic> existentes, Map<String,dynamic> novos) {
  final r = {...existentes};
  for (final e in novos.entries) {
    final v = r[e.key];
    if (v == null || v == '' || (v is List && v.isEmpty)) r[e.key] = e.value;
  }
  return r;
}

Map<String,dynamic> aplicarEdicaoMeta(Map<String,dynamic> base, Map<String,dynamic> edicao) {
  final r = {...base};
  for (final e in edicao.entries) {
    if (e.value == null) { r.remove(e.key); } else { r[e.key] = e.value; }
  }
  return r;
}

void validarEdicaoMeta(Map<String,dynamic> edicao) {
  String validarTexto(dynamic v, int max) {
    if (v is! String || v.length > max) {
      throw FormatException('Texto bibliográfico inválido (limite de $max caracteres).');
    }
    return v;
  }
  for (final e in edicao.entries) {
    if (!camposMeta.contains(e.key) && e.key != 'ano' && e.key != 'grau') {
      throw const FormatException('Campo bibliográfico desconhecido.');
    }
    final v = e.value;
    if (v == null) continue;
    switch (e.key) {
      case 'ano':
        if (v is! int || v < 1 || v > 3000) throw const FormatException('Ano inválido.');
      case 'grau':
        if (!['','mestrado','doutorado'].contains(v)) throw const FormatException('Grau inválido.');
      case 'paginas_total':
        if (v is! int || v < 1 || v > 100000) throw const FormatException('Total de páginas inválido.');
      case 'autores':
        if (v is! List || v.length > 200) throw const FormatException('Use até 200 autores.');
        for (final a in v) {
          if (a is! Map<String,dynamic>) throw const FormatException('Autor inválido.');
          validarTexto(a['nome'] ?? '',200);
          if (validarTexto(a['sobrenome'],200).trim().isEmpty) throw const FormatException('Informe o sobrenome ou nome institucional.');
          final orcid = a['orcid'];
          if (orcid != null && orcid != '' && (orcid is! String ||
              !RegExp(r'^\d{4}-\d{4}-\d{4}-\d{3}[\dX]$').hasMatch(orcid))) {
            throw const FormatException('ORCID inválido. Use o formato 0000-0000-0000-000X.');
          }
        }
      case 'onde' || 'editora':
        if (v is! Map<String,dynamic> || validarTexto(v['nome'],300).trim().isEmpty ||
            !categoriasPublicacao.containsKey(v['categoria'])) {
          throw const FormatException('Publicação inválida.');
        }
      default:
        validarTexto(v,e.key == 'titulo_obra' ? 500 : 30);
    }
  }
}
