import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'regras_item.dart';
import 'referencias_repository.dart';

String _texto(dynamic v, [int max = 200]) {
  final s = v is String ? v.trim() : '';
  return s.length > max ? s.substring(0, max) : s;
}
Map<String, dynamic> _obj(dynamic v) => v is Map<String, dynamic> ? v : {};
List<dynamic> _lista(dynamic v) => v is List ? v : [];
String _primeiro(dynamic v) => _lista(v).isEmpty ? '' : _texto(_lista(v).first, 500);
int? _ano(dynamic v) {
  final m = RegExp(r'\b[12]\d{3}\b').firstMatch(v.toString());
  return m == null ? null : int.tryParse(m.group(0)!);
}
int? _paginas(dynamic v) => v is int && v > 0 && v <= 1000000 ? v : null;
Map<String, dynamic> _autor(String nome) {
  final partes = nome.trim().split(RegExp(r'\s+'));
  return {'nome': _texto(partes.take(partes.length - 1).join(' ')),
    'sobrenome': _texto(partes.last), 'orcid': null};
}

class DadosBibliograficos {
  const DadosBibliograficos({required this.titulo, required this.fonte,
    required this.tipo, this.ano, this.paginas, this.url = '', this.capa,
    this.metadados = const {}, this.referencias});
  final String titulo, fonte, url;
  final TipoItem tipo;
  final int? ano, paginas;
  final Uri? capa;
  final Map<String, dynamic> metadados;
  final List<Map<String, dynamic>>? referencias;
  List<String> get autores => _lista(metadados['autores']).map((a) {
    final m = _obj(a);
    return [m['nome'], m['sobrenome']].whereType<String>().join(' ').trim();
  }).where((a) => a.isNotEmpty).toList();
}

Uri? _capa(dynamic v) {
  final uri = Uri.tryParse(_texto(v, 2000));
  if (uri == null || !['http', 'https'].contains(uri.scheme) ||
      !['covers.openlibrary.org', 'books.google.com', 'books.googleusercontent.com'].contains(uri.host) ||
      uri.userInfo.isNotEmpty || uri.hasPort) {
    return null;
  }
  return uri.replace(scheme: 'https');
}

Map<String, dynamic> _veiculo(String nome, String categoria) =>
  {'nome': _texto(nome), 'categoria': categoria};

DadosBibliograficos? lerOpenLibrary(Map<String, dynamic> json, String isbn) {
  final b = _obj(json['ISBN:$isbn']);
  final titulo = _texto(b['title'], 500);
  if (titulo.isEmpty) return null;
  final autores = _lista(b['authors']).map((a) => _texto(_obj(a)['name'], 400))
    .where((a) => a.isNotEmpty).map(_autor).toList();
  final editoras = _lista(b['publishers']);
  final editora = editoras.isEmpty ? '' : _texto(_obj(editoras.first)['name']);
  final paginas = _paginas(b['number_of_pages']);
  final cover = _obj(b['cover']);
  return DadosBibliograficos(titulo: titulo, fonte: 'Open Library', tipo: TipoItem.livro,
    ano: _ano(b['publish_date']), paginas: paginas, url: _texto(b['url'], 2000),
    capa: _capa(cover['large'] ?? cover['medium'] ?? cover['small']),
    metadados: {if (autores.isNotEmpty) 'autores': autores,
      if (editora.isNotEmpty) 'editora': _veiculo(editora, 'editora'),
      'paginas_total': ?paginas});
}

DadosBibliograficos? lerGoogleBooks(Map<String, dynamic> json, String isbn) {
  for (final raw in _lista(json['items'])) {
    final b = _obj(_obj(raw)['volumeInfo']);
    final ids = _lista(b['industryIdentifiers']);
    final exato = ids.any((id) {
      try { return normalizarIsbn(_texto(_obj(id)['identifier'])) == isbn; }
      on FormatException { return false; }
    });
    final titulo = _texto(b['title'], 500);
    if (!exato || titulo.isEmpty) continue;
    final autores = _lista(b['authors']).whereType<String>().where((a) => a.trim().isNotEmpty)
      .map(_autor).toList();
    final editora = _texto(b['publisher']);
    final paginas = _paginas(b['pageCount']);
    final imagens = _obj(b['imageLinks']);
    return DadosBibliograficos(titulo: titulo, fonte: 'Google Books', tipo: TipoItem.livro,
      ano: _ano(b['publishedDate']), paginas: paginas, url: _texto(b['infoLink'], 2000),
      capa: _capa(imagens['thumbnail'] ?? imagens['smallThumbnail']),
      metadados: {if (autores.isNotEmpty) 'autores': autores,
        if (editora.isNotEmpty) 'editora': _veiculo(editora, 'editora'),
        'paginas_total': ?paginas});
  }
  return null;
}

/// A resposta do próprio DOI contém as citações; não consulta cada obra citada.
List<Map<String, dynamic>> lerReferenciasCrossref(dynamic valor) {
  final saida = <Map<String, dynamic>>[];
  for (final raw in _lista(valor)) {
    final r = _obj(raw);
    final doi = ReferenciaLocal.doiValido(r['DOI']);
    final titulo = _texto(r['article-title'] ?? r['volume-title'], 500);
    final livre = _texto(r['unstructured'], 4000);
    final texto = livre.isNotEmpty ? livre : [
      _texto(r['author'], 500), titulo, _texto(r['journal-title'], 500),
      _texto(r['year'], 20), _texto(r['volume'], 80), _texto(r['first-page'], 80),
    ].where((s) => s.isNotEmpty).join('. ');
    if (doi != null || texto.isNotEmpty) {
      saida.add({'doi': doi, 'titulo': titulo, 'texto': texto});
    }
  }
  return saida;
}

