import 'dart:io';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Preferência de interface independente do banco de estudos e do JSON Web.
class PreferenciaTema {
  const PreferenciaTema({this.diretorio});
  final Future<Directory> Function()? diretorio;

  Future<File> _arquivo() async {
    final dir = await (diretorio ?? getApplicationSupportDirectory)();
    return File(p.join(dir.path, 'aparencia.txt'));
  }

  Future<ThemeMode> ler() async {
    try {
      final f = await _arquivo();
      if (!await f.exists()) return ThemeMode.system;
      final nome = (await f.readAsString()).trim();
      return ThemeMode.values.firstWhere((modo) => modo.name == nome,
        orElse: () => ThemeMode.system);
    } catch (_) {
      return ThemeMode.system;
    }
  }

  Future<void> salvar(ThemeMode modo) async {
    final f = await _arquivo();
    await f.parent.create(recursive: true);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(modo.name, flush: true);
    await tmp.rename(f.path);
  }
}

final preferenciaTemaProvider = Provider<PreferenciaTema>((ref) => const PreferenciaTema());
final temaProvider = AsyncNotifierProvider<ControladorTema, ThemeMode>(ControladorTema.new);

class ControladorTema extends AsyncNotifier<ThemeMode> {
  Future<void> _fila = Future<void>.value();

  @override
  Future<ThemeMode> build() => ref.watch(preferenciaTemaProvider).ler();

  Future<void> mudar(ThemeMode modo) async {
    final preferencia = ref.read(preferenciaTemaProvider);
    state = AsyncData(modo);
    // Serializa os salvamentos para que a última escolha sempre prevaleça.
    final gravacao = _fila.then((_) => preferencia.salvar(modo));
    _fila = gravacao.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    await gravacao;
  }
}

Future<ThemeMode?> escolherAparencia(BuildContext context, ThemeMode atual) =>
  showDialog<ThemeMode>(context: context, builder: (ctx) => SimpleDialog(
    title: const Text('Aparência'),
    children: [
      for (final (modo, rotulo, icone) in [
        (ThemeMode.light, 'Claro', Icons.light_mode_outlined),
        (ThemeMode.dark, 'Escuro', Icons.dark_mode_outlined),
        (ThemeMode.system, 'Seguir o sistema', Icons.smartphone_outlined),
      ])
        Semantics(selected: atual == modo, child: SimpleDialogOption(
          onPressed: () => Navigator.of(ctx).pop(modo),
          child: Row(children: [
            Icon(icone),
            const SizedBox(width: 12),
            Expanded(child: Text(rotulo)),
            if (atual == modo) Icon(Icons.check, color: Theme.of(ctx).colorScheme.primary),
          ]))),
    ],
  ));
