import 'dart:io';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/core/ui/campo_topicos.dart';
import 'package:cotidia/features/biblioteca/biblioteca_screen.dart';
import 'package:cotidia/features/caderno/rascunhos_anotacoes.dart';
import 'package:cotidia/features/portabilidade/preferencia_backup.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('rascunhos sobrevivem à recriação do serviço e não se confundem',()async{
    final dir=await Directory.systemTemp.createTemp('cotidia-rascunho-');
    addTearDown(()=>dir.delete(recursive:true));
    final store=RascunhosAnotacoes(diretorio:()async=>dir);
    final dados=<String,dynamic>{'titulo':'','texto':'# Rascunho','topicos':'gis',
      'item':null,'colecao':'c','fixada':false};
    await store.salvar(null,dados);
    await store.salvar('nota-1',{...dados,'texto':'Outra nota'});
    final novo=RascunhosAnotacoes(diretorio:()async=>dir);
    expect(await novo.ler(null),dados);
    expect((await novo.ler('nota-1'))?['texto'],'Outra nota');
    // Uma limpeza posterior deve prevalecer sobre uma gravação pendente.
    final gravacao=novo.salvar(null,{...dados,'texto':'Mais recente'});
    final apagar=novo.apagar(null);
    await Future.wait([gravacao,apagar]);
    expect(await novo.ler(null),isNull);
    expect(await novo.ler('nota-1'),isNotNull);
  });

  test('lembrete é opcional, registra somente a data informada e vence em sete dias',()async{
    final dir=await Directory.systemTemp.createTemp('cotidia-backup-pref-');
    addTearDown(()=>dir.delete(recursive:true));
    final p=PreferenciaBackup(diretorio:()async=>dir);
    final hoje=DateTime(2026,12,29,12);
    expect((await p.ler()).pendente(hoje),isFalse);
    await p.definirLembrete(true);
    expect((await p.ler()).pendente(hoje),isTrue);
    await p.registrar(hoje);
    final outro=PreferenciaBackup(diretorio:()async=>dir);
    final estado=await outro.ler();
    expect(estado.ultimo,hoje);
    expect(estado.pendente(hoje.add(const Duration(days:6))),isFalse);
    expect(estado.pendente(hoje.add(const Duration(days:7))),isTrue);
    await outro.definirLembrete(false);
    expect((await outro.ler()).pendente(hoje.add(const Duration(days:8))),isFalse);
  });

  test('sugestões de tópico evitam repetições e filtram o texto atual',(){
    expect(sugestoesTopicos('Dart, fl',['dart','Flutter','flutter','Fluxo','Git']),['flutter','fluxo']);
    expect(sugestoesTopicos('Dart, ',['DART','Flutter']),['flutter']);
  });

  testWidgets('editor de sessão protege alteração e mantém salvar visível com fonte maior',(tester)async{
    await tester.binding.setSurfaceSize(const Size(360,640));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(child:MaterialApp(
      builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(
        textScaler:TextScaler.linear(1.5),padding:const EdgeInsets.only(bottom:32),
        viewPadding:const EdgeInsets.only(bottom:32)),child:child!),
      home:Scaffold(body:Builder(builder:(context)=>TextButton(
        onPressed:()=>Navigator.of(context).push(MaterialPageRoute<void>(
          builder:(_)=>const RegistrarSessao(itemId:'a'))),child:const Text('Abrir')))),
    )));
    await tester.tap(find.text('Abrir'));await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Salvar sessão')).bottom,lessThan(608));
    await tester.enterText(find.byType(TextField).first,'40');
    // O ListenableBuilder precisa reconstruir PopScope após editar o campo.
    await tester.pumpAndSettle();
    expect(tester.widget<PopScope<Object?>>(find.byType(PopScope<Object?>)).canPop,isFalse);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.text('Descartar alterações?'),findsOneWidget);
    await tester.tap(find.text('Continuar editando'));await tester.pumpAndSettle();
    expect(find.text('40'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
}
