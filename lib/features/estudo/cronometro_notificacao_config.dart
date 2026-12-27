import 'dart:io';
// Mantém a API Material do SDK durante a migração para material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _canal = MethodChannel('cotidia/cronometro');
class ConfigNotificacaoCronometro extends StatelessWidget {
  const ConfigNotificacaoCronometro({super.key});
  @override
  Widget build(BuildContext context) {
    if (!Platform.isAndroid) return const SizedBox.shrink();
    return TextButton.icon(
      icon: const Icon(Icons.notifications_outlined),
      label: const Text('Configurar notificação do cronômetro'),
      onPressed: () async {
        try {
          await _canal.invokeMethod<void>('settings');
        } on PlatformException {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Abra Configurações do Android → Cotidia → Notificações.')));
          }
        } on MissingPluginException {
          // A configuração nativa só está disponível no Android.
        }
      });
  }
}
