// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:cotidia/app/providers.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/core/ui/identidade.dart';
import 'package:cotidia/features/caderno/anotacoes_screen.dart';
import 'package:cotidia/features/caderno/markdown_anotacao.dart';
import 'package:cotidia/features/colecoes/colecoes_repository.dart';

void main(){
  test('resumo retira sintaxe Markdown e preserva o texto e hashtags',(){
    const fonte='# Título\n\n**forte** e *ênfase*\n\n* Lista\n\n[Link](https://example.com)\n\n#tag';
    final resumo=resumoMarkdown(fonte);
    expect(resumo,contains('Título forte e ênfase Lista Link #tag'));
    expect(resumo,isNot(contains('**')));
    expect(resumo,isNot(contains('https://')));
    expect(resumoMarkdown(List.filled(400,'ç').join()).length,lessThanOrEqualTo(240));
  });

  testWidgets('renderiza títulos, ênfase, listas e imagem sem acesso à rede em tema escuro',(tester)async{
    tester.view.physicalSize=const Size(360,800);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const fonte='# Título\n\n**Fortes** e *suaves*\n\n* Item\n\n- [x] Feito\n\n| A | B |\n|---|---|\n| 1 | 2 |\n\n![Anexo](https://example.com/privado.png)\n\n\u0060\u0060\u0060dart\nprint(1);\n\u0060\u0060\u0060';
    await tester.pumpWidget(MaterialApp(theme:temaCotidia(Brightness.dark),
      home:const Scaffold(body:SingleChildScrollView(padding:EdgeInsets.all(16),child:MarkdownAnotacao(fonte:fonte)))));
    await tester.pump();
    expect(find.byType(MarkdownBody),findsOneWidget);
    expect(find.text('Título',findRichText:true),findsOneWidget);
    expect(find.byType(Table),findsWidgets);
    expect(find.text('Anexo'),findsOneWidget);
    expect(find.byType(Image),findsNothing);
    expect(tester.takeException(),isNull);
  });

  testWidgets('anotação existente abre leitura; editar mantém Markdown e permite formatação',(tester)async{
    final data=DateTime.utc(2026,12,28);
    const original='# Título\n\n* Lista';
    final nota=AnotacaoLocal(id:'n',titulo:'Nota',texto:original,topicosJson:'[]',fixada:false,
      itemId:null,colecaoId:null,criadoEm:data,atualizadoEm:data);
    await tester.pumpWidget(ProviderScope(overrides:[
      itensProvider(false).overrideWith((ref)=>Stream.value(<ItemLocal>[])),
      itensProvider(true).overrideWith((ref)=>Stream.value(<ItemLocal>[])),
      colecoesProvider.overrideWith((ref)=>Stream.value(<ColecaoLocal>[])),
    ],child:MaterialApp(home:EditorAnotacao(nota:nota))));
    await tester.pump();
    expect(find.byType(MarkdownBody),findsOneWidget);
    expect(find.byType(TextField),findsNothing);
    await tester.tap(find.text('Editar'));
    await tester.pump();
    final campo=find.widgetWithText(TextField,original);
    expect(campo,findsOneWidget);
    final controller=tester.widget<TextField>(campo).controller!;
    expect(controller.text,original);
    controller.selection=TextSelection.collapsed(offset:original.length);
    await tester.tap(find.byTooltip('Negrito'));
    await tester.pump();
    expect(controller.text,'$original**texto**');
    expect(tester.takeException(),isNull);
  });
}
