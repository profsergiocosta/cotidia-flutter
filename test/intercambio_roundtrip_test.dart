import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/core/ui/capas_locais.dart';
import 'package:cotidia/features/portabilidade/backup_completo.dart';
import 'package:cotidia/features/portabilidade/integracoes.dart';
import 'package:cotidia/features/portabilidade/portabilidade.dart';
import 'backup_completo_test.dart' show imagem;
import 'portabilidade_test.dart' show exemplo;

// Um conjunto representativo, com relacionamentos cruzados, conteúdo multilinha,
// caracteres Unicode e duas sessões iguais cujo identificador é diferente.
Objeto amostra(){
  final d=jsonDecode(jsonEncode(exemplo())) as Objeto;
  d['_cotidia_offline']=1;
  d['_autor_local']='Ana Silva';
  d['itens'][0]['_id_local']='livro-1';
  d['itens'][0]['doi']='10.1000/abc';
  d['itens'][0]['url']='https://example.com/livro';
  d['registros'][0].addAll({'producao':true,'_etapa_producao':'publicada',
    'avaliacao':5,'terminar_ate':'2026-12-31','medida':'paginas'});
  d['itens'].add({'ref':'i2','_id_local':'curso-2','titulo':'Programação: "Café" ☕','tipo':'curso','ano':2026});
  d['registros'].add({'item':'i2','status':'concluido','notas':'Linha 1\nLinha 2: ç & <tag>',
    'concluido_em':'2026-12-28','arquivado':true,'topicos':['flutter']});
  d['sessoes'][0].addAll({'_id_local':'sessao-a','inicio':'2026-12-26T14:00:00Z'});
  d['sessoes'].add(<String,dynamic>{...(d['sessoes'][0] as Objeto),'_id_local':'sessao-b'});
  d['cartoes'][0].addAll({'_id_local':'cartao-1','_colecao':'Web semântica',
    'revisado_em':'2026-12-27T14:00:00Z','exemplo':'A → B','referencia':'p. 12'});
  d['cartoes'].add({'_id_local':'cartao-2','frente':'Cartão livre','verso':'Resposta\n"entre aspas"','topicos':['dart','café']});
  d['colecoes'][0]['entradas'].add({'item':'i2','secao':'Base','ordem':1,'nota':'Segunda leitura'});
  d['consultas'][0]['para']='i2';
  d['metas_recorte']=[{'tipo':'dias','valor':2,'colecao':'Web semântica'},
    {'tipo':'minutos','valor':90,'tipo_item':'curso'}];
  d['_metas_anuais']=[{'ano':2026,'tipo':'livro','quantidade':10}];
  d['_anotacoes']=[{'_id_local':'nota-1','titulo':'Ideia ☕','texto':'# Revisão\n- [ ] Testar **Markdown**',
    'item':'i2','colecao':'Web semântica','fixada':true,'topicos':['flutter']},
    {'_id_local':'nota-2','titulo':'Livre','texto':'Sem vínculo\nCitação: "texto"'}];
  d['_rodadas_revisao']=[{'_id_local':'rodada-1','criada_em':'2026-12-26T12:00:00Z'}];
  return d;
}

