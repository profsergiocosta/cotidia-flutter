import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/features/portabilidade/integracoes.dart';
import 'package:cotidia/features/caderno/compartilhar_texto.dart';

void main() {
  test('Anki preserva conteúdo, tags, caracteres HTML e quebras de linha', () {
    final dados = <String,dynamic>{
      'cartoes': [
        {'frente':'O que é <T>?','verso':'A & B\nOutra linha','topicos':['tipo de dado']},
      ],
    };
    final res = importarAnki(utf8.encode(exportarAnki(dados)));
    final c = (res.dados['cartoes'] as List).single;
    expect(c['frente'], 'O que é <T>?');
    expect(c['verso'], 'A & B\nOutra linha');
    expect(c['topicos'], ['tipo_de_dado']);
  });
  test('Anki reconhece colunas reservadas, cloze e HTML', () {
    final res = importarAnki(utf8.encode('#separator:tab\n#html:true\n#deck column:1\n#tags column:4\nGeral::Geografia\t{{c1::Brasília::capital}} é uma cidade\t<b>Brasil</b>\tgeografia\n'));
    final c = (res.dados['cartoes'] as List).single;
    expect(c['frente'], '[capital] é uma cidade');
    expect(c['verso'], 'Brasília é uma cidade\n\nBrasil');
    expect(c['topicos'], ['geografia','Geografia']);
  });
  test('CSV Notion suporta aspas, vírgulas, UTF-8 BOM e multiline', () {
    final res = importarNotion(utf8.encode('\uFEFFFrente,Verso,Tags\r\n"Uma ""frase"", sim","Linha 1\nLinha 2","a, b"\r\n'));
    final c = (res.dados['cartoes'] as List).single;
    expect(c['frente'], 'Uma "frase", sim');
    expect(c['verso'], 'Linha 1\nLinha 2');
    expect(c['topicos'], ['a','b']);
    final novamente = importarNotion(utf8.encode(exportarNotion(res.dados)));
    expect(novamente.dados['cartoes'], res.dados['cartoes']);
  });
  test('CSV inválido e formato não reconhecido são rejeitados', () {
    expect(() => importarNotion(utf8.encode('A,B\n1,2')), throwsFormatException);
    expect(() => lerTabular('"abc',','), throwsFormatException);
  });
  test('texto externo abre rascunho sem truncar silenciosamente', () {
    expect(rascunhoCompartilhado('  Exemplo  '), (frente:'Exemplo',verso:''));
    final longo = List.filled(501,'a').join();
    expect(rascunhoCompartilhado(longo), (frente:'',verso:longo));
    expect(() => rascunhoCompartilhado(List.filled(5001,'a').join()), throwsFormatException);
  });
}
