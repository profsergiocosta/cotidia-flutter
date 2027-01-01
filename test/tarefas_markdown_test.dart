import 'package:drift/native.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/caderno/anotacoes_repository.dart';
import 'package:cotidia/features/caderno/markdown_anotacao.dart';
import 'package:cotidia/features/caderno/tarefas_markdown.dart';

void main() {
  test('preserva o Markdown e ignora caixas em código', () {
    const fonte = '# Tarefas\r\n\r\n~~~md\r\n- [ ] Exemplo\r\n~~~\r\n\r\n'
      '- [ ] Fazer **leitura**\r\n- [x] Revisar\r\n';
    expect(estadosTarefasMarkdown(fonte), [false,true]);
    final marcado = alternarTarefaMarkdown(fonte, 0, true);
    expect(marcado, fonte.replaceFirst('[ ] Fazer', '[x] Fazer'));
    expect(alternarTarefaMarkdown(marcado, 1, false),
      marcado.replaceFirst('[x] Revisar', '[ ] Revisar'));
  });

  test('a ordem das caixas aninhadas corresponde à renderização do Markdown', () {
    const fonte = '- [ ] Pai\n  - [x] Filho\n- [ ] Outra\n';
    expect(estadosTarefasMarkdown(fonte), [true,false,false]);
    expect(descreverTarefasMarkdown(fonte).map((t) => t.rotulo), ['Tarefa: Filho', 'Tarefa: Pai', 'Tarefa: Outra']);
    expect(alternarTarefaMarkdown(fonte, 1, true), fonte.replaceFirst('[ ] Pai','[x] Pai'));
    expect(alternarTarefaMarkdown(fonte, 0, false), fonte.replaceFirst('[x] Filho','[ ] Filho'));
  });

  testWidgets('caixas na leitura são clicáveis, inclusive tarefas aninhadas', (tester) async {
    final cliques = <(int,bool)>[];
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: MarkdownAnotacao(
      fonte:'- [ ] Pai\n  - [x] Filho\n- [ ] Outra',
      onTarefa:(i,v) => cliques.add((i,v)),
    ))));
    await tester.pumpAndSettle();
    final caixas = find.byType(Checkbox);
    expect(caixas, findsNWidgets(3));
    expect(tester.widget<Checkbox>(caixas.at(0)).semanticLabel, 'Tarefa: Pai');
    expect(tester.widget<Checkbox>(caixas.at(1)).semanticLabel, 'Tarefa: Filho');
    await tester.tap(caixas.at(0));
    await tester.tap(caixas.at(1));
    expect(cliques, [(1,true),(0,false)]);
  });

  test('marcação persiste sem alterar campos e rejeita texto desatualizado', () async {
    final db = AppDatabase(NativeDatabase.memory());
    try {
      final repo = AnotacoesRepository(db);
      const anterior = '- [ ] Tarefa';
      final id = await repo.salvar(titulo:'Lista',texto:anterior,topicos:['dev'],fixada:true);
      final novo = alternarTarefaMarkdown(anterior,0,true);
      await repo.atualizarChecklist(id,anterior,novo);
      final nota = (await db.select(db.anotacoes).get()).single;
      expect(nota.texto,'- [x] Tarefa');
      expect(nota.titulo,'Lista');
      expect(nota.fixada,isTrue);
      expect(topicosAnotacao(nota),['dev']);
      await expectLater(repo.atualizarChecklist(id,anterior,novo),throwsFormatException);
      await repo.atualizarChecklist(id,novo,anterior);
      expect((await db.select(db.anotacoes).get()).single.texto,anterior);
    } finally {
      await db.close();
    }
  });
}
