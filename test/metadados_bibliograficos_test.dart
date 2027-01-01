import 'dart:convert';
import 'package:drift/native.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/biblioteca/biblioteca_repository.dart';
import 'package:cotidia/features/biblioteca/editor_metadados.dart';
import 'package:cotidia/features/biblioteca/regras_item.dart';
import 'package:cotidia/features/portabilidade/portabilidade.dart';
import 'portabilidade_test.dart' show exemplo;

void main() {
  test('edição manual preserva autoria importada, tópicos e consulta; sai no JSON',()async{
    final db=AppDatabase(NativeDatabase.memory());
    final restaurado=AppDatabase(NativeDatabase.memory());
    try{
      final port=PortabilidadeRepository(db);
      await port.importar(exemplo());
      final item=(await db.select(db.itens).get()).single;
      final repo=BibliotecaRepository(db);
      await repo.salvar(id:item.id,titulo:item.titulo,tipo:TipoItem.livro,status:StatusItem.estudando,
        notas:item.notas,posicao:item.posicao,total:item.total,metadadosManuais:{
          'ano':2024,'editora':{'nome':'Editora Local','categoria':'editora'},'edicao':'2',
        },anoBibliografico:2026,metadadosBibliograficos:{
          'autores':[{'nome':'Outro','sobrenome':'Autor','orcid':null}],
          'editora':{'nome':'Remota','categoria':'editora'},
        });
      final meta=await repo.metadadosDoItem(item.id);
      expect(meta['autores'][0]['sobrenome'],'Silva');
      expect(meta['editora']['nome'],'Editora Local');
      final arquivo=jsonDecode(await port.exportar(backup:true)) as Map<String,dynamic>;
      expect(arquivo['itens'][0]['ano'],2024);
      expect(arquivo['itens'][0]['edicao'],'2');
      expect(arquivo['consultas'],isNotEmpty);
      expect(arquivo['registros'][0]['topicos'],['rdf']);
      await PortabilidadeRepository(restaurado).importar(arquivo,backup:true);
      expect((await BibliotecaRepository(restaurado).metadadosDoItem(item.id))['editora']['nome'],'Editora Local');
      await repo.salvar(id:item.id,titulo:item.titulo,tipo:TipoItem.livro,status:StatusItem.estudando,
        metadadosManuais:{'ano':null,'editora':null});
      expect((await db.select(db.itens).get()).single.ano,isNull);
      expect((await repo.metadadosDoItem(item.id)).containsKey('editora'),isFalse);
      expect((await repo.metadadosDoItem(item.id))['autores'],isNotEmpty);
    }finally{await db.close();await restaurado.close();}
  });

  test('tese guarda grau e rejeita ano inválido',()async{
    final db=AppDatabase(NativeDatabase.memory());
    try{
      final repo=BibliotecaRepository(db);
      await repo.salvar(titulo:'Tese',tipo:TipoItem.tese,status:StatusItem.queroEstudar,
        metadadosManuais:{'grau':'doutorado','ano':2026,'onde':{'nome':'UFMA','categoria':'instituicao'}});
      expect((await db.select(db.itens).get()).single.grau,'doutorado');
      await expectLater(repo.salvar(titulo:'Outro',tipo:TipoItem.livro,status:StatusItem.queroEstudar,
        metadadosManuais:{'ano':-1}),throwsFormatException);
    }finally{await db.close();}
  });

  testWidgets('editor bibliográfico aplica somente os campos alterados',(tester)async{
    await tester.binding.setSurfaceSize(const Size(400,900));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    Map<String,dynamic>? resultado;
    await tester.pumpWidget(MaterialApp(home:Builder(builder:(ctx)=>Scaffold(body:TextButton(
      onPressed:()async{resultado=await Navigator.push<Map<String,dynamic>>(ctx,MaterialPageRoute(
        builder:(_)=>const EditorMetadados(tipo:TipoItem.livro,dados:{'ano':2025,'edicao':'1'})));},
      child:const Text('Abrir'),
    )))));
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField,'Ano'),'2026');
    await tester.tap(find.text('Aplicar dados'));
    await tester.pumpAndSettle();
    expect(resultado,{'ano':2026});
  });
}
