import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/app_database.dart';
import '../features/biblioteca/biblioteca_repository.dart';
import '../features/estudo/estudo_repository.dart';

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
