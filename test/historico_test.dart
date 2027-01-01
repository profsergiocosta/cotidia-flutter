// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:drift/native.dart';
import 'package:cotidia/features/biblioteca/biblioteca_repository.dart';
import 'package:cotidia/features/producoes/producoes_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/app/app.dart';
import 'package:cotidia/app/providers.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/biblioteca/biblioteca_screen.dart';
import 'package:cotidia/features/progresso/historico.dart';

SessaoLocal sessao(int n,String dia,{int minutos=10,String item='a'})=>SessaoLocal(
  id:'s$n',itemId:item,data:dia,minutos:minutos,nota:'Nota $n',posicao:null,
  inicioUtc:null,criadaEm:DateTime(2026,12,29,0,n));

ItemLocal material(String id,String titulo,{bool arquivado=false})=>ItemLocal(
  id:id,titulo:titulo,tipo:'livro',status:'estudando',grau:'',doi:null,isbn:null,url:'',
  ano:null,notas:'',avaliacao:null,posicao:null,total:null,medida:'',iniciadoEm:null,
  concluidoEm:null,metaSemanal:null,terminarAte:null,arquivado:arquivado,producao:false,
  criadoEm:DateTime(2026,1,1),atualizadoEm:DateTime(2026,1,1));

Future<void> montar(WidgetTester tester,Widget tela,List<SessaoLocal> sessoes)async{
  await tester.binding.setSurfaceSize(const Size(420,1000));
  addTearDown(()=>tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(ProviderScope(overrides:[
    todasSessoesProvider.overrideWith((ref)=>Stream.value(sessoes)),
    sessoesProvider('a').overrideWith((ref)=>Stream.value(sessoes.where((s)=>s.itemId=='a').toList())),
    itensProvider(false).overrideWith((ref)=>Stream.value([material('a','Livro A')])),
    itensProvider(true).overrideWith((ref)=>Stream.value([material('b','Livro B',arquivado:true)])),
    cronometroProvider.overrideWith((ref)=>Stream<CronometroLocal?>.value(null)),
  ],child:MaterialApp(home:Scaffold(body:tela))));
  await tester.pumpAndSettle();
}

class _BibliotecaDetalheTeste extends BibliotecaRepository {
  _BibliotecaDetalheTeste(super.db);

  @override
  Stream<Map<String, dynamic>> observarMetadados(String id) => Stream.value({});
}

void main(){
  test('agrega os cinco dias de atividade mais recentes, sem excluir sessões',(){
    final sessoes=[for(var n=1;n<=7;n++)sessao(n,'2026-12-0$n'),
      sessao(8,'2026-12-07',minutos:112,item:'b')];
    final dias=diasRecentes(sessoes);
    expect(dias.map((d)=>d.dia),['2026-12-07','2026-12-06','2026-12-05','2026-12-04','2026-12-03']);
    expect(dias.first.minutos,122);
    expect(duracaoHistorico(122),'2h 02min');
    expect(duracaoHistorico(60),'1h');
    expect(sessoes,hasLength(8));
  });

  test('filtra por mês, item e dia, mantendo ordem decrescente',(){
    final sessoes=[sessao(1,'2026-11-30'),sessao(2,'2026-12-01'),
      sessao(3,'2026-12-01',item:'b'),sessao(4,'2026-12-01')];
    expect(filtrarHistorico(sessoes,mes:'2026-12',item:'a').map((s)=>s.id),['s4','s2']);
    expect(filtrarHistorico(sessoes,dia:'2026-11-30').single.id,'s1');
    expect(rotuloMesHistorico('2026-12'),'Dezembro de 2026');
  });

  testWidgets('atividade recente mostra cinco dias e acesso ao histórico completo',(tester)async{
    await montar(tester,const AtividadeRecente(),[
      for(var n=1;n<=7;n++)sessao(n,'2026-12-0$n')
    ]);
    expect(find.byType(ListTile),findsNWidgets(5));
    expect(find.text('07/12/2026'),findsOneWidget);
    expect(find.text('02/12/2026'),findsNothing);
    await tester.tap(find.text('Ver histórico completo'));await tester.pumpAndSettle();
    expect(find.byType(HistoricoSessoesScreen),findsOneWidget);
    expect(find.text('7 sessões · 1h 10min'),findsOneWidget);
  });

  testWidgets('detalhe limita a cinco sessões e abre histórico somente do item',(tester)async{
    await montar(tester,const ResumoSessoesItem(itemId:'a'),[
      sessao(1,'2026-11-30'),
      for(var n=2;n<=7;n++)sessao(n,'2026-12-0$n'),
      sessao(8,'2026-12-08',item:'b'),
    ]);
    expect(find.byType(ListTile),findsNWidgets(5));
    expect(find.text('7 sessões · 1h 10min'),findsOneWidget);
    expect(find.text('Últimas 5 sessões de 7'),findsOneWidget);
    expect(find.text('Nota 1'),findsNothing);
    expect(tester.widget<Text>(find.text('Nota 7')).maxLines,2);
    await tester.tap(find.text('Ver histórico completo'));await tester.pumpAndSettle();
    expect(find.text('Histórico do item'),findsOneWidget);
    expect(find.text('Livro A'),findsOneWidget);
    expect(find.text('Todos os itens'),findsNothing);
    expect(find.text('7 sessões · 1h 10min'),findsOneWidget);
    expect(find.text('Nota 8'),findsNothing);
    await tester.tap(find.text('Todos os meses'));await tester.pumpAndSettle();
    await tester.tap(find.text('Novembro de 2026').last);await tester.pumpAndSettle();
    expect(find.text('1 sessão · 10 min'),findsOneWidget);
    expect(find.text('Nota 1'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

  testWidgets('histórico agrupa por mês e permite filtrar item arquivado',(tester)async{
    await montar(tester,const HistoricoSessoesScreen(),[
      sessao(1,'2026-11-30'),sessao(2,'2026-12-01'),sessao(3,'2026-12-02',item:'b')
    ]);
    expect(find.text('Dezembro de 2026 · 20 min'),findsOneWidget);
    expect(find.text('Novembro de 2026 · 10 min'),findsOneWidget);
    await tester.tap(find.text('Todos os itens'));await tester.pumpAndSettle();
    await tester.tap(find.text('Livro B').last);await tester.pumpAndSettle();
    expect(find.text('1 sessão · 10 min'),findsOneWidget);
    expect(find.text('Novembro de 2026 · 10 min'),findsNothing);
    expect(find.text('Dezembro de 2026 · 10 min'),findsOneWidget);
  });

  testWidgets('histórico carrega os demais registros sob demanda',(tester)async{
    await montar(tester,const HistoricoSessoesScreen(),[
      for(var n=0;n<45;n++)sessao(n,'2026-12-29')
    ]);
    final mais=find.text('Carregar mais (5 restantes)');
    await tester.scrollUntilVisible(mais,600,scrollable:find.byType(Scrollable).first);
    await tester.tap(mais);await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.textContaining('Nota 0'),300,scrollable:find.byType(Scrollable).first);
    expect(find.textContaining('Nota 0'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

  testWidgets('detalhe separa ações, histórico e referências sem perder controles',(tester)async{
    await tester.binding.setSurfaceSize(const Size(420, 1000));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final item = material('a','Livro A');
    final sessoes = [for(var n=1;n<=7;n++)sessao(n,'2026-12-0$n')];
    await tester.pumpWidget(ProviderScope(overrides:[
      bibliotecaProvider.overrideWithValue(_BibliotecaDetalheTeste(db)),
      itemProvider('a').overrideWith((ref)=>Stream.value(item)),
      sessoesProvider('a').overrideWith((ref)=>Stream.value(sessoes)),
      todasSessoesProvider.overrideWith((ref)=>Stream.value(sessoes)),
      cronometroProvider.overrideWith((ref)=>Stream<CronometroLocal?>.value(null)),
      topicosItensProvider.overrideWith((ref)=>Stream.value({'a':['dados']})),
      itensProvider(false).overrideWith((ref)=>Stream.value([item])),
      itensProvider(true).overrideWith((ref)=>Stream.value([])),
      referenciasProvider.overrideWith((ref)=>Stream.value([])),
      consultasProvider.overrideWith((ref)=>Stream.value([])),
      dadosProducaoProvider.overrideWith((ref)=>Stream.value(DadosProducao({}))),
      diaAtualProvider.overrideWith((ref)=>Stream.value(DateTime(2026,12,29))),
    ], child:const MaterialApp(home:DetalheItem(id:'a'))));
    await tester.pumpAndSettle();
    expect(find.text('Começar'),findsOneWidget);
    expect(find.text('Registrar sessão'),findsOneWidget);
    expect(find.text('Caderno e cartões'),findsOneWidget);
    expect(find.text('Nota 7'),findsNothing);
    await tester.tap(find.text('7 sessões · 1h 10min'));
    await tester.pumpAndSettle();
    expect(find.text('Últimas 5 sessões de 7'),findsOneWidget);
    expect(find.text('Nota 7'),findsOneWidget);
    expect(find.text('Nota 1'),findsNothing);
    await tester.tap(find.widgetWithText(Tab,'Referências'));
    await tester.pumpAndSettle();
    expect(find.text('Consultas de estudo'),findsOneWidget);
    expect(find.widgetWithText(ListTile,'Referências'),findsOneWidget);
    await tester.tap(find.widgetWithText(Tab,'Resumo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Organização'));
    await tester.pumpAndSettle();
    expect(find.text('Alterar capa'),findsOneWidget);
    expect(find.text('Adicionar à coleção'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
