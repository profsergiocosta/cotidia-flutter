// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/app/providers.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/caderno/anotacoes_screen.dart';
import 'package:cotidia/features/caderno/caderno_screen.dart';
import 'package:cotidia/features/caderno/grupos_caderno.dart';
import 'package:cotidia/features/caderno/seletor_caderno.dart';
import 'package:cotidia/features/cartoes/cartoes_repository.dart';
import 'package:cotidia/features/colecoes/colecoes_repository.dart';

final hoje = DateTime(2026, 12, 28);

CartaoComTopicos cartao(String id, List<String> tags, {String? data}) =>
  CartaoComTopicos(CartaoLocal(id:id, frente:'Pergunta $id', verso:'Resposta',
    exemplo:'', referencia:'', chave:id, caixa:0, criadoEm:hoje, atualizadoEm:hoje,
    itemId:null, colecaoId:null, proximaRevisao:data, revisadoEm:null), tags);

AnotacaoLocal nota(String id, String tags, {bool fixada = false}) => AnotacaoLocal(
  id:id, titulo:'Nota $id', texto:'Conteúdo', topicosJson:tags, fixada:fixada,
  criadoEm:hoje, atualizadoEm:hoje.add(Duration(days:id.codeUnitAt(0)-65)), itemId:null, colecaoId:null);

