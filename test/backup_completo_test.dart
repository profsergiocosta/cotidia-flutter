import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/core/ui/capas_locais.dart';
import 'package:cotidia/features/caderno/anotacoes_repository.dart';
import 'package:cotidia/features/portabilidade/portabilidade.dart';
import 'package:cotidia/features/portabilidade/backup_completo.dart';
import 'portabilidade_test.dart' show exemplo;
import 'package:cotidia/features/biblioteca/biblioteca_repository.dart';
import 'package:cotidia/features/biblioteca/regras_item.dart';
import 'package:cotidia/features/estudo/estudo_repository.dart';

Future<Uint8List> imagem(int cor)async{
  final recorder=ui.PictureRecorder();
  ui.Canvas(recorder).drawColor(ui.Color(cor),ui.BlendMode.src);
  final picture=recorder.endRecording();
  final img=await picture.toImage(2,2);
  try{
    final bytes=(await img.toByteData(format:ui.ImageByteFormat.png))!;
    return bytes.buffer.asUint8List(bytes.offsetInBytes,bytes.lengthInBytes);
  }finally{img.dispose();picture.dispose();}
}

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();

  test('backup ZIP restaura dados, capas e vínculos; não sobrescreve capas',()async{
    final dir=await Directory.systemTemp.createTemp('cotidia-backup-');
    addTearDown(()=>dir.delete(recursive:true));
    final origem=AppDatabase(NativeDatabase.memory());
    final destino=AppDatabase(NativeDatabase.memory());
    addTearDown(origem.close);addTearDown(destino.close);
    final port=PortabilidadeRepository(origem);
    await port.importar(exemplo());
    final item=(await origem.select(origem.itens).get()).single;
    await AnotacoesRepository(origem).salvar(titulo:'Ideia',texto:'Markdown **livre**',itemId:item.id);
    final capasOrigem=CapasLocais(diretorio:()async=>Directory('${dir.path}/origem'));
    final capasDestino=CapasLocais(diretorio:()async=>Directory('${dir.path}/destino'));
    await capasOrigem.salvar(item.id,await imagem(0xFF0088AA));
    final zip=await BackupRepository(port,capasOrigem).exportar('dark');
    final backup=lerZip(zip);
    expect(backup.aparencia,'dark');
    expect(backup.capas,hasLength(1));
    final restore=BackupRepository(PortabilidadeRepository(destino),capasDestino);
    final previa=await restore.previa(backup);
    expect(previa.itens,1);
    expect(await destino.select(destino.itens).get(),isEmpty);
    final r=await restore.restaurar(backup);
    expect(r.capasNovas,1);
    expect((await destino.select(destino.anotacoes).get()).single.texto,'Markdown **livre**');
    expect(await capasDestino.ler(item.id),isNotNull);
    final nova=await imagem(0xFFAA2200);
    await capasDestino.salvar(item.id,nova);
    final anterior=await capasDestino.ler(item.id);
    final r2=await restore.restaurar(backup);
    expect(r2.capasPreservadas,1);
    expect(await capasDestino.ler(item.id),orderedEquals(anterior!));
    expect(await destino.select(destino.anotacoes).get(),hasLength(1));
    expect(()=>lerZip(Uint8List.fromList(zip.take(18).toList())),throwsFormatException);
  });

  test('imagem inválida provoca rollback dos dados',()async{
    final dir=await Directory.systemTemp.createTemp('cotidia-rollback-');
    addTearDown(()=>dir.delete(recursive:true));
    final db=AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final dados=exemplo()..['_cotidia_offline']=1;
    final backup=BackupCompleto(dados,{'i1':Uint8List.fromList([1,2,3])},'system');
    final repo=BackupRepository(PortabilidadeRepository(db),CapasLocais(diretorio:()async=>dir));
    await expectLater(repo.restaurar(backup),throwsA(anything));
    expect(await db.select(db.itens).get(),isEmpty);
    expect(await db.select(db.cartoes).get(),isEmpty);
  });

  test('ZIP distingue IDs de itens homônimos e preserva URL longa e vínculos',()async{
    final dir=await Directory.systemTemp.createTemp('cotidia-homonimos-');
    addTearDown(()=>dir.delete(recursive:true));
    final origem=AppDatabase(NativeDatabase.memory());
    final destino=AppDatabase(NativeDatabase.memory());
    addTearDown(origem.close);addTearDown(destino.close);
    final biblioteca=BibliotecaRepository(origem);
    final url='https://example.org/?q=${List.filled(1800,'x').join()}';
    final a=await biblioteca.salvar(titulo:'Curso',tipo:TipoItem.curso,status:StatusItem.estudando,url:url);
    final b=await biblioteca.salvar(titulo:'Curso',tipo:TipoItem.curso,status:StatusItem.estudando,url:url);
    await EstudoRepository(origem).registrar(a,minutos:15,data:DateTime.now());
    await AnotacoesRepository(origem).salvar(titulo:'B',texto:'Nota do segundo curso',itemId:b);
    final capas=CapasLocais(diretorio:()async=>Directory('${dir.path}/origem'));
    final repo=BackupRepository(PortabilidadeRepository(origem),capas);
    await capas.salvar(b,await imagem(0xFF0088AA));
    final backup=lerZip(await repo.exportar('system'));
    final restore=BackupRepository(PortabilidadeRepository(destino),
      CapasLocais(diretorio:()async=>Directory('${dir.path}/destino')));
    expect((await restore.previa(backup)).itens,2);
    await restore.restaurar(backup);
    final itens=await destino.select(destino.itens).get();
    expect(itens.map((i)=>i.id),unorderedEquals([a,b]));
    expect(itens.every((i)=>i.url==url),isTrue);
    expect((await destino.select(destino.sessoes).get()).single.itemId,a);
    expect((await destino.select(destino.anotacoes).get()).single.itemId,b);
    final repetido=await restore.restaurar(backup);
    expect(repetido.resumo.itens,0);
    expect(repetido.capasPreservadas,1);
    expect(await destino.select(destino.itens).get(),hasLength(2));
  });
}
