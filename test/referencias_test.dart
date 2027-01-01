import 'dart:convert';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/biblioteca/biblioteca_repository.dart';
import 'package:cotidia/features/biblioteca/consulta_bibliografica.dart';
import 'package:cotidia/features/biblioteca/referencias_repository.dart';
import 'package:cotidia/features/biblioteca/regras_item.dart';
import 'package:cotidia/features/portabilidade/portabilidade.dart';

void main() {
  test('Crossref lê DOI, texto sem DOI e ignora referências vazias', () {
    final dados = lerCrossref({'message': {'DOI': '10.1234/fonte',
      'title': ['Fonte'], 'reference': [
        {'DOI': '10.1234/ALVO', 'article-title': 'Artigo citado', 'author': 'Silva'},
        {'unstructured': 'Livro sem DOI'},
        {'DOI': 'inválido'},
      ]}}, '10.1234/fonte')!;
    expect(dados.referencias, hasLength(2));
    expect(dados.referencias!.first['doi'], '10.1234/alvo');
    expect(dados.referencias!.first['titulo'], 'Artigo citado');
    expect(dados.referencias!.last['doi'], isNull);
    expect(dados.referencias!.last['texto'], 'Livro sem DOI');
  });

  test('citações não criam itens; vínculo dinâmico, manual e backup', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final outro = AppDatabase(NativeDatabase.memory());
    try {
      final biblioteca = BibliotecaRepository(db);
      final repo = ReferenciasRepository(db);
      final fonte = await biblioteca.salvar(titulo: 'Fonte', tipo: TipoItem.artigo,
        status: StatusItem.queroEstudar, doi: '10.1234/fonte',
        referenciasCrossref: [
          {'doi': '10.1234/alvo', 'texto': 'Obra A', 'titulo': 'Obra A'},
          {'doi': '10.1234/alvo', 'texto': 'Duplicada'},
          {'texto': 'Livro sem DOI'},
        ]);
      final refs = await repo.observar().first;
      expect(refs, hasLength(2));
      expect(await db.select(db.itens).get(), hasLength(1));
      expect(refs.first.vinculado(await db.select(db.itens).get()), isNull);
      final alvo = await biblioteca.salvar(titulo: 'Obra A', tipo: TipoItem.artigo,
        status: StatusItem.queroEstudar, doi: '10.1234/alvo');
      expect(refs.first.vinculado(await db.select(db.itens).get())?.id, alvo);
      final manual = await biblioteca.salvar(titulo: 'Manual', tipo: TipoItem.livro,
        status: StatusItem.queroEstudar);
      await repo.ligar(fonte, manual);
      await repo.atualizar(fonte, '10.1234/fonte', [
        {'doi': '10.1234/alvo', 'texto': 'Obra A'},
      ]);
      expect(await repo.observar().first, hasLength(2));
      expect((await repo.observar().first).where((r) => r.manual).single.alvo, manual);
      final json = jsonDecode(await PortabilidadeRepository(db).exportar(backup: true)) as Map<String,dynamic>;
      final restaurar = PortabilidadeRepository(outro);
      await restaurar.importar(json, backup: true);
      await restaurar.importar(json, backup: true);
      final restauradas = await ReferenciasRepository(outro).observar().first;
      expect(restauradas, hasLength(2));
      expect(restauradas.where((r) => r.manual).single.alvo, manual);
      expect(await outro.select(outro.itens).get(), hasLength(3));
      await biblioteca.excluir(alvo);
      final restantes = await repo.observar().first;
      expect(restantes.singleWhere((r) => !r.manual).vinculado(await db.select(db.itens).get()), isNull);
      await biblioteca.salvar(id: fonte, titulo: 'Fonte corrigida', tipo: TipoItem.artigo,
        status: StatusItem.queroEstudar, doi: '10.1234/outra');
      expect((await repo.observar().first).single.manual, isTrue);
      await biblioteca.excluir(fonte);
      expect(await repo.observar().first, isEmpty);
    } finally {
      await db.close();
      await outro.close();
    }
  });
}
