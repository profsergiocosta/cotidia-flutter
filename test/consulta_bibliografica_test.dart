import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/features/biblioteca/consulta_bibliografica.dart';
import 'package:cotidia/features/biblioteca/leitor_isbn.dart';
import 'package:cotidia/features/biblioteca/regras_item.dart';

void main() {
  test('leitor aceita ISBN real e rejeita EAN de produto e checksum inválido', () {
    expect(isbnDaCamera('9780306406157'), '9780306406157');
    expect(isbnDaCamera('1234567890128'), isNull);
    expect(isbnDaCamera('9780306406158'), isNull);
    expect(isbnDaCamera(null), isNull);
  });
  test('Open Library preserva autores, editora e páginas; capa HTTPS', () {
    final b = lerOpenLibrary({'ISBN:9780306406157': {
      'title': 'Livro', 'authors': [{'name': 'Ana Silva'}],
      'publishers': [{'name': 'Editora'}], 'publish_date': 'May 2024',
      'number_of_pages': 120, 'cover': {'large': 'http://covers.openlibrary.org/b/id/1-L.jpg'}
    }}, '9780306406157')!;
    expect(b.autores, ['Ana Silva']);
    expect(b.ano, 2024);
    expect(b.paginas, 120);
    expect(b.capa!.scheme, 'https');
    expect(b.metadados['editora']['categoria'], 'editora');
  });
  test('Google Books não escolhe uma edição com ISBN diferente', () {
    final b = lerGoogleBooks({'items': [
      {'volumeInfo': {'title': 'Errado', 'industryIdentifiers': [{'identifier': '9780140328721'}]}},
      {'volumeInfo': {'title': 'Certo', 'industryIdentifiers': [{'identifier': '0306406152'}],
        'imageLinks': {'thumbnail': 'http://example.com/private.jpg'}}},
    ]}, '9780306406157')!;
    expect(b.titulo, 'Certo');
    expect(b.capa, isNull);
  });
  test('Crossref usa DOI exato, título e metadados de publicação', () {
    final j = {'message': {'DOI': '10.1234/a', 'title': ['Artigo'],
      'type': 'journal-article', 'author': [{'given': 'Ana', 'family': 'Silva'}],
      'container-title': ['Revista'], 'published': {'date-parts': [[2025, 1]]},
      'volume': '2', 'issue': '5', 'page': '10-15'}};
    final d = lerCrossref(j, '10.1234/a')!;
    expect(d.tipo, TipoItem.artigo);
    expect(d.autores, ['Ana Silva']);
    expect(d.ano, 2025);
    expect(d.metadados['onde']['nome'], 'Revista');
    expect(lerCrossref(j, '10.1234/b'), isNull);
  });
}
