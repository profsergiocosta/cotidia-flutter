// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/app/providers.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/core/ui/identidade.dart';
import 'package:cotidia/features/biblioteca/biblioteca_screen.dart';

ItemLocal itemFiltro(String id, String titulo, String tipo, String estado,
    {bool arquivado = false}) => ItemLocal(
  id: id, titulo: titulo, tipo: tipo, status: estado, grau: '', doi: null,
  isbn: null, url: '', ano: null, notas: '', avaliacao: null, posicao: null,
  total: null, medida: '', iniciadoEm: null, concluidoEm: null,
  metaSemanal: null, terminarAte: null, arquivado: arquivado, producao: false,
  criadoEm: DateTime(2026, 1, 1), atualizadoEm: DateTime(2026, 1, 1),
);

Future<void> montarFiltros(WidgetTester tester, {bool arquivados = false,
    Brightness brilho = Brightness.light}) async {
  await tester.binding.setSurfaceSize(const Size(600, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final itens = [
    itemFiltro('1', 'Livro de redes', 'livro', 'estudando', arquivado: arquivados),
    itemFiltro('2', 'Artigo de redes', 'artigo', 'concluido', arquivado: arquivados),
    itemFiltro('3', 'Livro de dados', 'livro', 'pausado', arquivado: arquivados),
    itemFiltro('4', 'Curso de redes', 'curso', 'estudando', arquivado: arquivados),
  ];
  await tester.pumpWidget(ProviderScope(overrides: [
    itensProvider(arquivados).overrideWith((ref) => Stream.value(itens)),
    colecoesProvider.overrideWith((ref) => Stream.value([])),
    topicosItensProvider.overrideWith((ref) => Stream.value({'1':['redes'], '2':['redes','pesquisa'], '3':['dados']})),
  ], child: MaterialApp(theme: temaCotidia(brilho), home: Scaffold(
    body: BibliotecaScreen(arquivados: arquivados),
  ))));
  await tester.pumpAndSettle();
}

Finder opcaoFiltro(String texto) => find.widgetWithText(FilterChip, texto);

Future<void> tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

void main() {
  for (final arquivados in [false, true]) {
    testWidgets('tipos e estados múltiplos combinados (arquivados: $arquivados)', (tester) async {
      await montarFiltros(tester, arquivados: arquivados);
      expect(find.text('4 itens'), findsOneWidget);
      await tocar(tester, find.byTooltip('Filtros'));
      await tocar(tester, opcaoFiltro('Livro'));
      await tocar(tester, opcaoFiltro('Artigo'));
      expect(tester.widget<FilterChip>(opcaoFiltro('Livro')).selected, isTrue);
      expect(tester.widget<FilterChip>(opcaoFiltro('Artigo')).selected, isTrue);
      expect(tester.widget<FilterChip>(opcaoFiltro('Tudo')).selected, isFalse);
      await tocar(tester, opcaoFiltro('Em andamento'));
      await tocar(tester, opcaoFiltro('Concluído'));
      await tocar(tester, find.text('Aplicar filtros'));
      expect(find.text('2 itens'), findsOneWidget);
      expect(find.text('Livro de redes'), findsOneWidget);
      expect(find.text('Artigo de redes'), findsOneWidget);
      expect(find.text('Livro de dados'), findsNothing);
      expect(find.text('Curso de redes'), findsNothing);
      expect(find.byTooltip('4 filtros ativos'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'artigo');
      await tester.pumpAndSettle();
      expect(find.text('1 item'), findsOneWidget);
      await tocar(tester, find.byTooltip('Limpar busca'));
      await tocar(tester, find.byTooltip('Remover filtro Artigo'));
      expect(find.text('1 item'), findsOneWidget);
      expect(find.text('Livro de redes'), findsOneWidget);
      expect(find.byTooltip('3 filtros ativos'), findsOneWidget);
      await tocar(tester, find.byTooltip('3 filtros ativos'));
      await tocar(tester, find.text('Limpar filtros'));
      expect(find.text('4 itens'), findsOneWidget);
      expect(find.byTooltip('Filtros'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('filtros por tópicos combinam com tipos', (tester) async {
    await montarFiltros(tester);
    await tocar(tester, find.byTooltip('Filtros'));
    await tocar(tester, opcaoFiltro('redes'));
    await tocar(tester, opcaoFiltro('Livro'));
    await tocar(tester, find.text('Aplicar filtros'));
    expect(find.text('1 item'), findsOneWidget);
    expect(find.text('Livro de redes'), findsOneWidget);
    expect(find.text('Livro de dados'), findsNothing);
    await tocar(tester, find.byTooltip('Remover tópico redes'));
    expect(find.text('2 itens'), findsOneWidget);
  });

  testWidgets('desmarcar, Tudo e cancelar não altera filtros aplicados', (tester) async {
    await montarFiltros(tester);
    await tocar(tester, find.byTooltip('Filtros'));
    await tocar(tester, opcaoFiltro('Livro'));
    await tocar(tester, opcaoFiltro('Livro'));
    expect(tester.widget<FilterChip>(opcaoFiltro('Tudo')).selected, isTrue);
    await tocar(tester, opcaoFiltro('Livro'));
    await tocar(tester, opcaoFiltro('Artigo'));
    await tocar(tester, opcaoFiltro('Tudo'));
    expect(tester.widget<FilterChip>(opcaoFiltro('Artigo')).selected, isFalse);
    await tocar(tester, opcaoFiltro('Livro'));
    await tocar(tester, find.text('Aplicar filtros'));
    expect(find.text('2 itens'), findsOneWidget);
    await tocar(tester, find.byTooltip('1 filtro ativo'));
    await tocar(tester, opcaoFiltro('Artigo'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('2 itens'), findsOneWidget);
    expect(find.byTooltip('1 filtro ativo'), findsOneWidget);
    await tocar(tester, find.byTooltip('Remover filtro Livro'));
    expect(find.text('4 itens'), findsOneWidget);
  });

  for (final brilho in Brightness.values) {
    testWidgets('seleção com cor contrastante e marca em $brilho', (tester) async {
      await montarFiltros(tester, brilho: brilho);
      await tocar(tester, find.byTooltip('Filtros'));
      await tocar(tester, opcaoFiltro('Artigo'));
      final chip = tester.widget<FilterChip>(opcaoFiltro('Artigo'));
      final cores = Theme.of(tester.element(opcaoFiltro('Artigo'))).colorScheme;
      expect(chip.selected, isTrue);
      expect(chip.showCheckmark, isTrue);
      expect(chip.selectedColor, cores.primary);
      expect(chip.checkmarkColor, cores.onPrimary);
      expect(chip.labelStyle?.color, cores.onPrimary);
      expect(tester.widget<FilterChip>(opcaoFiltro('Livro')).selected, isFalse);
    });
  }
}
