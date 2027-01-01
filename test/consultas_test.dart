import 'dart:convert';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/biblioteca/biblioteca_repository.dart';
import 'package:cotidia/features/biblioteca/consultas_repository.dart';
import 'package:cotidia/features/biblioteca/regras_item.dart';
import 'package:cotidia/features/portabilidade/portabilidade.dart';

void main() {
  test('consultas preservam biblioteca, notas, vínculos e backup', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final outro = AppDatabase(NativeDatabase.memory());
    try {
      final biblioteca = BibliotecaRepository(db);
      final repo = ConsultasRepository(db);
      final fonte = await biblioteca.salvar(titulo: 'Fonte', tipo: TipoItem.artigo,
        status: StatusItem.queroEstudar);
      final alvo = await biblioteca.salvar(titulo: 'Livro', tipo: TipoItem.livro,
        status: StatusItem.queroEstudar);
      await repo.adicionar(de: fonte, para: alvo);
      await repo.adicionar(de: fonte, url: 'https://example.org', titulo: 'Documentação', nota: 'Inicial');
      expect(await db.select(db.itens).get(), hasLength(2));
      await expectLater(repo.adicionar(de: fonte, para: alvo), throwsFormatException);
      await expectLater(repo.adicionar(de: fonte, para: fonte), throwsFormatException);
      await expectLater(repo.adicionar(de: fonte, url: 'javascript:alert(1)'), throwsFormatException);
      final link = (await repo.observar().first).singleWhere((c) => c.para == null);
      await repo.editarNota(link, 'Atualizada');
      final backup = jsonDecode(await PortabilidadeRepository(db).exportar(backup: true)) as Map<String,dynamic>;
      final restaurar = PortabilidadeRepository(outro);
      await restaurar.importar(backup, backup: true);
      await restaurar.importar(backup, backup: true);
      final restauradas = await ConsultasRepository(outro).observar().first;
      expect(restauradas, hasLength(2));
      expect(restauradas.singleWhere((c) => c.para == null).nota, 'Atualizada');
      expect(restauradas.singleWhere((c) => c.para != null).para, alvo);
      final id = await repo.converter(link, TipoItem.documentacao, 'Documentação');
      expect(await db.select(db.itens).get(), hasLength(3));
      expect((await repo.observar().first).singleWhere((c) => c.para == id).nota, 'Atualizada');
      await repo.remover((await repo.observar().first).singleWhere((c) => c.para == alvo));
      expect(await db.select(db.itens).get(), hasLength(3));
      await biblioteca.excluir(id);
      expect(await repo.observar().first, isEmpty);
    } finally {
      await db.close();
      await outro.close();
    }
  });
}
