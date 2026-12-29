import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/biblioteca/biblioteca_repository.dart';
import 'package:cotidia/features/biblioteca/regras_item.dart';
import 'package:cotidia/features/estudo/cronometro_repository.dart';
import 'package:cotidia/features/estudo/cronometro_notificacao.dart';
import 'package:cotidia/features/estudo/cronometro_notificacao_config.dart';
import 'package:cotidia/features/estudo/estudo_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late BibliotecaRepository biblioteca;
  late CronometroRepository timer;
  late DateTime agora;
  late String id;
  setUp(() async {
    agora = DateTime(2026, 12, 27, 10);
    db = AppDatabase(NativeDatabase.memory());
    biblioteca = BibliotecaRepository(db, clock: () => agora);
    timer = CronometroRepository(db, clock: () => agora);
    id = await biblioteca.salvar(titulo: 'Cartografia', tipo: TipoItem.livro,
      status: StatusItem.queroEstudar, total: 288);
  });
  tearDown(() => db.close());

  test('tempo ativo exclui pausas e intervalo, salva nota e progresso uma única vez', () async {
    await timer.iniciar(id, foco: true);
    final token = (await timer.atual())!.token;
    await expectLater(timer.iniciar(id), throwsFormatException);
    agora = agora.add(const Duration(minutes: 10));
    await timer.pausar(token, intervalo: true);
    agora = agora.add(const Duration(minutes: 5));
    expect(segundosEstudados((await timer.atual())!, agora), 600);
    await timer.continuar(token);
    agora = agora.add(const Duration(minutes: 15));
    expect(segundosEstudados((await timer.atual())!, agora), 1500);
    await timer.maisFoco(token);
    expect((await timer.atual())!.focoSegundos, 3000);
    await timer.anotar(token, 'Resumo: dados abertos');
    await timer.pausar(token);
    await timer.salvar(token, minutos: 25, posicao: 32);
    expect(await timer.atual(), isNull);
    final sessoes = await EstudoRepository(db).observar(id).first;
    expect(sessoes.single.minutos, 25);
    expect(sessoes.single.nota, 'Resumo: dados abertos');
    expect(sessoes.single.inicioUtc, isNotNull);
    expect((await biblioteca.observarItem(id).first)!.posicao, 32);
    await expectLater(timer.salvar(token, minutos: 25), throwsStateError);
    expect((await EstudoRepository(db).observar(id).first).length, 1);
  });

  test('erro ao salvar mantém cronômetro; descartar não registra', () async {
    await timer.iniciar(id);
    final c = (await timer.atual())!;
    await expectLater(timer.salvar(c.token, minutos: 12, posicao: 999), throwsFormatException);
    expect((await timer.atual())!.token, c.token);
    await timer.descartar(c.token);
    expect(await timer.atual(), isNull);
    expect(await EstudoRepository(db).observar(id).first, isEmpty);
  });

  test('notificação usa tempo ativo e para de contar ao pausar', () async {
    await timer.iniciar(id);
    agora = agora.add(const Duration(minutes: 2, seconds: 5));
    final c = (await timer.atual())!;
    final dados = dadosNotificacao(c, 'Cartografia', agora);
    expect(dados['rodando'], isTrue);
    expect(dados['segundos'], 125);
    expect(dados['inicioContagemMs'], agora.millisecondsSinceEpoch - 125000);
    await timer.pausar(c.token);
    agora = agora.add(const Duration(minutes: 10));
    final pausado = dadosNotificacao((await timer.atual())!, 'Cartografia', agora);
    expect(pausado['rodando'], isFalse);
    expect(pausado['segundos'], 125);
  });

  test('relógio retrocedido não gera duração negativa', () async {
    await timer.iniciar(id);
    agora = agora.subtract(const Duration(hours: 1));
    expect(segundosEstudados((await timer.atual())!, agora), 0);
  });

  test('migração da versão 1 e restauração do cronômetro em arquivo', () async {
    final dir = await Directory.systemTemp.createTemp('cotidia_timer_');
    final arquivo = File('${dir.path}/cotidia.sqlite');
    try {
      final antiga = AppDatabase(NativeDatabase(arquivo));
      try {
        await BibliotecaRepository(antiga).salvar(titulo: 'Livro antigo',
          tipo: TipoItem.livro, status: StatusItem.queroEstudar);
        await antiga.customStatement('DROP TABLE cronometros');
        await antiga.customStatement('DROP TABLE cartao_topicos');
        await antiga.customStatement('DROP TABLE rodadas_revisao');
        await antiga.customStatement('DROP TABLE dados_web');
        // Reconstrói também as diferenças da versão 5 para simular v1 de verdade.
        await antiga.customStatement('DROP TABLE anotacoes');
        await antiga.customStatement('ALTER TABLE cartoes DROP COLUMN colecao_id');
        await antiga.customStatement('PRAGMA user_version = 1');
      } finally {
        await antiga.close();
      }
      final migrada = AppDatabase(NativeDatabase(arquivo));
      try {
        final itens = await migrada.select(migrada.itens).get();
        expect(itens.single.titulo, 'Livro antigo');
        final t = CronometroRepository(migrada, clock: () => agora);
        await t.iniciar(itens.single.id);
      } finally {
        await migrada.close();
      }
      agora = agora.add(const Duration(minutes: 7));
      final reaberta = AppDatabase(NativeDatabase(arquivo));
      try {
        final c = (await CronometroRepository(reaberta).atual())!;
        expect(segundosEstudados(c, agora), 420);
      } finally {
        await reaberta.close();
      }
    } finally {
      await dir.delete(recursive: true);
    }
  });

  test('restaurar notificação preserva sessão ativa, tempo e pausa', () async {
    const canal = MethodChannel('cotidia/cronometro');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final chamadas = <MethodCall>[];
    var resposta = 'sent';
    messenger.setMockMethodCallHandler(canal, (call) async {
      chamadas.add(call);
      return resposta;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(canal, null));
    await timer.iniciar(id);
    agora = agora.add(const Duration(minutes: 7));
    final c = (await timer.atual())!;
    expect(await restaurarNotificacaoCronometro(c,'Cartografia',agora:agora),'sent');
    expect(chamadas.single.method,'restore');
    expect(chamadas.single.arguments['segundos'],420);
    expect(chamadas.single.arguments['rodando'],isTrue);
    expect((await timer.atual())!.token,c.token);
    await timer.pausar(c.token);
    agora = agora.add(const Duration(minutes: 3));
    resposta = 'blocked';
    final pausado = (await timer.atual())!;
    expect(await restaurarNotificacaoCronometro(pausado,'Cartografia',agora:agora),'blocked');
    expect(chamadas.last.arguments['segundos'],420);
    expect(chamadas.last.arguments['rodando'],isFalse);
    expect((await timer.atual())!.token,c.token);
    expect(await EstudoRepository(db).observar(id).first,isEmpty);
  });
}
