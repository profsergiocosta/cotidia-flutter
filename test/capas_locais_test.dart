import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/core/ui/capas_locais.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('capa redimensionada, isolada por item, substituída e removida', () async {
    final dir = await Directory.systemTemp.createTemp('cotidia-capas');
    addTearDown(() => dir.delete(recursive: true));
    final repo = CapasLocais(diretorio: () async => dir);
    addTearDown(repo.alteracoes.dispose);
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawRect(const ui.Rect.fromLTWH(0, 0, 900, 1200),
      ui.Paint()..color = const ui.Color(0xFF1464B9));
    final picture = recorder.endRecording();
    final original = await picture.toImage(900, 1200);
    final png = (await original.toByteData(format: ui.ImageByteFormat.png))!;
    original.dispose();
    picture.dispose();
    final bytes = png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
    expect(await repo.ler('a'), isNull);
    await repo.salvar('a', bytes);
    final salvo = (await repo.ler('a'))!;
    final codec = await ui.instantiateImageCodec(salvo);
    final frame = await codec.getNextFrame();
    expect(frame.image.width, 480);
    expect(frame.image.height, 640);
    frame.image.dispose();
    codec.dispose();
    expect(await repo.ler('b'), isNull);
    // Um arquivo inválido não deve destruir a capa anterior.
    await expectLater(repo.salvar('a', Uint8List(4)), throwsA(anything));
    expect(await repo.ler('a'), salvo);
    await repo.salvar('a', bytes);
    expect(repo.alteracoes.value, 2);
    await repo.remover('a');
    expect(await repo.ler('a'), isNull);
    expect(repo.alteracoes.value, 3);
  });
}
