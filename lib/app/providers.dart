import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/app_database.dart';
import '../features/biblioteca/biblioteca_repository.dart';
import '../features/biblioteca/referencias_repository.dart';
import '../features/biblioteca/consultas_repository.dart';
import '../features/estudo/estudo_repository.dart';
import '../features/estudo/cronometro_repository.dart';
import '../features/cartoes/cartoes_repository.dart';
import '../features/portabilidade/portabilidade.dart';
import '../features/colecoes/colecoes_repository.dart';
import '../features/producoes/producoes_repository.dart';
import '../features/progresso/metas_repository.dart';
import '../features/caderno/anotacoes_repository.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => unawaited(db.close()));
  return db;
});

final bibliotecaProvider = Provider<BibliotecaRepository>((ref) =>
    BibliotecaRepository(ref.watch(databaseProvider)));
final estudoProvider = Provider<EstudoRepository>((ref) =>
    EstudoRepository(ref.watch(databaseProvider)));
final itensProvider = StreamProvider.family<List<ItemLocal>, bool>((ref, archived) =>
    ref.watch(bibliotecaProvider).observar(arquivados: archived));
final itemProvider = StreamProvider.family<ItemLocal?, String>((ref, id) =>
    ref.watch(bibliotecaProvider).observarItem(id));
final sessoesProvider = StreamProvider.family<List<SessaoLocal>, String>((ref, id) =>
    ref.watch(estudoProvider).observar(id));
final todasSessoesProvider = StreamProvider<List<SessaoLocal>>((ref) =>
    ref.watch(estudoProvider).observarTodas());

final cronometroRepositoryProvider = Provider<CronometroRepository>((ref) =>
    CronometroRepository(ref.watch(databaseProvider)));
final cronometroProvider = StreamProvider<CronometroLocal?>((ref) =>
    ref.watch(cronometroRepositoryProvider).observar());

// Atualiza o dia civil mesmo se o app permanecer aberto à meia-noite.
final diaAtualProvider = StreamProvider<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream.periodic(const Duration(seconds: 30), (_) => DateTime.now());
});

final cartoesRepositoryProvider = Provider<CartoesRepository>((ref) =>
    CartoesRepository(ref.watch(databaseProvider)));
final cartoesProvider = StreamProvider<List<CartaoComTopicos>>((ref) =>
    ref.watch(cartoesRepositoryProvider).observar());

final portabilidadeProvider = Provider<PortabilidadeRepository>((ref) =>
    PortabilidadeRepository(ref.watch(databaseProvider)));

final colecoesRepositoryProvider = Provider<ColecoesRepository>((ref) => ColecoesRepository(ref.watch(databaseProvider)));
final colecoesProvider = StreamProvider<List<ColecaoLocal>>((ref) => ref.watch(colecoesRepositoryProvider).observar());

final producoesRepositoryProvider = Provider<ProducoesRepository>((ref) => ProducoesRepository(ref.watch(databaseProvider)));
final dadosProducaoProvider = StreamProvider<DadosProducao>((ref) => ref.watch(producoesRepositoryProvider).observar());

final metasRepositoryProvider=Provider<MetasRepository>((ref)=>MetasRepository(ref.watch(databaseProvider)));
final metasProvider=StreamProvider<MetasLocais>((ref)=>ref.watch(metasRepositoryProvider).observar());

final anotacoesRepositoryProvider=Provider<AnotacoesRepository>((ref)=>AnotacoesRepository(ref.watch(databaseProvider)));
final anotacoesProvider=StreamProvider<List<AnotacaoLocal>>((ref)=>ref.watch(anotacoesRepositoryProvider).observar());

final referenciasRepositoryProvider = Provider<ReferenciasRepository>((ref) =>
    ReferenciasRepository(ref.watch(databaseProvider)));
final referenciasProvider = StreamProvider<List<ReferenciaLocal>>((ref) =>
    ref.watch(referenciasRepositoryProvider).observar());

final consultasRepositoryProvider = Provider<ConsultasRepository>((ref) =>
    ConsultasRepository(ref.watch(databaseProvider)));
final consultasProvider = StreamProvider<List<ConsultaLocal>>((ref) =>
    ref.watch(consultasRepositoryProvider).observar());

final topicosItensProvider = StreamProvider<Map<String, List<String>>>((ref) =>
    ref.watch(bibliotecaProvider).observarTopicos());
