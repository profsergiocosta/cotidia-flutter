import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/caderno/anotacoes_repository.dart';
import 'package:cotidia/features/cartoes/cartoes_repository.dart';
import 'package:cotidia/features/colecoes/colecoes_repository.dart';
import 'package:cotidia/features/biblioteca/biblioteca_repository.dart';
import 'package:cotidia/features/portabilidade/portabilidade.dart';
import 'package:cotidia/features/portabilidade/integracoes.dart';
import 'portabilidade_test.dart' show exemplo;

void main(){
  test('anotações e cartões livres, vínculos opcionais e backup sem duplicação',()async{
    final db=AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final port=PortabilidadeRepository(db);
    await port.importar(exemplo());
    final item=(await db.select(db.itens).get()).single;
    final colecoes=ColecoesRepository(db);
    final c=(await colecoes.listar()).single;
    final notas=AnotacoesRepository(db);
    final cards=CartoesRepository(db);
    final id=await notas.salvar(titulo:'Ideias',texto:'- [ ] Teste',itemId:item.id,colecaoId:c.id,topicos:['RDF'],fixada:true);
    await notas.salvar(titulo:'Livre',texto:'Texto independente');
    final card=await cards.salvar(frente:'Nova questão',verso:'Resposta',colecaoId:c.id);
    await cards.salvar(id:card,frente:'Questão revisada',verso:'Resposta');
    expect((await db.select(db.cartoes).get()).firstWhere((r)=>r.id==card).colecaoId,c.id);
    await colecoes.salvar(id:c.id,nome:'Nova coleção');
    final arquivo=lerArquivoWeb(utf8.encode(await port.exportar()));
    expect(arquivo['_anotacoes'],hasLength(2));
    expect(arquivo['_anotacoes'].firstWhere((n)=>n['_id_local']==id)['colecao'],'Nova coleção');
    expect(arquivo['cartoes'].firstWhere((r)=>r['frente']=='Questão revisada')['_colecao'],'Nova coleção');
    expect(exportarMarkdown(arquivo),contains('- [ ] Teste'));
    final destino=AppDatabase(NativeDatabase.memory());
    addTearDown(destino.close);
    final restaurar=PortabilidadeRepository(destino);
    await restaurar.importar(arquivo);
    await restaurar.importar(arquivo);
    final c2=(await ColecoesRepository(destino).listar()).single;
    expect(await destino.select(destino.anotacoes).get(),hasLength(2));
    final restaurada=(await destino.select(destino.anotacoes).get()).firstWhere((n)=>n.id==id);
    expect(restaurada.colecaoId,c2.id);
    expect(restaurada.itemId,item.id);
    expect(restaurada.fixada,isTrue);
    expect(topicosAnotacao(restaurada),['rdf']);
    expect((await destino.select(destino.cartoes).get()).firstWhere((r)=>r.frente=='Questão revisada').colecaoId,c2.id);
    await ColecoesRepository(destino).excluir(c2.id);
    expect((await destino.select(destino.anotacoes).get()).every((n)=>n.colecaoId==null),isTrue);
    expect((await destino.select(destino.cartoes).get()).every((n)=>n.colecaoId==null),isTrue);
    await BibliotecaRepository(destino).excluir(item.id);
    expect((await destino.select(destino.anotacoes).get()).every((n)=>n.itemId==null),isTrue);
  });

  test('atualizar banco v4 preserva cartão e agenda, cria anotações e coleção opcional',()async{
    final dir=await Directory.systemTemp.createTemp('cotidia-v4-');
    addTearDown(()=>dir.delete(recursive:true));
    final file=File('${dir.path}/v4.sqlite');
    var db=AppDatabase(NativeDatabase(file));
    final cards=CartoesRepository(db);
    final id=await cards.salvar(frente:'Cartão existente',verso:'Resposta');
    await cards.responder(id,true,quando:DateTime(2026,12,28));
    final original=(await db.select(db.cartoes).get()).single;
    // Reconstrói a parte alterada da estrutura da versão 4.
    await db.customStatement('DROP TABLE anotacoes');
    await db.customStatement('ALTER TABLE cartoes DROP COLUMN colecao_id');
    await db.customStatement('PRAGMA user_version=4');
    await db.close();
    db=AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final restaurado=(await db.select(db.cartoes).get()).single;
    expect(restaurado.id,id);
    expect(restaurado.caixa,original.caixa);
    expect(restaurado.proximaRevisao,original.proximaRevisao);
    expect(restaurado.colecaoId,isNull);
    expect(await db.select(db.anotacoes).get(),isEmpty);
  });

  test('formatos abertos: BibTeX com recorte, CSV e calendário sem inventar horário',(){
    final dados=exemplo();
    dados['itens'][0]['titulo']='RDF & dados';
    final bib=exportarBibtex(dados,colecao:'Web semântica');
    expect(bib,contains('@book{'));
    expect(bib,contains(r'RDF \& dados'));
    expect(bib,contains('Silva, Ana'));
    expect(exportarBibtex(dados,colecao:'Inexistente'),isNot(contains('@book{')));
    final csv=exportarSessoesCsv(dados);
    expect(csv,contains('RDF & dados'));
    final ics=exportarSessoesIcs(dados);
    expect(ics,contains('BEGIN:VCALENDAR'));
    expect(ics,contains('DTSTART;VALUE=DATE:20261226'));
    expect(ics,contains('DTEND;VALUE=DATE:20261227'));
    dados['sessoes'][0]['inicio']='2026-12-26T14:00:00Z';
    expect(exportarSessoesIcs(dados),contains('DTEND:20261226T142500Z'));
  });

  test('nota sem título é válida e mantém título vazio no backup',()async{
    final db=AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final notas=AnotacoesRepository(db);
    final id=await notas.salvar(titulo:'',texto:'# Ideia\n**Conteúdo**');
    await expectLater(notas.salvar(titulo:' ',texto:' '),throwsFormatException);
    final dados=lerArquivoWeb(utf8.encode(await PortabilidadeRepository(db).exportar()));
    expect(dados['_anotacoes'].single['titulo'],'');
    final destino=AppDatabase(NativeDatabase.memory());
    addTearDown(destino.close);
    await PortabilidadeRepository(destino).importar(dados);
    final n=(await destino.select(destino.anotacoes).get()).single;
    expect(n.id,id);
    expect(n.titulo,'');
    expect(n.texto,'# Ideia\n**Conteúdo**');
  });

  test('atualizar v5 mantém notas e permite título vazio',()async{
    final dir=await Directory.systemTemp.createTemp('cotidia-v5-');
    addTearDown(()=>dir.delete(recursive:true));
    final file=File('${dir.path}/v5.sqlite');
    var db=AppDatabase(NativeDatabase(file));
    final id=await AnotacoesRepository(db).salvar(titulo:'Original',texto:'Markdown',topicos:['teste']);
    await db.customStatement('PRAGMA user_version=5');
    await db.close();
    db=AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final n=(await db.select(db.anotacoes).get()).single;
    expect(n.id,id);
    expect(n.titulo,'Original');
    expect(topicosAnotacao(n),['teste']);
    await AnotacoesRepository(db).salvar(id:id,titulo:'',texto:'Markdown');
    expect((await db.select(db.anotacoes).get()).single.titulo,'');
  });
}
