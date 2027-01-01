import 'dart:convert';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/biblioteca/biblioteca_repository.dart';
import 'package:cotidia/features/biblioteca/regras_item.dart';
import 'package:cotidia/features/biblioteca/topicos_itens.dart';
import 'package:cotidia/features/portabilidade/portabilidade.dart';
import 'portabilidade_test.dart' show exemplo;

void main() {
  test('normaliza tópicos e combina filtros com OR no grupo e AND entre grupos', () {
    expect(normalizarTopicosItens([' RDF ', 'rdf', 'GIS', '']), ['gis', 'rdf']);
    expect(() => normalizarTopicosItens([List.filled(81, 'x').join()]), throwsFormatException);
    expect(atendeFiltrosOrganizacao(topicosItem: ['rdf'], colecoesItem: ['c1'],
      topicos: {'rdf', 'gis'}, colecoes: {'c1', 'c2'}), isTrue);
    expect(atendeFiltrosOrganizacao(topicosItem: ['rdf'], colecoesItem: ['c1'],
      topicos: {'rdf'}, colecoes: {'c2'}), isFalse);
    expect(atendeFiltrosOrganizacao(topicosItem: [], colecoesItem: [],
      topicos: {}, colecoes: {}), isTrue);
  });

  test('edita tópicos importados e preserva dados e backup', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final outro = AppDatabase(NativeDatabase.memory());
    try {
      final port = PortabilidadeRepository(db);
      await port.importar(exemplo());
      final item = (await db.select(db.itens).get()).single;
      final repo = BibliotecaRepository(db);
      expect(await repo.topicosDoItem(item.id), ['rdf']);
      await repo.salvar(id: item.id, titulo: item.titulo, tipo: TipoItem.livro,
        status: StatusItem.estudando, posicao: item.posicao, total: item.total,
        notas: item.notas, topicos: [' RDF ', 'GIS', 'rdf']);
      expect(await repo.topicosDoItem(item.id), ['gis', 'rdf']);
      final arquivo = jsonDecode(await port.exportar(backup: true)) as Map<String,dynamic>;
      expect(arquivo['registros'][0]['topicos'], ['gis','rdf']);
      expect(arquivo['colecoes'], isNotEmpty);
      expect(arquivo['consultas'], isNotEmpty);
      expect(arquivo['cartoes'], isNotEmpty);
      await PortabilidadeRepository(outro).importar(arquivo, backup: true);
      final restaurado = BibliotecaRepository(outro);
      expect(await restaurado.topicosDoItem(item.id), ['gis','rdf']);
      await repo.salvar(id: item.id, titulo: item.titulo, tipo: TipoItem.livro,
        status: StatusItem.estudando, topicos: []);
      expect(await repo.topicosDoItem(item.id), isEmpty);
    } finally {
      await db.close();
      await outro.close();
    }
  });
}