Future<List<int>> pixels(Uint8List bytes)async{
  final codec=await ui.instantiateImageCodec(bytes);
  final image=(await codec.getNextFrame()).image;
  try{
    final raw=(await image.toByteData())!;
    return raw.buffer.asUint8List(raw.offsetInBytes,raw.lengthInBytes);
  }finally{image.dispose();codec.dispose();}
}

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  final instante=DateTime.utc(2026,12,28,13);
  PortabilidadeRepository repo(AppDatabase db)=>PortabilidadeRepository(db,clock:()=>instante);

  test('JSON em disco: Web para Android, exportar, restaurar e reexportar sem perda',()async{
    final dir=await Directory.systemTemp.createTemp('cotidia-json-roundtrip-');
    addTearDown(()=>dir.delete(recursive:true));
    final origem=AppDatabase(NativeDatabase.memory());
    addTearDown(origem.close);
    final src=repo(origem);
    await src.importar(amostra());
    final arquivo=File('${dir.path}/cotidia.json');
    await arquivo.writeAsString(await src.exportar(),flush:true);
    final antes=lerArquivoWeb(await arquivo.readAsBytes());
    final destino=AppDatabase(NativeDatabase(File('${dir.path}/destino.sqlite')));
    addTearDown(destino.close);
    final dst=repo(destino);
    final previa=await dst.importar(antes,previa:true);
    expect(previa.itens,2);
    expect(previa.sessoes,2);
    expect(previa.cartoes,2);
    expect(previa.anotacoes,2);
    expect(await destino.select(destino.itens).get(),isEmpty);
    await dst.importar(antes);
    expect(lerArquivoWeb(utf8.encode(await dst.exportar())),equals(antes));
    await dst.importar(antes);
    expect(lerArquivoWeb(utf8.encode(await dst.exportar())),equals(antes));
    expect(antes['seguindo'],isEmpty);
    expect(antes['perfil'],isNull);
  });

  test('ZIP em disco: conteúdo integral, IDs, capas distintas e nova instalação',()async{
    final dir=await Directory.systemTemp.createTemp('cotidia-zip-roundtrip-');
    addTearDown(()=>dir.delete(recursive:true));
    final origem=AppDatabase(NativeDatabase.memory());
    addTearDown(origem.close);
    final src=repo(origem);
    await src.importar(amostra());
    final a=CapasLocais(diretorio:()async=>Directory('${dir.path}/origem'));
    final b=CapasLocais(diretorio:()async=>Directory('${dir.path}/destino'));
    await a.salvar('livro-1',await imagem(0xFF00CC11));
    await a.salvar('curso-2',await imagem(0xFFCC0011));
    final arquivo=File('${dir.path}/cotidia.zip');
    await arquivo.writeAsBytes(await BackupRepository(src,a).exportar('dark'),flush:true);
    final antes=lerZip(await arquivo.readAsBytes());
    final destino=AppDatabase(NativeDatabase(File('${dir.path}/destino.sqlite')));
    addTearDown(destino.close);
    final dst=BackupRepository(repo(destino),b);
    final r=await dst.restaurar(antes);
    expect(r.capasNovas,2);
    expect(r.resumo.itens,2);
    expect((await destino.select(destino.rodadasRevisao).get()).single.id,'rodada-1');
    final depois=lerZip(await dst.exportar(antes.aparencia));
    expect(depois.dados,equals(antes.dados));
    expect(depois.aparencia,'dark');
    expect(depois.capas.keys.toSet(),equals(antes.capas.keys.toSet()));
    for(final k in antes.capas.keys){
      expect(await pixels(depois.capas[k]!),equals(await pixels(antes.capas[k]!)));
    }
    final novamente=await dst.restaurar(antes);
    expect(novamente.capasPreservadas,2);
    expect(lerZip(await dst.exportar('dark')).dados,equals(antes.dados));
    // Trocar o JSON sem atualizar o hash deve ser rejeitado.
    final zip=ZipDecoder().decodeBytes(await arquivo.readAsBytes());
    final adulterado=Archive();
    for(final f in zip.files){
      final bytes=f.name=='cotidia.json'?utf8.encode('{}'):f.content;
      adulterado.addFile(ArchiveFile.bytes(f.name,bytes));
    }
    expect(()=>lerZip(Uint8List.fromList(ZipEncoder().encode(adulterado))),throwsFormatException);
  });

  test('Anki e Notion: intercâmbio de cartões com Unicode, aspas, vírgulas e linhas',()async{
    final dados=<String,dynamic>{'cartoes':[{'frente':'O que é "Café", & <RDF>? ☕',
      'verso':'Primeira linha\nSegunda linha, "texto" & <dado>', 'topicos':['rdf','café']}]};
    for(final importacao in [
      importarAnki(utf8.encode(exportarAnki(dados))),
      importarNotion(utf8.encode(exportarNotion(dados))),
    ]){
      final destino=AppDatabase(NativeDatabase.memory());
      try{
        await repo(destino).importar(importacao.dados);
        await repo(destino).importar(importacao.dados);
        final c=(await destino.select(destino.cartoes).get()).single;
        expect(c.frente,dados['cartoes'][0]['frente']);
        expect(c.verso,dados['cartoes'][0]['verso']);
        expect((await destino.select(destino.cartaoTopicos).get()).map((t)=>t.nome).toSet(),{'rdf','café'});
      }finally{await destino.close();}
    }
  });
}
