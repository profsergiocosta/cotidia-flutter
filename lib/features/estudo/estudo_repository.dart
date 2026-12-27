import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../core/database/app_database.dart';
import '../biblioteca/regras_item.dart';

class EstudoRepository {
  EstudoRepository(this.db, {DateTime Function()? clock}) : clock = clock ?? DateTime.now;
  final AppDatabase db;
  final DateTime Function() clock;

  Stream<List<SessaoLocal>> observar(String itemId) => (db.select(db.sessoes)
    ..where((t) => t.itemId.equals(itemId))
    ..orderBy([(t) => OrderingTerm.desc(t.data), (t) => OrderingTerm.desc(t.criadaEm)])).watch();

  Stream<List<SessaoLocal>> observarTodas() => db.select(db.sessoes).watch();

  Future<void> registrar(String itemId, {required int minutos, required DateTime data,
      String nota = '', int? posicao, DateTime? inicioUtc}) async {
    if (minutos < 1 || minutos > 720) {
      throw const FormatException('Informe de 1 a 720 minutos.');
    }
    final agora = clock();
    final dia = dataCivil(data);
    if (dia.compareTo(dataCivil(agora)) > 0) throw const FormatException('A sessão não pode estar no futuro.');
    if (nota.length > 2000) throw const FormatException('Nota: limite de 2000 caracteres.');
    await db.transaction(() async {
      final item = await (db.select(db.itens)..where((t) => t.id.equals(itemId))).getSingleOrNull();
      if (item == null) throw StateError('Item não encontrado.');
      if (posicao != null && (posicao < 0 || (item.total != null && posicao > item.total!))) {
        throw const FormatException('Posição fora dos limites.');
      }
      final inicio = item.iniciadoEm == null || dia.compareTo(item.iniciadoEm!) < 0 ? dia : item.iniciadoEm!;
      final status = item.status == 'quero_estudar' ? 'estudando' : item.status;
      await db.into(db.sessoes).insert(SessoesCompanion.insert(
        id: const Uuid().v4(), itemId: itemId, data: dia, minutos: minutos,
        nota: Value(nota), posicao: Value(posicao), inicioUtc: Value(inicioUtc?.toUtc()), criadaEm: agora.toUtc()));
      await (db.update(db.itens)..where((t) => t.id.equals(itemId))).write(
        ItensCompanion(status: Value(status), iniciadoEm: Value(inicio),
          posicao: posicao == null ? const Value.absent() : Value(posicao),
          atualizadoEm: Value(agora.toUtc())));
    });
  }
}
