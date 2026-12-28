import 'dart:io';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/core/ui/aparencia.dart';

void main() {
  test('preferência é persistida e valores inválidos respeitam o sistema', () async {
    final dir = await Directory.systemTemp.createTemp('cotidia-tema');
    addTearDown(() => dir.delete(recursive: true));
    final p = PreferenciaTema(diretorio: () async => dir);
    expect(await p.ler(), ThemeMode.system);
    for (final modo in ThemeMode.values) {
      await p.salvar(modo);
      final nova = PreferenciaTema(diretorio: () async => dir);
      expect(await nova.ler(), modo);
    }
    await File('${dir.path}/aparencia.txt').writeAsString('invalido');
    expect(await p.ler(), ThemeMode.system);
  });

  test('Riverpod aplica imediatamente e persiste a última escolha', () async {
    final dir = await Directory.systemTemp.createTemp('cotidia-tema-provider');
    addTearDown(() => dir.delete(recursive: true));
    final p = PreferenciaTema(diretorio: () async => dir);
    final c = ProviderContainer(overrides: [preferenciaTemaProvider.overrideWithValue(p)]);
    addTearDown(c.dispose);
    expect(await c.read(temaProvider.future), ThemeMode.system);
    final controle = c.read(temaProvider.notifier);
    final a = controle.mudar(ThemeMode.dark);
    expect(c.read(temaProvider).value, ThemeMode.dark);
    final b = controle.mudar(ThemeMode.light);
    expect(c.read(temaProvider).value, ThemeMode.light);
    await Future.wait([a, b]);
    expect(await p.ler(), ThemeMode.light);
  });

  testWidgets('diálogo mostra as três opções e retorna a escolhida', (tester) async {
    ThemeMode? escolha;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (ctx) =>
      TextButton(onPressed: () async {
        escolha = await escolherAparencia(ctx, ThemeMode.system);
      }, child: const Text('Abrir aparência'))))));
    await tester.tap(find.text('Abrir aparência'));
    await tester.pumpAndSettle();
    expect(find.text('Claro'), findsOneWidget);
    expect(find.text('Escuro'), findsOneWidget);
    expect(find.text('Seguir o sistema'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    await tester.tap(find.text('Escuro'));
    await tester.pumpAndSettle();
    expect(escolha, ThemeMode.dark);
  });
}
