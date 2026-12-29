import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Preferência local de interface. Não pertence ao backup nem ao banco.
class PreferenciaGuia {
  const PreferenciaGuia({this.diretorio});
  final Future<Directory> Function()? diretorio;

  Future<File> _arquivo() async {
    final dir = await (diretorio ?? getApplicationSupportDirectory)();
    return File(p.join(dir.path, 'primeiros-passos.txt'));
  }

  Future<bool?> ler() async {
    try {
      final f = await _arquivo();
      if (!await f.exists()) return null;
      return switch ((await f.readAsString()).trim()) {
        'mostrar' => true,
        'ocultar' => false,
        _ => null,
      };
    } catch (_) {
      return null;
    }
  }

  Future<void> salvar(bool mostrar) async {
    final f = await _arquivo();
    await f.parent.create(recursive: true);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(mostrar ? 'mostrar' : 'ocultar', flush: true);
    await tmp.rename(f.path);
  }
}

final preferenciaGuiaProvider = Provider<PreferenciaGuia>((ref) => const PreferenciaGuia());
final guiaProvider = AsyncNotifierProvider<ControladorGuia, bool?>(ControladorGuia.new);

class ControladorGuia extends AsyncNotifier<bool?> {
  Future<void> _fila = Future.value();

  @override
  Future<bool?> build() => ref.watch(preferenciaGuiaProvider).ler();

  Future<void> definir(bool mostrar) async {
    final preferencia = ref.read(preferenciaGuiaProvider);
    state = AsyncData(mostrar);
    final gravacao = _fila.then((_) => preferencia.salvar(mostrar));
    // A falha de uma preferência opcional não pode invalidar uma importação
    // já concluída nem impedir o uso do app nesta sessão.
    _fila = gravacao.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    await _fila;
  }
}
