import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/biblioteca/biblioteca_repository.dart';
import 'package:cotidia/features/biblioteca/regras_item.dart';
import 'package:cotidia/features/estudo/estudo_repository.dart';
import 'package:cotidia/features/estudo/cronometro_repository.dart';
import 'package:cotidia/features/habitos/habitos.dart';

void main() {
  test('semana de segunda a domingo, sem contar datas futuras', () {
    final hoje = DateTime(2026, 12, 24); // quinta
    final semana = SemanaHabito(datas: {'2026-12-21', '2026-12-24', '2026-12-25'},
      meta: 4, hoje: hoje);
    expect(semana.feitos, 2);
    expect(semana.feitoHoje, isTrue);
    expect(semana.noRitmo, isTrue);
    expect(semana.cumprida, isFalse);
    expect(SemanaHabito(datas: {'2026-12-21'}, meta: 7, hoje: hoje).noRitmo, isFalse);
  });

  test('força sobe aos poucos, semana incompleta não penaliza', () {
    final datas = {'2026-12-07', '2026-12-08', '2026-12-14', '2026-12-15'};
    final f = forcaDoHabito(datas: datas, meta: 2, hoje: DateTime(2026, 12, 23));
    expect(f.percentual, 44);
    expect(f.semanas, 2);
    expect(f.rotulo, 'em formação');
    final depois = forcaDoHabito(datas: datas, meta: 2, hoje: DateTime(2026, 12, 28));
    expect(depois.percentual, 33);
    expect(depois.semanas, 3);
  });

  test('semana atual cumprida conta imediatamente e datas futuras não contam', () {
    final f = forcaDoHabito(datas: {'2026-12-21', '2026-12-22', '2026-12-27'},
      meta: 2, hoje: DateTime(2026, 12, 22));
    expect(f.percentual, 25);
    expect(f.semanas, 1);
    expect(forcaDoHabito(datas: {}, meta: 2, hoje: DateTime(2026, 12, 22)).percentual, 0);
  });

  test('meta, atalho feito idempotente, integração com cronômetro e remoção', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var hoje = DateTime(2026, 12, 21, 10);
    final biblioteca = BibliotecaRepository(db, clock: () => hoje);
    final estudo = EstudoRepository(db, clock: () => hoje);
    final timer = CronometroRepository(db, clock: () => hoje);
    final id = await biblioteca.salvar(titulo: 'Inglês', tipo: TipoItem.pratica,
      status: StatusItem.queroEstudar);
    await expectLater(biblioteca.definirMetaSemanal(id, 8), throwsFormatException);
    await biblioteca.definirMetaSemanal(id, 4);
    expect((await biblioteca.observarItem(id).first)!.metaSemanal, 4);
    await estudo.registrarHabitoHoje(id, minutos: 10, diaEsperado: dataCivil(hoje));
    await expectLater(estudo.registrarHabitoHoje(id, minutos: 10, diaEsperado: dataCivil(hoje)),
      throwsFormatException);
    expect((await estudo.observar(id).first).single.minutos, 10);
    hoje = hoje.add(const Duration(days: 1));
    await timer.iniciar(id);
    await expectLater(estudo.registrarHabitoHoje(id, minutos: 10, diaEsperado: dataCivil(hoje)),
      throwsFormatException);
    final c = (await timer.atual())!;
    await timer.salvar(c.token, minutos: 15);
    final sessoes = await estudo.observar(id).first;
    expect(sessoes.length, 2);
    final semana = SemanaHabito(datas: sessoes.map((s) => s.data).toSet(), meta: 4, hoje: hoje);
    expect(semana.feitos, 2);
    await biblioteca.definirMetaSemanal(id, null);
    expect((await biblioteca.observarItem(id).first)!.metaSemanal, isNull);
    expect((await estudo.observar(id).first).length, 2);
  });
}
