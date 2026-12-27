import 'dart:math' as math;
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../core/database/app_database.dart';
import 'estudo_repository.dart';

int segundosEstudados(CronometroLocal c, DateTime agora) =>
    c.segundosAtivos + (c.trechoUtc == null ? 0 :
      math.max(0, agora.toUtc().difference(c.trechoUtc!).inSeconds));

int minutosSugeridos(CronometroLocal c, DateTime agora) =>
    (segundosEstudados(c, agora) / 60).round().clamp(1, 720).toInt();

class CronometroRepository {
  CronometroRepository(this.db, {DateTime Function()? clock})
      : clock = clock ?? DateTime.now;
  final AppDatabase db;
  final DateTime Function() clock;

  Stream<CronometroLocal?> observar() => db.select(db.cronometros).watchSingleOrNull();
  Future<CronometroLocal?> atual() => db.select(db.cronometros).getSingleOrNull();

  Future<CronometroLocal> _validar(String token) async {
    final c = await atual();
    if (c == null || c.token != token) {
      throw StateError('O cronômetro já foi encerrado.');
    }
    return c;
  }

  Future<void> iniciar(String itemId, {bool foco = false}) => db.transaction(() async {
    if (itemId == 'cotidia:revisao-cartoes') {
      throw const FormatException('A revisão de cartões registra o próprio tempo.');
    }
    if (await atual() != null) {
      throw const FormatException('Encerre o cronômetro atual antes de começar outro.');
    }
    final item = await (db.select(db.itens)..where((t) => t.id.equals(itemId))).getSingleOrNull();
    if (item == null || item.arquivado) {
      throw const FormatException('Escolha um item não arquivado.');
    }
    final agora = clock().toUtc();
    await db.into(db.cronometros).insert(CronometrosCompanion.insert(
      id: const Value(1), token: const Uuid().v4(), itemId: itemId,
      inicioUtc: agora, trechoUtc: Value(agora),
      focoSegundos: Value(foco ? 1500 : null)));
  });

  Future<void> _escrever(String token, CronometrosCompanion dados) async {
    await (db.update(db.cronometros)..where((t) => t.token.equals(token))).write(dados);
  }

  Future<void> pausar(String token, {bool intervalo = false}) => db.transaction(() async {
    final c = await _validar(token);
    final agora = clock().toUtc();
    await _escrever(token, CronometrosCompanion(
      segundosAtivos: Value(segundosEstudados(c, agora)),
      trechoUtc: const Value(null),
      pausaAteUtc: Value(intervalo ? agora.add(const Duration(minutes: 5)) : null)));
  });

  Future<void> continuar(String token) => db.transaction(() async {
    final c = await _validar(token);
    if (c.trechoUtc == null) {
      await _escrever(token, CronometrosCompanion(trechoUtc: Value(clock().toUtc()),
        pausaAteUtc: const Value(null)));
    }
  });

  Future<void> maisFoco(String token) => db.transaction(() async {
    final c = await _validar(token);
    final alvo = c.focoSegundos;
    if (alvo != null) {
      await _escrever(token, CronometrosCompanion(focoSegundos: Value(alvo + 1500)));
    }
  });

  Future<void> anotar(String token, String nota) => db.transaction(() async {
    await _validar(token);
    if (nota.length > 2000) {
      throw const FormatException('Nota: limite de 2000 caracteres.');
    }
    await _escrever(token, CronometrosCompanion(nota: Value(nota)));
  });

  Future<void> descartar(String token) => db.transaction(() async {
    await _validar(token);
    await (db.delete(db.cronometros)..where((t) => t.token.equals(token))).go();
  });

  Future<void> salvar(String token, {required int minutos, int? posicao}) =>
    db.transaction(() async {
      final c = await _validar(token);
      // Uma transação inclui o registro, o progresso e a remoção do timer.
      await EstudoRepository(db, clock: clock).registrar(c.itemId, minutos: minutos,
        data: c.inicioUtc.toLocal(), inicioUtc: c.inicioUtc, nota: c.nota, posicao: posicao);
      await (db.delete(db.cronometros)..where((t) => t.token.equals(token))).go();
    });
}
