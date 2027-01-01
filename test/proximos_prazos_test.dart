import 'package:flutter_test/flutter_test.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cotidia/app/providers.dart';
import 'package:cotidia/features/colecoes/colecoes_repository.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/biblioteca/proximos_prazos.dart';

ItemLocal item(String id, String? prazo, {String status = 'estudando', bool arquivado = false}) {
  final dia = DateTime(2027, 1, 1);
  return ItemLocal(id: id, titulo: id, tipo: 'livro', status: status,
    grau: '', doi: null, isbn: null, url: '', ano: null, notas: '', avaliacao: null,
    posicao: null, total: null, medida: '', iniciadoEm: null, concluidoEm: null,
    metaSemanal: null, terminarAte: prazo, arquivado: arquivado, producao: false,
    criadoEm: dia, atualizadoEm: dia);
}
void main() {
  test('prazos vencidos, hoje e futuros; exclui concluídos e arquivados', () {
    final ps = listarPrazos([
      item('futuro', '2027-01-03'), item('vencido', '2026-12-31'),
      item('hoje', '2027-01-01'), item('sem prazo', null),
      item('feito', '2027-01-01', status: 'concluido'),
      item('arquivado', '2027-01-01', arquivado: true),
    ], []);
    expect(ps.map((p) => p.itemId), ['vencido', 'hoje', 'futuro']);
    expect(ps.map((p) => p.dias(DateTime(2027, 1, 1))), [-1, 0, 2]);
  });

  test('filtros distinguem hoje, próximos 7 dias e datas mais distantes', () {
    final hoje = DateTime(2027, 1, 1);
    final ps = listarPrazos([
      item('atrasado', '2026-12-31'), item('vence hoje', '2027-01-01'),
      item('amanhã', '2027-01-02'), item('sete dias', '2027-01-08'),
      item('oito dias', '2027-01-09'),
    ], []);
    List<String> ids(FiltroPrazo filtro) => ps.where((p) => filtro.aceita(p, hoje))
      .map((p) => p.itemId!).toList();
    expect(ids(FiltroPrazo.vencidos), ['atrasado']);
    expect(ids(FiltroPrazo.hoje), ['vence hoje']);
    expect(ids(FiltroPrazo.proximos), ['vence hoje', 'amanhã', 'sete dias']);
    expect(ids(FiltroPrazo.mensal), ['vence hoje', 'amanhã', 'sete dias', 'oito dias']);
    expect(ids(FiltroPrazo.trimestre), hasLength(4));
    expect(ids(FiltroPrazo.futuros), ['oito dias']);
    expect(ids(FiltroPrazo.todos), hasLength(5));
  });

  testWidgets('resumo limita a três e abre tela filtrável com acesso ao item', (tester) async {
    final hoje = DateTime(2027, 1, 1);
    final itens = [
      item('Artigo atrasado', '2026-12-31'), item('Livro de hoje', '2027-01-01'),
      item('Curso amanhã', '2027-01-02'), item('Projeto futuro', '2027-02-01'),
    ];
    String? aberto;
    await tester.pumpWidget(ProviderScope(overrides: [
      itensProvider(false).overrideWith((_) => Stream.value(itens)),
      colecoesProvider.overrideWith((_) => Stream.value(<ColecaoLocal>[])),
      diaAtualProvider.overrideWith((_) => Stream.value(hoje)),
    ], child: MaterialApp(home: Scaffold(body: ProximosPrazos(
      prazos: listarPrazos(itens, []), hoje: hoje,
      onItem: (id) => aberto = id, onColecao: (_) {},
    )))));
    expect(find.text('Artigo atrasado'), findsNothing);
    expect(find.text('1 prazo vencido'), findsOneWidget);
    expect(find.text('Livro de hoje'), findsOneWidget);
    expect(find.text('Curso amanhã'), findsOneWidget);
    expect(find.text('Projeto futuro'), findsNothing);
    await tester.tap(find.text('Ver todos (4)'));
    await tester.pumpAndSettle();
    expect(find.text('Todos os prazos'), findsOneWidget);
    expect(find.text('Projeto futuro'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Vencidos'));
    await tester.pumpAndSettle();
    expect(find.text('Artigo atrasado'), findsOneWidget);
    expect(find.text('Projeto futuro'), findsNothing);
    expect(find.text('Livro de hoje'), findsNothing);
    await tester.tap(find.text('Artigo atrasado'));
    expect(aberto, 'Artigo atrasado');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Próximos 7 dias'));
    await tester.pumpAndSettle();
    expect(find.text('Curso amanhã'), findsOneWidget);
    expect(find.text('Artigo atrasado'), findsNothing);
    expect(find.text('Livro de hoje'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('início não mostra seção quando não há prazos', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ProximosPrazos(
      prazos: const [], hoje: DateTime(2027, 1, 1),
      onItem: (_) {}, onColecao: (_) {},
    ))));
    expect(find.text('Próximos prazos'), findsNothing);
    expect(find.textContaining('Ver todos'), findsNothing);
  });
}
