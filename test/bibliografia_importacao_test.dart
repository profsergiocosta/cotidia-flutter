import 'dart:convert';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:cotidia/features/portabilidade/previa_bibliografia.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/portabilidade/bibliografia_importacao.dart';
import 'package:cotidia/features/portabilidade/importador_bibliografia.dart';
import 'package:cotidia/features/portabilidade/integracoes.dart';
import 'package:cotidia/features/portabilidade/portabilidade.dart';

void main(){
  testWidgets('prévia filtra sem perder seleções fora da busca', (tester) async {
    final dados = lerBibliografia(utf8.encode('@article{a,title={Álgebra}} @book{b,title={Cartografia}} @book{c,title={História}}'), 'BibTeX');
    await tester.pumpWidget(MaterialApp(home: PreviaBibliografia(
      arquivo: 'teste.bib', avisos: const [], entradas: [
        EntradaBibliografia(dados.itens[0], null),
        EntradaBibliografia(dados.itens[1], null),
        EntradaBibliografia(dados.itens[2], 'Já existente'),
      ])));
    await tester.pumpAndSettle();
    expect(find.text('Importar 2 itens'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'algebra');
    await tester.pumpAndSettle();
    expect(find.text('Álgebra'), findsOneWidget);
    expect(find.text('Cartografia'), findsNothing);
    await tester.tap(find.text('Desmarcar visíveis'));
    await tester.pumpAndSettle();
    expect(find.text('Importar 1 item'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Somente novos'));
    await tester.pumpAndSettle();
    expect(find.text('História'), findsNothing);
    expect(tester.widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, 'Cartografia')).value, isTrue);
    expect(tester.takeException(), isNull);
  });

  test('BibTeX interpreta chaves aninhadas, macros, autores e DOI',(){
    final dados=lerBibliografia(utf8.encode('''
@string{j = "Revista de Dados"}
@article{a,title={Estudo sobre {RDF}},author={Silva, Ana and Costa, Sérgio},
year=2026,journal=j,doi={https://doi.org/10.1000/abc},pages={1--10}}
@mastersthesis(b, title="Uma dissertação", author="Souza, Maria", school={UFMA}, year=2025)
'''),'BibTeX');
    expect(dados.itens.length,2);
    final i=dados.itens.first;
    expect(i['titulo'],'Estudo sobre RDF');
    expect(i['onde']['nome'],'Revista de Dados');
    expect(i['doi'],'10.1000/abc');
    expect(i['autores'][1]['nome'],'Sérgio');
    expect(i['paginas'],'1--10');
    expect(dados.itens.last['grau'],'mestrado');
    expect(dados.itens.last['onde']['categoria'],'instituicao');
  });

  test('RIS preserva autores repetidos, título, páginas e dados de livro',(){
    final d=lerBibliografia(utf8.encode('''
TY  - JOUR
TI  - Estudo de dados
AU  - Silva, Ana
AU  - Costa, Sérgio
PY  - 2025/03/01
JF  - Revista
SP  - 10
EP  - 21
DO  - 10.1000/ris
ER  -
TY  - BOOK
TI  - Linguagem C
SN  - 9780131103627
PB  - Prentice Hall
ER  -
'''),'RIS');
    expect(d.itens.length,2);
    expect(d.itens.first['autores'].length,2);
    expect(d.itens.first['paginas'],'10-21');
    expect(d.itens.last['isbn'],'9780131103627');
    expect(d.itens.last['editora']['nome'],'Prentice Hall');
  });

  test('arquivo malformado não cria referências parciais',(){
    expect(()=>lerBibliografia(utf8.encode('@article{a,title={Sem fim'), 'BibTeX'),throwsFormatException);
  });

  test('prévia não grava; seleção, deduplicação e reexportação funcionam',()async{
    final db=AppDatabase(NativeDatabase.memory());
    try{
      final port=PortabilidadeRepository(db);
      final imp=ImportadorBibliografia(port);
      final dados=lerBibliografia(utf8.encode('''
@article{a,title={RDF},doi={10.1000/abc},author={Silva, Ana},journal={Revista}}
@article{b,title={RDF alternativo},doi={10.1000/abc}}
@book{c,title={Outro livro},author={Costa, Sérgio}}
'''),'BibTeX');
      final previa=await imp.previa(dados.itens);
      expect(previa.map((e)=>e.nova),[true,false,true]);
      expect(await db.select(db.itens).get(),isEmpty);
      final resultado=await imp.importar([dados.itens.first,dados.itens[1]]);
      expect(resultado.novos,1);
      expect(resultado.ignorados,1);
      expect((await db.select(db.itens).get()).single.titulo,'RDF');
      expect((await imp.importar([dados.itens.first])).novos,0);
      final export=jsonDecode(await port.exportar()) as Map<String,dynamic>;
      final bib=exportarBibtex(export);
      final volta=lerBibliografia(utf8.encode(bib),'BibTeX');
      expect(volta.itens.single['doi'],'10.1000/abc');
      expect(volta.itens.single['autores'][0]['sobrenome'],'Silva');
    }finally{await db.close();}
  });
}
