// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/core/ui/editor_layout.dart';

void main() {
  testWidgets('navegação se adapta ao tamanho sem perder conteúdo', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(390, 800);
    var indice = 0;
    await tester.pumpWidget(MaterialApp(home: StatefulBuilder(
      builder: (context, atualizar) => NavegacaoCotidia(
        indice: indice, onSelecionar: (i) => atualizar(() => indice = i),
        child: const Center(child: TextField()),
      ),
    )));
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    await tester.enterText(find.byType(TextField), 'rascunho');
    tester.view.physicalSize = const Size(1100, 800);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('rascunho'), findsOneWidget);
    await tester.tap(find.text('Caderno'));
    await tester.pumpAndSettle();
    expect(indice, 2);
    tester.view.physicalSize = const Size(800, 360);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('rascunho'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('seções ficam verticais no celular e lado a lado no tablet', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(390, 800);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SecoesAdaptativas(
      primeira: Text('Primeira'), segunda: Text('Segunda'),
    ))));
    expect(tester.getTopLeft(find.text('Segunda')).dy,
      greaterThan(tester.getTopLeft(find.text('Primeira')).dy));
    tester.view.physicalSize = const Size(1024, 768);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Segunda')).dy,
      tester.getTopLeft(find.text('Primeira')).dy);
    expect(tester.getTopLeft(find.text('Segunda')).dx,
      greaterThan(tester.getTopLeft(find.text('Primeira')).dx));
    expect(tester.takeException(), isNull);
  });

  testWidgets('editor preserva largura confortável no tablet', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(1200, 800);
    await tester.pumpWidget(MaterialApp(home: Scaffold(
      body: Builder(builder: (context) => Padding(
        padding: margemEditorAdaptativa(context), child: const TextField())),
      bottomNavigationBar: BarraSalvarEditor(rotulo: 'Salvar', onPressed: () {}),
    )));
    expect(tester.getSize(find.byType(TextField)).width, 720);
    expect(tester.getSize(find.byType(FilledButton)).width, 720);
    expect(tester.takeException(), isNull);
  });
}