DadosBibliograficos? lerCrossref(Map<String, dynamic> json, String doi) {
  final b = _obj(json['message']);
  final titulo = _primeiro(b['title']);
  if (titulo.isEmpty || _texto(b['DOI']).toLowerCase() != doi) return null;
  final tipo = switch (b['type']) {
    'book' || 'monograph' || 'edited-book' => TipoItem.livro,
    'book-chapter' => TipoItem.capitulo,
    'dissertation' => TipoItem.tese,
    'journal-article' || 'proceedings-article' || 'posted-content' => TipoItem.artigo,
    _ => TipoItem.outro,
  };
  final autores = <Map<String, dynamic>>[];
  for (final raw in _lista(b['author'])) {
    final a = _obj(raw);
    var sobrenome = _texto(a['family']);
    if (sobrenome.isEmpty) sobrenome = _texto(a['name']);
    if (sobrenome.isEmpty) continue;
    autores.add({'nome': _texto(a['given']), 'sobrenome': sobrenome, 'orcid': null});
  }
  final editora = _texto(b['publisher']);
  final onde = _primeiro(b['container-title']);
  final partes = _lista(_obj(b['published'] ?? b['issued'])['date-parts']);
  final data = partes.isEmpty ? <dynamic>[] : _lista(partes.first);
  return DadosBibliograficos(titulo: titulo, fonte: 'Crossref', tipo: tipo,
    ano: data.isEmpty ? null : _ano(data.first), url: 'https://doi.org/$doi',
    referencias: lerReferenciasCrossref(b['reference']),
    metadados: {if (autores.isNotEmpty) 'autores': autores,
      if (editora.isNotEmpty) 'editora': _veiculo(editora, 'editora'),
      if (onde.isNotEmpty && tipo == TipoItem.artigo)
        'onde': _veiculo(onde, b['type'] == 'proceedings-article' ? 'evento' : 'periodico'),
      if (onde.isNotEmpty && tipo == TipoItem.capitulo) 'titulo_obra': onde,
      if (_texto(b['volume']).isNotEmpty) 'volume': _texto(b['volume'], 50),
      if (_texto(b['issue']).isNotEmpty) 'numero': _texto(b['issue'], 50),
      if (_texto(b['page']).isNotEmpty) 'paginas': _texto(b['page'], 100)});
}

/// Cada chamada é iniciada pelo usuário. Não envia registros, notas ou imagens da câmera.
class ConsultaBibliografica {
  Future<Uint8List?> _get(Uri uri, int limite) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      return await (() async {
        final req = await client.getUrl(uri);
        req.followRedirects = false;
        req.headers.set(HttpHeaders.userAgentHeader, 'Cotidia/1.1 (consulta bibliografica)');
        final res = await req.close();
        if (res.statusCode == 404) return null;
        if (res.statusCode != 200 || res.contentLength > limite) {
          throw const FormatException('Serviço indisponível ou resposta muito grande.');
        }
        final bytes = BytesBuilder(copy: false);
        await for (final chunk in res) {
          if (bytes.length + chunk.length > limite) throw const FormatException('Resposta muito grande.');
          bytes.add(chunk);
        }
        return bytes.takeBytes();
      })().timeout(const Duration(seconds: 15));
    } finally {
      client.close(force: true);
    }
  }

  Future<Map<String, dynamic>> _json(Uri uri) async {
    final bytes = await _get(uri, 2 * 1024 * 1024);
    return bytes == null ? {} : _obj(jsonDecode(utf8.decode(bytes)));
  }

  Future<DadosBibliograficos?> isbn(String codigo) async {
    final id = normalizarIsbn(codigo);
    if (id == null || !(id.startsWith('978') || id.startsWith('979'))) {
      throw const FormatException('Informe um ISBN válido.');
    }
    Object? erro;
    try {
      final b = lerOpenLibrary(await _json(Uri.https('openlibrary.org', '/api/books',
        {'bibkeys': 'ISBN:$id', 'jscmd': 'data', 'format': 'json'})), id);
      if (b != null) return b;
    } catch (e) { erro = e; }
    try {
      final b = lerGoogleBooks(await _json(Uri.https('www.googleapis.com', '/books/v1/volumes',
        {'q': 'isbn:$id', 'maxResults': '5'})), id);
      if (b != null) return b;
    } catch (e) { erro = e; }
    if (erro != null) throw const FormatException('Não foi possível concluir a consulta. Tente novamente ou cadastre manualmente.');
    return null;
  }

  Future<DadosBibliograficos?> doi(String codigo) async {
    final id = normalizarDoi(codigo);
    if (id == null || id.length > 200) throw const FormatException('Informe um DOI válido.');
    return lerCrossref(await _json(Uri(scheme: 'https', host: 'api.crossref.org',
      pathSegments: ['works', id])), id);
  }

  Future<Uint8List?> baixarCapa(Uri uri) async {
    final segura = _capa(uri.toString());
    if (segura == null) throw const FormatException('Endereço de capa inválido.');
    return _get(segura, 4 * 1024 * 1024);
  }
}
