import 'dart:convert';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/biblioteca/biblioteca_repository.dart';
import 'package:cotidia/features/biblioteca/regras_item.dart';
import 'package:cotidia/features/portabilidade/portabilidade.dart';

void main() {
  test('metadados consultados vão ao backup e não sobrescrevem os existentes', () async {
    final db = AppDatabase(NativeDatabase.memory());
    try {
      final repo = BibliotecaRepository(db);
      final id = await repo.salvar(titulo: 'Livro', tipo: TipoItem.livro,
        status: StatusItem.queroEstudar, isbn: '9780306406157',
        anoBibliografico: 2024, total: 120, medida: 'paginas',
        metadadosBibliograficos: {'autores': [{'nome': 'Ana', 'sobrenome': 'Silva', 'orcid': null}],
          'editora': {'nome': 'Editora', 'categoria': 'editora'}, 'paginas_total': 120});
      await repo.salvar(id: id, titulo: 'Livro', tipo: TipoItem.livro,
        status: StatusItem.estudando, isbn: '9780306406157',
        anoBibliografico: 2025, total: 120, medida: 'paginas',
        metadadosBibliograficos: {'autores': [{'nome': 'Outro', 'sobrenome': 'Autor'}]});
      final dados = lerArquivoWeb(utf8.encode(await PortabilidadeRepository(db).exportar()));
      final livro = dados['itens'][0];
      expect(livro['ano'], 2024);
      expect(livro['autores'][0]['sobrenome'], 'Silva');
      expect(livro['editora']['nome'], 'Editora');
      expect(livro['paginas_total'], 120);
    } finally {
      await db.close();
    }
  });
}
