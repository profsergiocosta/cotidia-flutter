import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/portabilidade/markdown_intercambio.dart';
import 'package:cotidia/features/portabilidade/portabilidade.dart';
import 'package:cotidia/features/portabilidade/integracoes.dart';
import 'package:cotidia/features/colecoes/colecoes_repository.dart';

Uint8List zip(Map<String,List<int>> arquivos){
  final a=Archive();
  for(final e in arquivos.entries){
    a.addFile(ArchiveFile.bytes(e.key,e.value));
  }
  return Uint8List.fromList(ZipEncoder().encode(a));
}

void main(){
  test('Notion: páginas mãe e filhas, UUID, coleções, anexos ignorados e reimportação sem duplicar',()async{
    const pasta='Pesquisa 0123456789abcdef0123456789abcdef';
    const sub='Projeto abcdef0123456789abcdef0123456789';
    const texto='# Notas de aula\n\n- [ ] Revisar **RDF**\n[Documento](anexo.pdf)\nÁrvore ☕';
    final arquivos=<String,List<int>>{
      '$pasta.md':utf8.encode('# Pesquisa\nTexto da página mãe'),
      '$pasta/$sub/Notas 11111111111111111111111111111111.md':utf8.encode(texto),
      '$pasta/$sub.md':utf8.encode('# Projeto\nPlanejamento'),
      'Livre.markdown':utf8.encode('Sem coleção'),
      '$pasta/$sub/anexo.pdf':[1,2,3],
      '$pasta/dados.csv':utf8.encode('Nome,Valor\nA,1'),
      '$pasta/Grande.md':utf8.encode(List.filled(50001,'x').join()),
      '$pasta/Vazia.md':utf8.encode('   '),
    };
    final imp=importarAnotacoesMarkdown(zip(arquivos),'export.zip');
    expect(imp.dados['_anotacoes'],hasLength(4));
    expect(imp.dados['colecoes'].map((c)=>c['nome']).toSet(),{'Pesquisa','Pesquisa / Projeto'});
    expect(imp.avisos.any((s)=>s.contains('2 arquivos não Markdown')),isTrue);
    expect(imp.avisos.any((s)=>s.contains('1 páginas acima')),isTrue);
    expect(imp.avisos.any((s)=>s.contains('1 páginas vazias')),isTrue);
    final db=AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final port=PortabilidadeRepository(db);
    final previa=await port.importar(imp.dados,previa:true,backup:true);
    expect(previa.anotacoes,4);
    expect(await db.select(db.anotacoes).get(),isEmpty);
    await port.importar(imp.dados,backup:true);
    final colecoes=await ColecoesRepository(db).listar();
    final notas=await db.select(db.anotacoes).get();
    expect(notas.singleWhere((n)=>n.titulo=='Notas de aula').texto,texto);
    expect(notas.singleWhere((n)=>n.titulo=='Notas de aula').colecaoId,colecoes.singleWhere((c)=>c.nome=='Pesquisa / Projeto').id);
    expect(notas.singleWhere((n)=>n.titulo=='Livre').colecaoId,isNull);
    await port.importar(imp.dados,backup:true);
    expect(await db.select(db.anotacoes).get(),hasLength(4));
    expect(await ColecoesRepository(db).listar(),hasLength(2));
    expect(exportarMarkdown(lerArquivoWeb(utf8.encode(await port.exportar()))),contains(texto));
    // Uma alteração no texto não sobrescreve a anotação original.
    arquivos['Livre.markdown']=utf8.encode('Texto novo');
    final alterada=importarAnotacoesMarkdown(zip(arquivos),'export.zip');
    final r=await port.importar(alterada.dados,backup:true);
    expect(r.anotacoes,1);
    expect(await db.select(db.anotacoes).get(),hasLength(5));
  });

  test('Markdown avulso preserva texto e título e não cria coleção',(){
    final bytes=Uint8List.fromList(utf8.encode('\uFEFF# Aula\n\n- [ ] Teste\n'));
    final imp=importarAnotacoesMarkdown(bytes,'Aula.md');
    final nota=imp.dados['_anotacoes'].single;
    expect(nota['titulo'],'Aula');
    expect(nota['texto'],'# Aula\n\n- [ ] Teste\n');
    expect(nota['colecao'],isNull);
    expect(imp.dados['colecoes'],isEmpty);
  });

  test('ZIP inválido, arquivo sem Markdown e caminho inseguro são rejeitados',(){
    expect(()=>importarAnotacoesMarkdown(Uint8List.fromList([1,2,3]),'ruim.zip'),throwsFormatException);
    expect(()=>importarAnotacoesMarkdown(zip({'tabela.csv':[1,2,3]}),'sem-notas.zip'),throwsFormatException);
    expect(()=>importarAnotacoesMarkdown(zip({'../fora.md':utf8.encode('Texto')}),'inseguro.zip'),throwsFormatException);
    expect(()=>importarAnotacoesMarkdown(Uint8List.fromList([255,254]),'ruim.md'),throwsFormatException);
  });
}
