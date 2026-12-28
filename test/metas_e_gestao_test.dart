import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/progresso/metas_repository.dart';
import 'package:cotidia/features/portabilidade/portabilidade.dart';
import 'package:cotidia/features/biblioteca/biblioteca_repository.dart';
import 'package:cotidia/features/estudo/estudo_repository.dart';
import 'portabilidade_test.dart' show exemplo;

void main(){
  test('metas web são usadas; edição e metas anuais sobrevivem ao backup',()async{
    final db=AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final port=PortabilidadeRepository(db);
    final repo=MetasRepository(db);
    await port.importar(exemplo());
    expect((await repo.observar().first).geral.valor,3);
    await repo.definirGeral(const MetaSemanal(porMinutos:true,valor:120));
    await repo.definirRecorte('c:Web semântica',const MetaSemanal(valor:2));
    const anual=MetaAnualLocal(ano:2027,tipo:'livro',quantidade:12);
    await repo.definirAnual(anual);
    final meta=await repo.observar().first;
    expect(meta.geral.porMinutos,isTrue);
    expect(meta.recortes.single.chave,'c:Web semântica');
    expect(meta.anuais.single.quantidade,12);
    expect(meta.geral.realizado(await db.select(db.sessoes).get(),DateTime(2026,12,27)),25);
    expect(meta.recortes.single.meta.realizado(await db.select(db.sessoes).get(),DateTime(2026,12,27)),1);
    await expectLater(repo.definirGeral(const MetaSemanal(valor:8)),throwsFormatException);
    final arquivo=lerArquivoWeb(utf8.encode(await port.exportar()));
    final destino=AppDatabase(NativeDatabase.memory());
    addTearDown(destino.close);
    await PortabilidadeRepository(destino).importar(arquivo);
    final restaurada=await MetasRepository(destino).observar().first;
    expect(restaurada.geral.valor,120);
    expect(restaurada.anuais.single.quantidade,12);
    expect(restaurada.recortes.single.meta.valor,2);
  });

  test('corrigir sessão não modifica posição atual; exclusão limpa vínculos e conserva cartões',()async{
    final db=AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final port=PortabilidadeRepository(db);
    final estudo=EstudoRepository(db,clock:()=>DateTime(2026,12,28));
    final bib=BibliotecaRepository(db);
    await port.importar(exemplo());
    final i=(await db.select(db.itens).get()).single;
    final s=(await db.select(db.sessoes).get()).single;
    await bib.definirPrazo(i.id,DateTime(2027,2,1));
    await estudo.editar(s.id,minutos:40,data:DateTime(2026,12,25),nota:'Corrigida',posicao:10);
    final atual=(await db.select(db.itens).get()).single;
    expect(atual.terminarAte,'2027-02-01');
    expect(atual.posicao,i.posicao);
    expect((await db.select(db.sessoes).get()).single.minutos,40);
    await expectLater(estudo.editar(s.id,minutos:20,data:DateTime(2026,12,29),nota:''),throwsFormatException);
    await estudo.remover(s.id);
    expect(await db.select(db.sessoes).get(),isEmpty);
    await estudo.registrar(i.id,minutos:15,data:DateTime(2026,12,28));
    await bib.excluir(i.id);
    expect(await db.select(db.itens).get(),isEmpty);
    expect(await db.select(db.sessoes).get(),isEmpty);
    expect((await db.select(db.cartoes).get()).single.itemId,isNull);
    final arquivo=lerArquivoWeb(utf8.encode(await port.exportar()));
    expect(arquivo['colecoes'][0]['entradas'],isEmpty);
    expect(arquivo['consultas'],isEmpty);
  });
}
