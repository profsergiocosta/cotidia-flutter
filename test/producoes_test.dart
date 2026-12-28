import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/producoes/producoes_repository.dart';
import 'package:cotidia/features/portabilidade/portabilidade.dart';
import 'package:cotidia/features/biblioteca/biblioteca_repository.dart';
import 'package:cotidia/features/biblioteca/regras_item.dart';
import 'portabilidade_test.dart' show exemplo;

void main() {
  test('autoria exige nome completo e confirmação, preservando estado de estudo', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = ProducoesRepository(db);
    final port = PortabilidadeRepository(db);
    final dados = exemplo();
    dados['itens'][0]['autores'] = [{'nome':'Ána Maria','sobrenome':'Silva'}];
    await port.importar(dados);
    final original = (await db.select(db.itens).get()).single;
    await repo.definirAutor('Ana Silva');
    expect((await repo.observar().first).sugerir([original]),isEmpty);
    await repo.definirAutor('  ANA MARIA  SILVA ');
    expect((await repo.observar().first).sugerir([original]).single.id,original.id);
    expect((await db.select(db.itens).get()).single.producao,isFalse);
    await repo.confirmar([original.id,'inexistente']);
    var item = (await db.select(db.itens).get()).single;
    expect(item.producao,isTrue);
    expect(item.status,original.status);
    expect(item.posicao,original.posicao);
    expect(item.notas,original.notas);
    expect((await repo.observar().first).etapa(item),EtapaProducao.indefinida);
    await repo.marcar(item.id,EtapaProducao.publicada);
    expect((await repo.observar().first).etapa(item),EtapaProducao.publicada);
    expect(await db.select(db.sessoes).get(),hasLength(1));
    final exportado = lerArquivoWeb(utf8.encode(await port.exportar()));
    expect(exportado['registros'][0]['producao'],isTrue);
    expect(exportado['registros'][0]['_etapa_producao'],'publicada');
    expect(exportado['perfil'],isNull);
    expect(exportado['_autor_local'],'ANA MARIA  SILVA');
    final destino = AppDatabase(NativeDatabase.memory());
    addTearDown(destino.close);
    await PortabilidadeRepository(destino).importar(exportado);
    final restaurado = (await destino.select(destino.itens).get()).single;
    final estado = await ProducoesRepository(destino).observar().first;
    expect(restaurado.producao,isTrue);
    expect(estado.etapa(restaurado),EtapaProducao.publicada);
    expect(estado.nomeAutor,'ANA MARIA  SILVA');
    // Reimportar arquivo antigo não desfaz uma classificação local.
    await port.importar(dados);
    expect((await repo.observar().first).etapa(item),EtapaProducao.publicada);
    await repo.marcar(item.id,null);
    item = (await db.select(db.itens).get()).single;
    expect(item.producao,isFalse);
    expect((await repo.observar().first).etapa(item),EtapaProducao.indefinida);
    expect(item.status,original.status);
  });

  test('produção sem autor pode ser marcada manualmente e editada', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final biblioteca = BibliotecaRepository(db);
    final repo = ProducoesRepository(db);
    final id = await biblioteca.salvar(titulo:'Projeto',tipo:TipoItem.outro,
      status:StatusItem.queroEstudar,producao:true);
    await repo.marcar(id,EtapaProducao.produzindo);
    await biblioteca.salvar(id:id,titulo:'Projeto atualizado',tipo:TipoItem.outro,status:StatusItem.concluido);
    final item = (await db.select(db.itens).get()).single;
    expect(item.producao,isTrue);
    expect((await repo.observar().first).etapa(item),EtapaProducao.produzindo);
    expect(item.status,'concluido');
  });
}
