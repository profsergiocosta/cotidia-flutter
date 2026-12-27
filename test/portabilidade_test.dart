import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/portabilidade/portabilidade.dart';

Objeto exemplo() => {
  'formato':'academic-tracker','versao':1,'usuario':'web','seguindo':['alguem'],
  'perfil':{'bio':'perfil privado'},'meta':{'tipo':'dias','valor':3},
  'itens':[{'ref':'i1','titulo':'RDF','tipo':'livro','ano':2025,'paginas_total':120,
    'autores':[{'nome':'Ana','sobrenome':'Silva','orcid':null}]}],
  'registros':[{'item':'i1','status':'estudando','posicao':30,'total':120,
    'meta_semanal':3,'notas':'Anotação','topicos':['rdf'],'visibilidade':'publico'}],
  'sessoes':[{'item':'i1','data':'2026-12-26','minutos':25,'nota':'Resumo: triplas','posicao':30}],
  'cartoes':[{'item':'i1','frente':'O que é RDF?','verso':'Modelo de dados','topicos':['rdf'],
    'caixa':2,'proxima_revisao':'2026-12-29'}],
  'colecoes':[{'nome':'Web semântica','descricao':'','visibilidade':'publico',
    'secoes':[{'nome':'Base','ordem':0,'ate':null}],
    'entradas':[{'item':'i1','secao':'Base','ordem':0,'nota':'Leitura'}]}],
  'consultas':[{'de':'i1','para':null,'url':'https://example.com','titulo':'Consulta','nota':'','criada_em':null}],
};

void main() {
  late AppDatabase db;
  late PortabilidadeRepository repo;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = PortabilidadeRepository(db, clock: () => DateTime(2026,12,27));
  });
  tearDown(() => db.close());

  test('prévia não altera banco; importação e repetição sem duplicar', () async {
    final p = await repo.importar(exemplo(), previa:true);
    expect(p.itens,1);
    expect(await db.select(db.itens).get(),isEmpty);
    expect(await db.select(db.dadosWeb).get(),isEmpty);
    final r = await repo.importar(exemplo());
    expect(r.sessoes,1);
    expect(r.cartoes,1);
    expect((await db.select(db.itens).get()).single.metaSemanal,3);
    expect((await db.select(db.cartoes).get()).single.caixa,2);
    expect((await db.select(db.cartaoTopicos).get()).single.nome,'rdf');
    final repetido = await repo.importar(exemplo());
    expect(repetido.itens,0);
    expect(repetido.sessoes,0);
    expect(repetido.cartoes,0);
    expect((await db.select(db.sessoes).get()).length,1);
  });

  test('exportação usa formato Web, refs consistentes, preserva extras sem social', () async {
    await repo.importar(exemplo());
    final dados = lerArquivoWeb(utf8.encode(await repo.exportar()));
    expect(dados['formato'],'academic-tracker');
    expect(dados['versao'],1);
    expect(dados['seguindo'],isEmpty);
    expect(dados['perfil'],isNull);
    expect(dados['itens'][0]['autores'][0]['sobrenome'],'Silva');
    expect(dados['registros'][0]['visibilidade'],'privado');
    expect(dados['sessoes'][0]['item'],dados['itens'][0]['ref']);
    expect(dados['colecoes'][0]['entradas'][0]['item'],dados['itens'][0]['ref']);
    expect(dados['consultas'][0]['de'],dados['itens'][0]['ref']);
    expect(dados['meta']['valor'],3);
    final restaurado = AppDatabase(NativeDatabase.memory());
    try {
      await PortabilidadeRepository(restaurado).importar(dados);
      expect((await restaurado.select(restaurado.sessoes).get()).single.minutos,25);
      expect((await restaurado.select(restaurado.cartoes).get()).single.proximaRevisao,'2026-12-29');
    } finally {
      await restaurado.close();
    }
  });

  test('referência inválida causa rollback integral', () async {
    final dados = exemplo();
    dados['sessoes'][0]['item'] = 'inexistente';
    await expectLater(repo.importar(dados),throwsFormatException);
    expect(await db.select(db.itens).get(),isEmpty);
    expect(await db.select(db.sessoes).get(),isEmpty);
  });
}
