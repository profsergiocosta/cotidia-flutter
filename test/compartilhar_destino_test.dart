// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/app/providers.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/caderno/anotacoes_screen.dart';
import 'package:cotidia/features/caderno/rascunhos_anotacoes.dart';
import 'package:cotidia/features/biblioteca/biblioteca_screen.dart';
import 'package:cotidia/features/caderno/caderno_screen.dart';
import 'package:cotidia/features/caderno/compartilhar_texto.dart';
import 'package:cotidia/features/colecoes/colecoes_repository.dart';

class RascunhosEmMemoria extends RascunhosAnotacoes {
  final dados=<String?,Map<String,dynamic>>{};
  @override
  Future<Map<String,dynamic>?> ler(String? id)async=>dados[id];
  @override
  Future<void> salvar(String? id,Map<String,dynamic> valor)async{dados[id]=valor;}
  @override
  Future<void> apagar(String? id)async{dados.remove(id);}
}

Future<void> abrirEscolha(WidgetTester tester, String texto, {String? destino,
    RascunhosEmMemoria? rascunhos}) async {
  await tester.binding.setSurfaceSize(const Size(420, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(ProviderScope(
    overrides: [
      rascunhosAnotacoesProvider.overrideWithValue(rascunhos??RascunhosEmMemoria()),
      itensProvider(false).overrideWith((ref) => Stream.value(<ItemLocal>[])),
      itensProvider(true).overrideWith((ref) => Stream.value(<ItemLocal>[])),
      colecoesProvider.overrideWith((ref) => Stream.value(<ColecaoLocal>[])),
      topicosItensProvider.overrideWith((ref) => Stream.value(<String,List<String>>{})),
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
    expect(nota.titulo, isEmpty);
    expect(nota.texto, fonte);
    final longo = List.filled(50000, 'a').join();
    expect(rascunhoAnotacaoCompartilhada(longo).texto, longo);
    expect(() => rascunhoAnotacaoCompartilhada('$longo '), throwsFormatException);
    expect(() => rascunhoAnotacaoCompartilhada('  '), throwsFormatException);
    expect(rascunhoAnotacaoCompartilhada(List.filled(100, '😀').join()).titulo, isEmpty);
  });

  testWidgets('compartilhar para anotação abre rascunho editável', (tester) async {
    const fonte = '# Ideia\n\n**Texto**';
    await abrirEscolha(tester, fonte);
    expect(find.text('Novo cartão'), findsOneWidget);
    await tester.tap(find.text('Nova anotação'));
    await tester.pumpAndSettle();
    final editor = tester.widget<EditorAnotacao>(find.byType(EditorAnotacao));
    expect(editor.tituloInicial, isEmpty);
    expect(editor.textoInicial, fonte);
    expect(tester.widgetList<TextField>(find.byType(TextField)).map((w) => w.controller?.text),
      containsAll(['', fonte]));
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

  test('link compartilhado preserva parâmetros e usa título informado ou domínio', () {
    const url = 'https://example.org/path?q=a%20b&x=1#top';
    expect(rascunhoItemCompartilhado(url), (url:url,titulo:'example.org'));
    expect(rascunhoItemCompartilhado('Artigo\n$url'), (url:url,titulo:'Artigo'));
    expect(rascunhoItemCompartilhado(url, assunto:'Título da página'), (url:url,titulo:'Título da página'));
    expect(rascunhoItemCompartilhado('file:///tmp/a'), isNull);
    expect(rascunhoItemCompartilhado('https://user:pass@example.org'), isNull);
  });

  testWidgets('destino item abre editor com título e URL editáveis', (tester) async {
    const url = 'https://example.org/test?q=1';
    await abrirEscolha(tester, 'Artigo\n$url', destino:'item');
    expect(find.text('Salvar no Cotidia'), findsNothing);
    final editor = tester.widget<EditorItem>(find.byType(EditorItem));
    expect(editor.urlInicial, url);
    expect(editor.tituloInicial, 'Artigo');
    expect(tester.widgetList<TextField>(find.byType(TextField)).map((w) => w.controller?.text),
      containsAll(['Artigo',url]));
    expect(find.text('Salvar'), findsOneWidget);
  });

  test('reconhece ISBN e DOI localmente, preserva título e rejeita ISBN inválido', () {
    final livro=rascunhoBibliotecaCompartilhada('ISBN-10: 0-306-40615-2');
    expect(livro.isbn,'9780306406157');
    expect(livro.titulo,isEmpty);
    final artigo=rascunhoBibliotecaCompartilhada('Título do artigo\nhttps://doi.org/10.1000/ABC');
    expect(artigo.doi,'10.1000/abc');
    expect(artigo.titulo,'Título do artigo');
    expect(rascunhoBibliotecaCompartilhada('DOI: 10.1000/abc').titulo,isEmpty);
    expect(rascunhoBibliotecaCompartilhada('9780306406158').isbn,isEmpty);
    expect(rascunhoBibliotecaCompartilhada('Título\nDescrição').notas,'Título\nDescrição');
  });

  testWidgets('destino item sem URL oferece escolha de tipo e título recebido', (tester) async {
    await abrirEscolha(tester, 'Texto sem link', destino:'item');
    expect(find.text('O que você quer adicionar?'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton,'Prática'));
    await tester.pumpAndSettle();
    expect(tester.widgetList<TextField>(find.byType(TextField)).map((w)=>w.controller?.text),contains('Texto sem link'));
  });

  testWidgets('destino item ISBN abre livro sem consulta automática', (tester) async {
    await abrirEscolha(tester, '9780306406157', destino:'item');
    expect(find.text('Buscar livro'), findsOneWidget);
    expect(tester.widgetList<TextField>(find.byType(TextField)).map((w)=>w.controller?.text),contains('9780306406157'));
    expect(find.byType(AlertDialog),findsNothing);
  });

  testWidgets('destino item DOI abre artigo sem consulta automática', (tester) async {
    await abrirEscolha(tester, '10.1000/abc', destino:'item');
    expect(find.text('Buscar DOI'), findsOneWidget);
    expect(tester.widgetList<TextField>(find.byType(TextField)).map((w)=>w.controller?.text),contains('10.1000/abc'));
    expect(find.byType(AlertDialog),findsNothing);
  });

  testWidgets('edição de anotação deixa salvar acima da área do sistema e excluir no menu', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final data = DateTime(2026,12,28);
    final nota = AnotacaoLocal(id:'n',titulo:'',texto:'Uma nota sem título',topicosJson:'[]',fixada:false,
      itemId:null,colecaoId:null,criadoEm:data,atualizadoEm:data);
    await tester.pumpWidget(ProviderScope(overrides:[
      rascunhosAnotacoesProvider.overrideWithValue(RascunhosEmMemoria()),
      itensProvider(false).overrideWith((ref)=>Stream.value(<ItemLocal>[])),
      itensProvider(true).overrideWith((ref)=>Stream.value(<ItemLocal>[])),
      colecoesProvider.overrideWith((ref)=>Stream.value(<ColecaoLocal>[])),
    ],child:MaterialApp(
      builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(
        padding:const EdgeInsets.only(bottom:32),viewPadding:const EdgeInsets.only(bottom:32)),child:child!),
      home:EditorAnotacao(nota:nota),
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Salvar anotação')).bottom,lessThan(608));
    expect(find.text('Excluir anotação'),findsNothing);
    await tester.tap(find.byTooltip('Mais opções'));
    await tester.pumpAndSettle();
    expect(find.text('Excluir anotação'),findsOneWidget);
  });

  testWidgets('voltar preserva anotação compartilhada até confirmar descarte', (tester) async {
    await abrirEscolha(tester, '# Texto recebido', destino:'anotacao');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Descartar alterações?'), findsOneWidget);
    await tester.tap(find.text('Continuar editando'));
    await tester.pumpAndSettle();
    expect(find.byType(EditorAnotacao), findsOneWidget);
    expect(tester.widgetList<TextField>(find.byType(TextField)).map((w)=>w.controller?.text),
      contains('# Texto recebido'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Descartar'));
    await tester.pumpAndSettle();
    expect(find.byType(EditorAnotacao), findsNothing);
    expect(find.text('Receber texto'), findsOneWidget);
  });

  testWidgets('link compartilhado não é descartado por um toque acidental', (tester) async {
    await abrirEscolha(tester, 'https://example.org', destino:'item');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Descartar alterações?'), findsOneWidget);
    await tester.tap(find.text('Continuar editando'));
    await tester.pumpAndSettle();
    expect(find.byType(EditorItem), findsOneWidget);
  });

  testWidgets('cartão recebido no verso explica como preencher a frente', (tester) async {
    await abrirEscolha(tester, List.filled(501, 'a').join(), destino:'cartao');
    expect(find.text('O texto recebido está no verso. Escreva uma pergunta na frente.'),findsOneWidget);
    await tester.tap(find.text('Salvar cartão'));
    await tester.pumpAndSettle();
    expect(find.text('Informe a pergunta ou conceito.'),findsOneWidget);
    expect(find.byType(EditorCartao), findsOneWidget);
  });


  testWidgets('recuperar rascunho restaura conteúdo e descarte explícito limpa a cópia', (tester) async {
    final loja=RascunhosEmMemoria();
    await loja.salvar(null,{'titulo':'Ideia anterior','texto':'# Rascunho salvo',
      'topicos':'gis','item':null,'colecao':null,'fixada':false});
    await abrirEscolha(tester,'Novo conteúdo recebido',destino:'anotacao',rascunhos:loja);
    expect(find.text('Recuperar rascunho?'),findsOneWidget);
    await tester.tap(find.text('Recuperar'));
    await tester.pumpAndSettle();
    expect(tester.widgetList<TextField>(find.byType(TextField)).map((w)=>w.controller?.text),
      containsAll(['Ideia anterior','# Rascunho salvo']));
    await tester.enterText(find.byType(TextField).at(1),'Texto atualizado');
    await tester.pump(const Duration(milliseconds:400));
    expect((await loja.ler(null))?['texto'],'Texto atualizado');
    await tester.pageBack();await tester.pumpAndSettle();
    await tester.tap(find.text('Descartar'));await tester.pumpAndSettle();
    expect(await loja.ler(null),isNull);
    expect(find.byType(EditorAnotacao),findsNothing);
  });
}
