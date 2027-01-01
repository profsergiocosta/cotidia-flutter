// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:cotidia/app/providers.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/biblioteca/biblioteca_repository.dart';
import 'package:cotidia/features/biblioteca/biblioteca_screen.dart';
import 'package:cotidia/features/biblioteca/cadastro_tipo.dart';
import 'package:cotidia/features/biblioteca/regras_item.dart';

void main() {
  test('identificadores e medidas dependem do tipo', () {
    expect(mostraIsbn(TipoItem.livro), isTrue);
    expect(mostraDoi(TipoItem.livro), isFalse);
    expect(mostraDoi(TipoItem.artigo), isTrue);
    expect(mostraIsbn(TipoItem.artigo), isFalse);
    expect(mostraIsbn(TipoItem.pratica), isFalse);
    expect(mostraDoi(TipoItem.pratica), isFalse);
    expect(medidaSugerida(TipoItem.curso), 'aulas');
    expect(medidaSugerida(TipoItem.podcast), 'minutos');
    expect(rotuloTotal('paginas'), 'Total de páginas');
    expect(rotuloTituloItem(TipoItem.pratica), 'Nome da prática');
    expect(rotuloDetalhesItem(TipoItem.curso), 'Dados do curso');
    expect(rotuloDetalhesItem(TipoItem.artigo), 'Dados bibliográficos');
  });
  test('meta semanal pode ser gravada, preservada e removida', () async {
    final db = AppDatabase(NativeDatabase.memory());
    try {
      final repo = BibliotecaRepository(db);
      final id = await repo.salvar(titulo: 'Prática', tipo: TipoItem.pratica,
        status: StatusItem.estudando, metaSemanal: 3);
      expect((await db.select(db.itens).get()).single.metaSemanal, 3);
      await repo.salvar(id: id, titulo: 'Prática de inglês', tipo: TipoItem.pratica,
        status: StatusItem.estudando);
      expect((await db.select(db.itens).get()).single.metaSemanal, 3);
      await repo.salvar(id: id, titulo: 'Prática', tipo: TipoItem.pratica,
        status: StatusItem.estudando, alterarMetaSemanal: true);
      expect((await db.select(db.itens).get()).single.metaSemanal, isNull);
    } finally {
      await db.close();
    }
  });
  Future<void> abrir(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(overrides: [
      topicosItensProvider.overrideWith((ref) => Stream.value(<String,List<String>>{})),
    ], child: const MaterialApp(home: EditorItem())));
    await tester.pumpAndSettle();
  }
  testWidgets('prática não exibe DOI nem ISBN no cadastro novo', (tester) async {
    await abrir(tester);
    expect(find.text('O que você quer adicionar?'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Prática'));
    await tester.pumpAndSettle();
    expect(find.text('Nome da prática'), findsOneWidget);
    expect(find.text('ISBN'), findsNothing);
    expect(find.text('DOI'), findsNothing);
    expect(find.text('Meta semanal (opcional)'), findsOneWidget);
    final progresso = find.text('Acompanhar progresso (opcional)');
    await tester.scrollUntilVisible(progresso, 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Medida'), findsNothing);
    await tester.tap(progresso);
    await tester.pumpAndSettle();
    expect(find.text('Medida'), findsOneWidget);
    final campo = find.widgetWithText(TextField,'Onde parei');
    await tester.ensureVisible(campo);
    await tester.enterText(campo,'3');
    await tester.ensureVisible(progresso);
    await tester.tap(progresso);
    await tester.pumpAndSettle();
    await tester.tap(progresso);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(campo).controller!.text,'3');
    expect(tester.takeException(),isNull);
  });
  testWidgets('livro exibe busca ISBN e leitor da câmera', (tester) async {
    await abrir(tester);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Livro'));
    await tester.pumpAndSettle();
    expect(find.text('ISBN'), findsOneWidget);
    expect(find.text('Buscar livro'), findsOneWidget);
    expect(find.byTooltip('Ler ISBN pela câmera'), findsOneWidget);
    expect(find.text('DOI'), findsNothing);
  });
}
