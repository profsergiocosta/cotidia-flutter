// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/core/ui/identidade.dart';

void main() {
  test('identidade azul e contraste do botão principal', () {
    final claro = temaCotidia(Brightness.light).colorScheme;
    final escuro = temaCotidia(Brightness.dark).colorScheme;
    expect(claro.primary, cotidiaAzul);
    for (final esquema in [claro, escuro]) {
      final l1 = esquema.primary.computeLuminance() + 0.05;
      final l2 = esquema.onPrimary.computeLuminance() + 0.05;
      expect(l1 > l2 ? l1 / l2 : l2 / l1, greaterThanOrEqualTo(4.5));
    }
  });

  test('contraste dos textos e superfícies em ambos os temas', () {
    for (final brilho in Brightness.values) {
      final c = temaCotidia(brilho).colorScheme;
      for (final (fundo, frente) in [
        (c.surface, c.onSurface), (c.surface, c.onSurfaceVariant),
        (c.surfaceContainerLowest, c.onSurface), (c.primaryContainer, c.onPrimaryContainer),
        (c.secondary, c.onSecondary), (c.secondaryContainer, c.onSecondaryContainer),
      ]) {
        final a = fundo.computeLuminance() + .05, b = frente.computeLuminance() + .05;
        expect(a > b ? a / b : b / a, greaterThanOrEqualTo(4.5));
      }
    }
  });

  testWidgets('marca e estado vazio cabem em tela estreita com fonte ampliada', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme: temaCotidia(Brightness.light),
      home: MediaQuery(data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: Scaffold(appBar: AppBar(title: const MarcaCotidia()),
          body: const Center(child: Padding(padding: EdgeInsets.all(16),
            child: EstadoVazio(icone: Icons.menu_book_outlined, titulo: 'Biblioteca vazia',
              mensagem: 'Adicione um livro, artigo, prática ou curso.')))))));
    expect(find.text('Cotidia'), findsOneWidget);
    expect(find.text('Biblioteca vazia'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

