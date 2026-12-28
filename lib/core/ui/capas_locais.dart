import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Imagens privadas, indexadas pelo ID estável do item; não fazem parte do JSON Web.
class CapasLocais {
  CapasLocais({this.diretorio});
  final Future<Directory> Function()? diretorio;
  static final instancia = CapasLocais();
  final alteracoes = ValueNotifier<int>(0);
  static const maxBytes = 12 * 1024 * 1024;

  Future<File> _arquivo(String id) async {
    final dir = await (diretorio ?? getApplicationSupportDirectory)();
    final nome = base64Url.encode(utf8.encode(id)).replaceAll('=', '');
    return File(p.join(dir.path, 'capas', '$nome.png'));
  }

  Future<bool> existe(String id) async => (await _arquivo(id)).exists();

  // Não silencie falhas de leitura ao criar um backup completo.
  Future<Uint8List?> lerParaBackup(String id) async {
    final f=await _arquivo(id);
    if(!await f.exists()) return null;
    if(await f.length()>maxBytes) throw const FormatException('Uma capa excede o limite permitido.');
    return f.readAsBytes();
  }

  Future<Uint8List?> ler(String id) async {
    try {
      final f = await _arquivo(id);
      return await f.exists() ? await f.readAsBytes() : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> salvar(String id, Uint8List bytes) async {
    if (bytes.isEmpty || bytes.length > maxBytes) {
      throw const FormatException('Escolha uma imagem de até 12 MB.');
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    ui.Image? imagem;
    try {
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      final largura = descriptor.width;
      final altura = descriptor.height;
      if (largura * altura > 40000000 || largura <= 0 || altura <= 0) {
        throw const FormatException('Imagem muito grande. Escolha uma imagem menor.');
      }
      // Mantém a proporção; nunca aumenta uma imagem pequena.
      final escala = (largura / 480 > altura / 640 ? largura / 480 : altura / 640);
      codec = await descriptor.instantiateCodec(
        targetWidth: escala > 1 ? (largura / escala).round().clamp(1, 480).toInt() : largura,
        targetHeight: escala > 1 ? (altura / escala).round().clamp(1, 640).toInt() : altura);
      imagem = (await codec.getNextFrame()).image;
      final png = await imagem.toByteData(format: ui.ImageByteFormat.png);
      if (png == null) throw const FormatException('Não foi possível converter a imagem.');
      final f = await _arquivo(id);
      await f.parent.create(recursive: true);
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsBytes(png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes), flush: true);
      await tmp.rename(f.path);
      alteracoes.value++;
    } finally {
      imagem?.dispose();
      codec?.dispose();
      descriptor?.dispose();
      buffer.dispose();
    }
  }

  Future<void> remover(String id) async {
    final f = await _arquivo(id);
    if (await f.exists()) await f.delete();
    alteracoes.value++;
  }
}
