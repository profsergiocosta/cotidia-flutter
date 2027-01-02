import 'package:flutter/services.dart';

/// Lê o identificador do pacote instalado, inclusive builds com override.
Future<String?> lerVersaoCotidia() async {
  try {
    final versao = await const MethodChannel('cotidia/versao')
        .invokeMethod<String>('getVersion');
    return versao == null || versao.trim().isEmpty ? null : versao;
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  }
}
