// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/core/ui/editor_layout.dart';
import 'package:cotidia/features/biblioteca/editar_capa.dart';

void main() {
  for (final inset in [24.0, 48.0, 64.0]) {
    testWidgets('painel respeita navegação inferior de ${inset.toInt()} dp', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 640);
      tester.view.padding = FakeViewPadding(bottom: inset);
      tester.view.viewPadding = FakeViewPadding(bottom: inset);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(
        builder: (context) => TextButton(
          onPressed: () => mostrarPainelInferior<void>(context: context,
            builder: (ctx) => TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Fechar painel'),
            )),
          child: const Text('Abrir painel'),
        ),
      ))));
      await tester.tap(find.text('Abrir painel'));
      await tester.pumpAndSettle();
      final botao = find.widgetWithText(TextButton, 'Fechar painel');
      expect(tester.getRect(botao).bottom, lessThanOrEqualTo(640 - inset));
      await tester.tap(botao);
      await tester.pumpAndSettle();
      expect(botao, findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Concluir da capa fica acima da barra mesmo com fonte ampliada', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    tester.view.padding = const FakeViewPadding(bottom: 48);
    tester.view.viewPadding = const FakeViewPadding(bottom: 48);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(
      builder: (context) => TextButton(
        onPressed: () => abrirEditorCapa(context, id: 'teste-area-segura', tipo: 'livro',
          titulo: 'Livro de teste'),
        child: const Text('Alterar capa'),
      ),
    ))));
    await tester.tap(find.text('Alterar capa'));
    await tester.pumpAndSettle();
    final botao = find.widgetWithText(TextButton, 'Concluir');
    await tester.ensureVisible(botao);
    await tester.pumpAndSettle();
    expect(tester.getRect(botao).bottom, lessThanOrEqualTo(592));
    await tester.tap(botao);
    await tester.pumpAndSettle();
    expect(botao, findsNothing);
    expect(tester.takeException(), isNull);
  });
}