Future<void> montar(WidgetTester tester, Widget tela, {bool fixada = false}) async {
  await tester.binding.setSurfaceSize(const Size(420, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(ProviderScope(overrides:[
    itensProvider(false).overrideWith((ref)=>Stream.value(<ItemLocal>[])),
    itensProvider(true).overrideWith((ref)=>Stream.value(<ItemLocal>[])),
    colecoesProvider.overrideWith((ref)=>Stream.value(<ColecaoLocal>[])),
    diaAtualProvider.overrideWith((ref)=>Stream.value(hoje)),
    cronometroProvider.overrideWith((ref)=>Stream<CronometroLocal?>.value(null)),
    cartoesProvider.overrideWith((ref)=>Stream.value([
      cartao('A',['inglês','verbos']), cartao('B',['inglês'],data:'2027-01-01'),
      cartao('C',[]),
    ])),
    anotacoesProvider.overrideWith((ref)=>Stream.value([
      nota('A','["inglês","verbos"]',fixada:fixada), nota('B','["inglês"]'), nota('C','[]'),
    ])),
  ],child:MaterialApp(home:Scaffold(body:tela))));
  await tester.pumpAndSettle();
}

void main(){
  test('grupos por múltiplas tags preservam registros e grupo sem tópico', (){
    final registros=[['b','a','b'], ['b'], <String>[]];
    final grupos=agruparCaderno<List<String>>(registros,(r)=>r,(c)=>c??'Sem tópico');
    expect(grupos.map((g)=>g.chave), ['a','b',null]);
    expect(grupos.map((g)=>g.registros.length), [1,2,1]);
    expect(pertenceAoGrupo(registros.last,null), isTrue);
    expect(pertenceAoGrupo(registros.first,null), isFalse);
  });

  testWidgets('cartões agrupados mostram contagem e revisam só vencidos do tópico',(tester)async{
    await montar(tester,const CartoesScreen());
    expect(find.text('para revisar · 3 cartões'),findsOneWidget);
    final ingles=find.widgetWithText(GrupoCadernoLinha,'inglês');
    expect(find.descendant(of:ingles,matching:find.text('2 cartões')),findsOneWidget);
    expect(find.text('Sem tópico'),findsOneWidget);
    await tester.tap(find.descendant(of:ingles,matching:find.text('Revisar 1')));
    await tester.pumpAndSettle();
    final rodada=tester.widget<RevisaoScreen>(find.byType(RevisaoScreen)).cartoes;
    expect(rodada.map((c)=>c.cartao.id),['A']);
  });

  testWidgets('cartões permitem lista, agrupamento por fonte e abertura de tópico',(tester)async{
    await montar(tester,const CartoesScreen());
    await tester.tap(find.text('Fontes'));
    await tester.pumpAndSettle();
    expect(find.text('Sem fonte'),findsOneWidget);
    await tester.tap(find.text('Lista'));
    await tester.pumpAndSettle();
    expect(find.text('Pergunta C'),findsOneWidget);
    await tester.tap(find.text('Tópicos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('inglês'));
    await tester.pumpAndSettle();
    expect(find.text('Pergunta A'),findsOneWidget);
    expect(find.text('Pergunta C'),findsNothing);
    await tester.tap(find.text('Novo'));
    await tester.pumpAndSettle();
    expect(tester.widget<EditorCartao>(find.byType(EditorCartao)).topicosIniciais,['inglês']);
  });

  testWidgets('anotações agrupam por tópico, abrem lista e sugerem tópico ao criar',(tester)async{
    await montar(tester,const AnotacoesScreen());
    expect(find.text('Nota C'),findsOneWidget);
    await tester.tap(find.text('Tópicos'));
    await tester.pumpAndSettle();
    final ingles=find.widgetWithText(GrupoCadernoLinha,'inglês');
    expect(find.descendant(of:ingles,matching:find.text('2 anotações')),findsOneWidget);
    await tester.tap(find.text('inglês'));
    await tester.pumpAndSettle();
    expect(find.text('Nota A'),findsOneWidget);
    expect(find.text('Nota B'),findsOneWidget);
    expect(find.text('Nota C'),findsNothing);
    await tester.tap(find.text('Nova'));
    await tester.pumpAndSettle();
    expect(tester.widget<EditorAnotacao>(find.byType(EditorAnotacao)).topicosIniciais,['inglês']);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Recentes'));
    await tester.pumpAndSettle();
    expect(find.text('Nota C'),findsOneWidget);
  });

  testWidgets('anotação fixada aparece diretamente na visão por tópicos',(tester) async {
    await montar(tester,const AnotacoesScreen(),fixada:true);
    expect(find.text('Fixadas'),findsOneWidget);
    expect(find.text('Nota A'),findsOneWidget);
    expect(find.text('Nota B'),findsOneWidget);
    await tester.tap(find.text('Tópicos'));
    await tester.pumpAndSettle();
    expect(find.text('Nota B'),findsNothing);
    await tester.enterText(find.byType(TextField),'conteudo');
    await tester.pumpAndSettle();
    expect(find.text('3 anotações'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

  testWidgets('anotações recentes ordenadas, troca de grade e filtro de tópico', (tester) async {
    await montar(tester,const AnotacoesScreen(),fixada:true);
    expect(tester.getTopLeft(find.text('Nota A')).dy,lessThan(tester.getTopLeft(find.text('Nota C')).dy));
    await tester.tap(find.byTooltip('Ver em lista'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Nota C')).dy,lessThan(tester.getTopLeft(find.text('Nota B')).dy));
    await tester.tap(find.byTooltip('Filtros de anotações'));
    await tester.pumpAndSettle();
    final seletor=find.widgetWithText(SeletorCaderno,'Tópico');
    await tester.tap(seletor);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of:find.byType(AlertDialog),matching:find.widgetWithText(ListTile,'inglês')));
    await tester.pumpAndSettle();
    expect(find.text('Nota C'),findsNothing);
    expect(find.text('Nota A'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

  testWidgets('seletor pesquisa sem acento, conserva ao cancelar e permite remover vínculo',(tester) async {
    String selecionado = '';
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:StatefulBuilder(builder:(ctx,alterar)=>
      Padding(padding:const EdgeInsets.all(16),child:SeletorCaderno(
        rotulo:'Item de origem',valor:selecionado,
        opcoes:[const OpcaoCaderno('','Sem fonte'),
          for(var n=1;n<=40;n++) OpcaoCaderno('i$n','Livro $n'),
          const OpcaoCaderno('geo','Cartografia e geoinformação')],
        onChanged:(v)=>alterar(()=>selecionado=v),
      )),
    ))));
    await tester.tap(find.text('Sem fonte'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),'geoinformacao');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cartografia e geoinformação'));
    await tester.pumpAndSettle();
    expect(selecionado,'geo');
    await tester.tap(find.text('Cartografia e geoinformação'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(selecionado,'geo');
    await tester.tap(find.text('Cartografia e geoinformação'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile,'Sem fonte'));
    await tester.pumpAndSettle();
    expect(selecionado,'');
    expect(tester.takeException(),isNull);
  });

}
