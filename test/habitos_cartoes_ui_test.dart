// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:cotidia/app/providers.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/caderno/caderno_screen.dart';
import 'package:cotidia/features/colecoes/colecoes_repository.dart';
import 'package:cotidia/features/cartoes/cartoes_repository.dart';
import 'package:cotidia/features/habitos/habitos.dart';
import 'package:cotidia/features/habitos/habitos_widget.dart';

void main() {
  final hoje = DateTime(2026, 12, 24);
  final atingida = SemanaHabito(datas: {'2026-12-21', '2026-12-22'}, meta: 2, hoje: hoje);
  final possivel = SemanaHabito(datas: {'2026-12-21'}, meta: 4, hoje: hoje);
  final impossivel = SemanaHabito(datas: {}, meta: 7, hoje: hoje);
  final cartao = CartaoComTopicos(CartaoLocal(
    id: 'c', frente: '**Pergunta**', verso: '*Resposta*', exemplo: '- Exemplo',
    referencia: '', chave: 'pergunta', caixa: 0, criadoEm: hoje, atualizadoEm: hoje,
    itemId: null, colecaoId: null, proximaRevisao: null, revisadoEm: null,
  ), []);

  test('distingue metas atingidas, possíveis e não atingíveis', () {
    expect(atingida.faltam, 0);
    expect(atingida.situacao, 'Meta atingida');
    expect(possivel.faltam, 3);
    expect(possivel.diasDisponiveis, 4);
    expect(possivel.situacao, 'Ainda possível de cumprir');
    expect(impossivel.faltam, 7);
    expect(impossivel.situacao, 'Não atingível nesta semana');
    final hojeFeito = SemanaHabito(datas: {'2026-12-24'}, meta: 4, hoje: hoje);
    expect(hojeFeito.diasDisponiveis, 3);
    expect(hojeFeito.noRitmo, isTrue);
  });

  testWidgets('resumo abre os detalhes de cada hábito', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ResumoHabitosCard(habitos: [
      (titulo: 'Hábito A', semana: atingida),
      (titulo: 'Hábito B', semana: possivel),
      (titulo: 'Hábito C', semana: impossivel),
    ]))));
    expect(find.text('1 de 3 metas atingidas'), findsOneWidget);
    await tester.tap(find.text('Toque para ver os hábitos'));
    await tester.pumpAndSettle();
    expect(find.text('Hábito A'), findsOneWidget);
    expect(find.text('Hábito B'), findsOneWidget);
    expect(find.text('Hábito C'), findsOneWidget);
    expect(find.text('4 dias disponíveis até domingo'), findsNWidgets(2));
  });

  testWidgets('revisão renderiza Markdown sem revelar a resposta antes da hora', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(
      overrides: [cronometroProvider.overrideWith((ref) => Stream<CronometroLocal?>.value(null))],
      child: MaterialApp(home: RevisaoScreen(cartoes: [cartao])),
    ));
    await tester.pumpAndSettle();
    expect(tester.widgetList<MarkdownBody>(find.byType(MarkdownBody)).map((w) => w.data),
      ['**Pergunta**']);
    await tester.tap(find.text('Mostrar resposta'));
    await tester.pumpAndSettle();
    expect(tester.widgetList<MarkdownBody>(find.byType(MarkdownBody)).map((w) => w.data),
      ['**Pergunta**', '*Resposta*', '- Exemplo']);
  });

  testWidgets('cartão existente permite alternar leitura e Markdown original', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        itensProvider(false).overrideWith((ref) => Stream.value(<ItemLocal>[])),
        itensProvider(true).overrideWith((ref) => Stream.value(<ItemLocal>[])),
        colecoesProvider.overrideWith((ref) => Stream.value(<ColecaoLocal>[])),
      ],
      child: MaterialApp(home: EditorCartao(cartao: cartao)),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(MarkdownBody), findsNWidgets(3));
    await tester.tap(find.text('Editar texto'));
    await tester.pumpAndSettle();
    expect(tester.widgetList<TextField>(find.byType(TextField)).map((w) => w.controller?.text),
      containsAll(['**Pergunta**', '*Resposta*', '- Exemplo']));
    await tester.tap(find.text('Visualizar'));
    await tester.pumpAndSettle();
    expect(find.byType(MarkdownBody), findsNWidgets(3));
  });
}
