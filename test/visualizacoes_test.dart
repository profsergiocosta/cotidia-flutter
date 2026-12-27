import 'dart:io';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/core/ui/identidade.dart';
import 'package:cotidia/features/biblioteca/regras_item.dart';
import 'package:cotidia/features/biblioteca/biblioteca_repository.dart';
import 'package:cotidia/features/biblioteca/visualizacoes.dart';

ItemLocal item(String id, String titulo, StatusItem estado, {int? posicao}) => ItemLocal(
  id: id,titulo:titulo,tipo:'livro',status:estado.codigo,grau:'',
  url:'', notas:'', posicao:posicao,total:100,medida:'percentual',
  arquivado:false,producao:false,criadoEm:DateTime(2026),atualizadoEm:DateTime(2026));

void main(){
  final a=item('a','Alfa',StatusItem.estudando,posicao:10);
  final b=item('b','Beta',StatusItem.queroEstudar,posicao:90);
  test('ordenação não modifica a lista original e grupos preservam os itens',(){
    final lista=[b,a];
    expect(ordenarBiblioteca(lista,ColunaBiblioteca.titulo).map((i)=>i.id),['a','b']);
    expect(ordenarBiblioteca(lista,ColunaBiblioteca.progresso,crescente:false).map((i)=>i.id),['b','a']);
    expect(lista.first.id,'b');
    final grupos=agruparKanban(lista);
    expect(grupos.length,4);
    expect(grupos[StatusItem.estudando]?.single.id,'a');
    expect(grupos[StatusItem.queroEstudar]?.single.id,'b');
  });
  test('preferência persiste por página',()async{
    final temp=await Directory.systemTemp.createTemp('cotidia-views');
    addTearDown(()=>temp.delete(recursive:true));
    final p=PreferenciaVisualizacao(diretorio:()async=>temp);
    expect(await p.ler(false),VisaoBiblioteca.lista);
    await p.salvar(false,VisaoBiblioteca.kanban);
    await p.salvar(false,VisaoBiblioteca.estante);
    await p.salvar(true,VisaoBiblioteca.tabela);
    expect(await p.ler(false),VisaoBiblioteca.estante);
    expect(await p.ler(true),VisaoBiblioteca.tabela);
  });
  test('mover item preserva dados e usa a regra de conclusão',()async{
    final db=AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo=BibliotecaRepository(db,clock:()=>DateTime(2026,12,27));
    final id=await repo.salvar(titulo:'Livro',tipo:TipoItem.livro,status:StatusItem.estudando,
      notas:'Minha nota',url:'https://example.org/',posicao:10,total:100);
    await repo.definirMetaSemanal(id,4);
    await repo.alterarStatus(id,StatusItem.pausado);
    final antes=(await repo.observarItem(id).first)!;
    expect(antes.posicao,10);
    await repo.alterarStatus(id,StatusItem.concluido);
    final depois=(await repo.observarItem(id).first)!;
    expect(depois.concluidoEm,'2026-12-27');
    expect(depois.posicao,100);
    expect(depois.notas,antes.notas);
    expect(depois.url,antes.url);
    expect(depois.metaSemanal,4);
  });
  testWidgets('quatro visões funcionam em tela estreita', (tester)async{
    tester.view.physicalSize=const Size(320,640);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final lista=[b,a];
    String? abriu;
    const visoes=VisaoBiblioteca.values;
    for(final v in visoes){
      abriu=null;
      final w=switch(v){
        VisaoBiblioteca.lista=>ListaBiblioteca(itens:lista,onAbrir:(id)=>abriu=id),
        VisaoBiblioteca.estante=>EstanteBiblioteca(itens:lista,onAbrir:(id)=>abriu=id),
        VisaoBiblioteca.tabela=>TabelaBiblioteca(itens:lista,onAbrir:(id)=>abriu=id),
        VisaoBiblioteca.kanban=>KanbanBiblioteca(itens:lista,onAbrir:(id)=>abriu=id,onMover:(_,_){}),
      };
      await tester.pumpWidget(MaterialApp(theme:temaCotidia(Brightness.dark),
        home:Scaffold(body:w)));
      await tester.pumpAndSettle();
      expect(find.text('Beta'),findsOneWidget);
      await tester.tap(find.text('Beta'));
      expect(abriu,'b');
      expect(tester.takeException(),isNull);
    }
  });
  testWidgets('Kanban oferece mudança de estado por menu', (tester)async{
    StatusItem? novo;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:KanbanBiblioteca(itens:[b],
      onAbrir:(_){},onMover:(i,s)=>novo=s))));
    await tester.tap(find.byTooltip('Mover para…'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mover para: Em andamento'));
    await tester.pumpAndSettle();
    expect(novo,StatusItem.estudando);
  });
}
