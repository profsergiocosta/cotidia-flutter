import 'dart:async';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/app/providers.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/ajuda/guia_primeiros_passos.dart';
import 'package:cotidia/features/ajuda/preferencia_guia.dart';
import 'package:cotidia/features/biblioteca/biblioteca_screen.dart';

class GuiaEmMemoria extends PreferenciaGuia {
  GuiaEmMemoria(this.valor);
  bool? valor;
  @override
  Future<bool?> ler() async => valor;
  @override
  Future<void> salvar(bool mostrar) async { valor = mostrar; }
}

final dia = DateTime(2026, 12, 29);

ItemLocal item({int? meta, bool arquivado = false}) => ItemLocal(
  id: 'i', titulo: 'Livro de teste', tipo: 'livro', status: 'estudando',
  grau: '', doi: null, isbn: null, url: '', ano: null, notas: '',
  avaliacao: null, posicao: null, total: null, medida: '',
  iniciadoEm: null, concluidoEm: null, metaSemanal: meta,
  terminarAte: null, arquivado: arquivado, producao: false,
  criadoEm: dia, atualizadoEm: dia,
);

final sessao = SessaoLocal(id: 's', itemId: 'i', data: '2026-12-29', minutos: 25,
  nota: '', posicao: null, inicioUtc: null, criadaEm: dia);
final nota = AnotacaoLocal(id: 'n', titulo: '', texto: 'Estudo', topicosJson: '[]',
  fixada: false, itemId: null, colecaoId: null, criadoEm: dia, atualizadoEm: dia);

class DadosGuia {
  final itens = StreamController<List<ItemLocal>>();
  final sessoes = StreamController<List<SessaoLocal>>();
  final notas = StreamController<List<AnotacaoLocal>>();

  Future<void> montar(WidgetTester tester, GuiaEmMemoria pref, {
    List<ItemLocal> ativos = const [], List<ItemLocal> arquivados = const [],
    bool ajuda = false,
  }) async {
    itens.add(ativos);
    sessoes.add([]);
    notas.add([]);
    addTearDown(() {
      unawaited(itens.close()); unawaited(sessoes.close()); unawaited(notas.close());
    });
    await tester.pumpWidget(ProviderScope(overrides: [
      preferenciaGuiaProvider.overrideWithValue(pref),
      itensProvider(false).overrideWith((ref) => itens.stream),
      itensProvider(true).overrideWith((ref) => Stream.value(arquivados)),
      todasSessoesProvider.overrideWith((ref) => sessoes.stream),
      anotacoesProvider.overrideWith((ref) => notas.stream),
      cartoesProvider.overrideWith((ref) => Stream.value([])),
      colecoesProvider.overrideWith((ref) => Stream.value([])),
      topicosItensProvider.overrideWith((ref) => Stream.value(<String,List<String>>{})),
    ], child: MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: GuiaPrimeirosPassos(modoAjuda: ajuda),
    )))));
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('instalação vazia: acompanha dados e desaparece ao concluir', (tester) async {
    final d = DadosGuia(), pref = GuiaEmMemoria(null);
    await d.montar(tester, pref);
    expect(pref.valor, isTrue);
    expect(find.text('0 de 4 etapas concluídas'), findsOneWidget);
    d.itens.add([item()]);
    await tester.pumpAndSettle();
    expect(find.text('1 de 4 etapas concluídas'), findsOneWidget);
    d.sessoes.add([sessao]);
    await tester.pumpAndSettle();
    expect(find.text('2 de 4 etapas concluídas'), findsOneWidget);
    d.itens.add([item(meta: 3)]);
    await tester.pumpAndSettle();
    expect(find.text('3 de 4 etapas concluídas'), findsOneWidget);
    d.notas.add([nota]);
    await tester.pumpAndSettle();
    expect(find.text('Bem-vindo ao Cotidia!'), findsNothing);
    expect(pref.valor, isFalse);
  });

  testWidgets('dispensar guia e preservar preferência', (tester) async {
    final d = DadosGuia(), pref = GuiaEmMemoria(null);
    await d.montar(tester, pref);
    final botao = find.text('Dispensar guia');
    await tester.ensureVisible(botao);
    await tester.tap(botao);
    await tester.pumpAndSettle();
    expect(pref.valor, isFalse);
    expect(find.text('Bem-vindo ao Cotidia!'), findsNothing);
  });

  testWidgets('quem já tem dados arquivados não recebe boas-vindas', (tester) async {
    final d = DadosGuia(), pref = GuiaEmMemoria(null);
    await d.montar(tester, pref, arquivados: [item(arquivado: true)]);
    expect(pref.valor, isFalse);
    expect(find.text('Bem-vindo ao Cotidia!'), findsNothing);
  });

  testWidgets('ajuda permanece acessível mesmo com guia dispensado', (tester) async {
    final d = DadosGuia(), pref = GuiaEmMemoria(false);
    await d.montar(tester, pref, ajuda: true, ativos: [item()]);
    expect(find.text('Primeiros passos'), findsOneWidget);
    expect(find.text('1 de 4 etapas concluídas'), findsOneWidget);
    expect(find.text('Dispensar guia'), findsNothing);
    expect(pref.valor, isFalse);
  });

  testWidgets('atalho abre editor de item sem salvar automaticamente', (tester) async {
    final d = DadosGuia(), pref = GuiaEmMemoria(true);
    await d.montar(tester, pref);
    await tester.tap(find.text('Adicione um item'));
    await tester.pumpAndSettle();
    expect(find.byType(EditorItem), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
