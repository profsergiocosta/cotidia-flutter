import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

@DataClassName('ItemLocal')
class Itens extends Table {
  TextColumn get id => text()();
  TextColumn get titulo => text().withLength(min: 1, max: 500)();
  TextColumn get tipo => text().withDefault(const Constant('outro'))();
  TextColumn get status => text().withDefault(const Constant('quero_estudar'))();
  TextColumn get grau => text().withDefault(const Constant(''))();
  TextColumn get doi => text().nullable().unique()();
  TextColumn get isbn => text().nullable().unique()();
  TextColumn get url => text().withDefault(const Constant(''))();
  IntColumn get ano => integer().nullable()();
  TextColumn get notas => text().withDefault(const Constant(''))();
  // A expressão é processada pelo gerador de código do Drift.
  // ignore: recursive_getters
  IntColumn get avaliacao => integer().nullable().check(avaliacao.isBetweenValues(0, 5))();
  // A expressão é processada pelo gerador de código do Drift.
  // ignore: recursive_getters
  IntColumn get posicao => integer().nullable().check(posicao.isBiggerOrEqualValue(0))();
  // A expressão é processada pelo gerador de código do Drift.
  // ignore: recursive_getters
  IntColumn get total => integer().nullable().check(total.isBiggerThanValue(0))();
  TextColumn get medida => text().withDefault(const Constant(''))();
  TextColumn get iniciadoEm => text().nullable()();
  TextColumn get concluidoEm => text().nullable()();
  // A expressão é processada pelo gerador de código do Drift.
  // ignore: recursive_getters
  IntColumn get metaSemanal => integer().nullable().check(metaSemanal.isBetweenValues(1, 7))();
  TextColumn get terminarAte => text().nullable()();
  BoolColumn get arquivado => boolean().withDefault(const Constant(false))();
  BoolColumn get producao => boolean().withDefault(const Constant(false))();
  DateTimeColumn get criadoEm => dateTime()();
  DateTimeColumn get atualizadoEm => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('SessaoLocal')
class Sessoes extends Table {
  TextColumn get id => text()();
  TextColumn get itemId => text().references(Itens, #id, onDelete: KeyAction.cascade)();
  TextColumn get data => text()();
  // A expressão é processada pelo gerador de código do Drift.
  // ignore: recursive_getters
  IntColumn get minutos => integer().check(minutos.isBetweenValues(1, 1440))();
  TextColumn get nota => text().withDefault(const Constant(''))();
  IntColumn get posicao => integer().nullable()();
  DateTimeColumn get inicioUtc => dateTime().nullable()();
  DateTimeColumn get criadaEm => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CartaoLocal')
class Cartoes extends Table {
  TextColumn get id => text()();
  TextColumn get colecaoId => text().nullable()();
  TextColumn get itemId => text().nullable().references(Itens, #id, onDelete: KeyAction.setNull)();
  TextColumn get frente => text().withLength(min: 1, max: 1000)();
  TextColumn get verso => text().withDefault(const Constant(''))();
  TextColumn get exemplo => text().withDefault(const Constant(''))();
  TextColumn get referencia => text().withDefault(const Constant(''))();
  TextColumn get chave => text().unique()();
  // A expressão é processada pelo gerador de código do Drift.
  // ignore: recursive_getters
  IntColumn get caixa => integer().withDefault(const Constant(0)).check(caixa.isBetweenValues(0, 6))();
  TextColumn get proximaRevisao => text().nullable()();
  DateTimeColumn get revisadoEm => dateTime().nullable()();
  DateTimeColumn get criadoEm => dateTime()();
  DateTimeColumn get atualizadoEm => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

// Uma única linha representa a sessão ainda não registrada.
@DataClassName('CronometroLocal')
class Cronometros extends Table {
  IntColumn get id => integer()();
  TextColumn get token => text().unique()();
  TextColumn get itemId => text().references(Itens, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get inicioUtc => dateTime()();
  DateTimeColumn get trechoUtc => dateTime().nullable()();
  IntColumn get segundosAtivos => integer().withDefault(const Constant(0))();
  IntColumn get focoSegundos => integer().nullable()();
  DateTimeColumn get pausaAteUtc => dateTime().nullable()();
  TextColumn get nota => text().withDefault(const Constant(''))();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('TopicoCartaoLocal')
class CartaoTopicos extends Table {
  TextColumn get cartaoId => text().references(Cartoes, #id, onDelete: KeyAction.cascade)();
  TextColumn get nome => text()();
  @override
  Set<Column> get primaryKey => {cartaoId, nome};
}

@DataClassName('RodadaRevisaoLocal')
class RodadasRevisao extends Table {
  TextColumn get id => text()();
  DateTimeColumn get criadaEm => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

// Metadados do formato Web ainda sem interface local, preservados para reexportar.
@DataClassName('DadosWebLocal')
class DadosWeb extends Table {
  IntColumn get id => integer()();
  TextColumn get json => text()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('AnotacaoLocal')
class Anotacoes extends Table {
  TextColumn get id => text()();
  TextColumn get titulo => text().withLength(min:0,max:200)();
  TextColumn get texto => text().withDefault(const Constant(''))();
  TextColumn get itemId => text().nullable().references(Itens,#id,onDelete:KeyAction.setNull)();
  // Coleções estão em DadosWeb; o repositório valida e desfaz vínculos ao excluir.
  TextColumn get colecaoId => text().nullable()();
  TextColumn get topicosJson => text().withDefault(const Constant('[]'))();
  BoolColumn get fixada => boolean().withDefault(const Constant(false))();
  DateTimeColumn get criadoEm => dateTime()();
  DateTimeColumn get atualizadoEm => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Itens, Sessoes, Cartoes, Cronometros, CartaoTopicos, RodadasRevisao, DadosWeb, Anotacoes])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _open());
  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement('CREATE INDEX idx_sessoes_item_data ON sessoes (item_id, data)');
      await customStatement('CREATE INDEX idx_sessoes_data ON sessoes (data)');
      await customStatement('CREATE INDEX idx_cartoes_revisao ON cartoes (proxima_revisao)');
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(cronometros);
      }
      if (from < 3) {
        await m.createTable(cartaoTopicos);
        await m.createTable(rodadasRevisao);
      }
      if (from < 4) {
        await m.createTable(dadosWeb);
      }
      if (from < 5) {
        await m.addColumn(cartoes,cartoes.colecaoId);
        await m.createTable(anotacoes);
      } else if (from < 6) {
        await m.alterTable(TableMigration(anotacoes));
      }
    },
    beforeOpen: (_) async => customStatement('PRAGMA foreign_keys = ON'),
  );

  static QueryExecutor _open() => LazyDatabase(() async {
    final dir = await getApplicationSupportDirectory();
    return NativeDatabase.createInBackground(File(p.join(dir.path, 'cotidia.sqlite')));
  });
}
