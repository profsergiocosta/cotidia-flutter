import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/biblioteca/biblioteca_repository.dart';
import 'package:cotidia/features/biblioteca/regras_item.dart';
import 'package:cotidia/features/cartoes/cartoes_repository.dart';
import 'package:cotidia/features/caderno/diario.dart';
import 'package:cotidia/features/estudo/cronometro_repository.dart';
import 'package:cotidia/features/estudo/estudo_repository.dart';

void main() {
  late AppDatabase db;
  late CartoesRepository repo;
  late DateTime agora;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    agora = DateTime(2026, 12, 27, 10);
    repo = CartoesRepository(db, clock: () => agora);
  });
  tearDown(() => db.close());

  test('CRUD, tópicos, origem, deduplicação e preservação da agenda', () async {
    final item = await BibliotecaRepository(db).salvar(titulo: 'Cartografia', tipo: TipoItem.livro,
      status: StatusItem.queroEstudar);
    final id = await repo.salvar(frente: '  O que é GIS?', verso: 'Sistema', itemId: item,
      topicos: [' GIS ', 'gis', 'mapas']);
    final c = (await repo.observar().first).single;
    expect(c.cartao.itemId, item);
    expect(c.topicos, ['gis', 'mapas']);
    await expectLater(repo.salvar(frente: 'o que é   gis?'), throwsFormatException);
    expect(await repo.responder(id, true, quando: agora), isTrue);
    expect(await repo.responder(id, true, quando: agora), isFalse);
    final rev = (await repo.observar().first).single.cartao;
    expect(rev.caixa, 1);
    expect(rev.proximaRevisao, '2026-12-28');
    await repo.salvar(id: id, frente: 'Defina GIS', verso: 'Sistema de informações',
      topicos: ['mapas']);
    final editado = (await repo.observar().first).single;
    expect(editado.cartao.caixa, 1);
    expect(editado.topicos, ['mapas']);
    await repo.remover(id);
    expect(await repo.observar().first, isEmpty);
    expect(await db.select(db.cartaoTopicos).get(), isEmpty);
  });

  test('seleciona vencidos antes de novos, revisão antecipada e erro', () async {
    final a = await repo.salvar(frente: 'A');
    await repo.salvar(frente: 'B');
    final c = await repo.salvar(frente: 'C');
    await repo.responder(a, true, quando: agora);
    await repo.responder(c, false, quando: agora);
    final lista = await repo.observar().first;
    final rodada = selecionarRodada(lista, agora);
    expect(rodada.map((c) => c.cartao.frente), ['C', 'B']);
    expect(selecionarRodada(lista, agora, todos: true).length, 3);
  });

  test('tempo da revisão diário, deduplicação e bloqueio durante cronômetro', () async {
    final c = await repo.salvar(frente: 'RDF', topicos: ['dados']);
    await repo.responder(c, true, quando: agora);
    expect(await repo.registrarTempo('r0', 29, quando: agora), 0);
    expect(await repo.registrarTempo('r1', 60, quando: agora), 1);
    expect(await repo.registrarTempo('r1', 60, quando: agora), 0);
    expect(await repo.registrarTempo('r2', 120, quando: agora), 2);
    final sessoes = await EstudoRepository(db).observar(idPraticaRevisao).first;
    expect(sessoes.single.minutos, 3);
    expect(sessoes.single.nota, contains('1 (dados 1)'));
    final outro = await BibliotecaRepository(db).salvar(titulo: 'Livro', tipo: TipoItem.livro,
      status: StatusItem.estudando);
    await CronometroRepository(db).iniciar(outro);
    expect(await repo.registrarTempo('r3', 120, quando: agora), 0);
  });

  test('diário reconhece marcas do original e agrupa citações', () {
    final blocos = blocosNota('Resumo: teste\n> um\n> dois\nIdeia: exemplo\nDúvida: como?\nDestaque: trecho\nLivre');
    expect(blocos.map((b) => b.tipo), [TipoNota.resumo, TipoNota.destaque,
      TipoNota.ideia, TipoNota.duvida, TipoNota.destaque, TipoNota.texto]);
    expect(blocos[1].texto, 'um\ndois');
  });
}
