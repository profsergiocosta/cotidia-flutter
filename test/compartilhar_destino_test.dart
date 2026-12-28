// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/app/providers.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/caderno/anotacoes_screen.dart';
import 'package:cotidia/features/caderno/caderno_screen.dart';
import 'package:cotidia/features/caderno/compartilhar_texto.dart';
import 'package:cotidia/features/colecoes/colecoes_repository.dart';

Future<void> abrirEscolha(WidgetTester tester, String texto, {String? destino}) async {
  await tester.binding.setSurfaceSize(const Size(420, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(ProviderScope(
    overrides: [
      itensProvider(false).overrideWith((ref) => Stream.value(<ItemLocal>[])),
      itensProvider(true).overrideWith((ref) => Stream.value(<ItemLocal>[])),
      colecoesProvider.overrideWith((ref) => Stream.value(<ColecaoLocal>[])),
    ],
    child: MaterialApp(home: Scaffold(body: Builder(builder: (context) =>
      TextButton(onPressed: () => abrirTextoCompartilhado(context, texto, destinoPreferido: destino),
        child: const Text('Receber texto'))))),
  ));
  await tester.tap(find.text('Receber texto'));
  await tester.pumpAndSettle();
}

void main() {
  test('anotação preserva o Markdown e aceita até 50 mil caracteres', () {
    const fonte = '  # Título\n\n**Texto**\n';
    final nota = rascunhoAnotacaoCompartilhada(fonte);
    expect(nota.titulo, 'Título');
    expect(nota.texto, fonte);
    final longo = List.filled(50000, 'a').join();
    expect(rascunhoAnotacaoCompartilhada(longo).texto, longo);
    expect(() => rascunhoAnotacaoCompartilhada('$longo '), throwsFormatException);
    expect(() => rascunhoAnotacaoCompartilhada('  '), throwsFormatException);
    expect(rascunhoAnotacaoCompartilhada(List.filled(100, '😀').join()).titulo.runes.length, 80);
  });

  testWidgets('compartilhar para anotação abre rascunho editável', (tester) async {
    const fonte = '# Ideia\n\n**Texto**';
    await abrirEscolha(tester, fonte);
    expect(find.text('Novo cartão'), findsOneWidget);
    await tester.tap(find.text('Nova anotação'));
    await tester.pumpAndSettle();
    final editor = tester.widget<EditorAnotacao>(find.byType(EditorAnotacao));
    expect(editor.tituloInicial, 'Ideia');
    expect(editor.textoInicial, fonte);
    expect(tester.widgetList<TextField>(find.byType(TextField)).map((w) => w.controller?.text),
      containsAll(['Ideia', fonte]));
  });

  testWidgets('compartilhar para cartão mantém o fluxo anterior', (tester) async {
    await abrirEscolha(tester, 'Trecho de estudo');
    await tester.tap(find.text('Novo cartão'));
    await tester.pumpAndSettle();
    final editor = tester.widget<EditorCartao>(find.byType(EditorCartao));
    expect(editor.frente, 'Trecho de estudo');
    expect(editor.verso, isEmpty);
  });

  testWidgets('texto longo permite anotação, mas desativa cartão; cancelar não abre editor', (tester) async {
    await abrirEscolha(tester, List.filled(5001, 'x').join());
    final cartao = tester.widget<ListTile>(find.widgetWithText(ListTile, 'Novo cartão'));
    expect(cartao.enabled, isFalse);
    expect(find.text('Nova anotação'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.byType(EditorCartao), findsNothing);
    expect(find.byType(EditorAnotacao), findsNothing);
    expect(find.text('Receber texto'), findsOneWidget);
  });

  testWidgets('destino Android cartão abre diretamente o editor', (tester) async {
    await abrirEscolha(tester, 'Texto direto', destino: 'cartao');
    expect(find.text('Salvar no Cotidia'), findsNothing);
    expect(tester.widget<EditorCartao>(find.byType(EditorCartao)).frente, 'Texto direto');
  });

  testWidgets('destino Android anotação abre diretamente o editor', (tester) async {
    const fonte = '# Ideia\n\n**Texto**';
    await abrirEscolha(tester, fonte, destino: 'anotacao');
    expect(find.text('Salvar no Cotidia'), findsNothing);
    expect(tester.widget<EditorAnotacao>(find.byType(EditorAnotacao)).textoInicial, fonte);
  });

  testWidgets('cartão direto acima do limite oferece anotação como alternativa', (tester) async {
    await abrirEscolha(tester, List.filled(5001, 'x').join(), destino: 'cartao');
    expect(find.text('Salvar no Cotidia'), findsOneWidget);
    expect(tester.widget<ListTile>(find.widgetWithText(ListTile, 'Novo cartão')).enabled, isFalse);
    expect(find.text('Nova anotação'), findsOneWidget);
  });
}
