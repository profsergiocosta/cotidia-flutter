import 'dart:io';
// Mantém a API Material do SDK durante a migração para material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/database/app_database.dart';
import 'cronometro_notificacao.dart' show dadosNotificacao;

const _canal = MethodChannel('cotidia/cronometro');

Future<String?> restaurarNotificacaoCronometro(CronometroLocal timer, String titulo,
    {DateTime? agora}) => _canal.invokeMethod<String>('restore',
      dadosNotificacao(timer, titulo, agora ?? DateTime.now()));

class ConfigNotificacaoCronometro extends ConsumerWidget {
  const ConfigNotificacaoCronometro({super.key});

  Future<void> _configurar(BuildContext context) async {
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
  }

  Future<void> _restaurar(BuildContext context, WidgetRef ref) async {
    final timer = ref.read(cronometroProvider).value;
    if (timer == null) return;
    final titulo = ref.read(itemProvider(timer.itemId)).value?.titulo ?? 'Sessão de estudo';
    try {
      final resultado = await restaurarNotificacaoCronometro(timer, titulo);
      if (!context.mounted) return;
      final mensagem = switch (resultado) {
        'sent' => 'Notificação solicitada. Confira a barra de notificações.',
        'blocked' => 'O Android está bloqueando as notificações do cronômetro.',
        'inactive' => 'Não há sessão ativa.',
        _ => 'Não foi possível restaurar a notificação.',
      };
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(mensagem),
        action: resultado == 'blocked' ? SnackBarAction(label: 'Configurar',
          onPressed: () => _configurar(context)) : null));
    } on PlatformException {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Não foi possível mostrar a notificação. Confira as permissões do Android.')));
      }
    } on MissingPluginException {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('A notificação não está disponível nesta plataforma.')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!Platform.isAndroid) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      OutlinedButton.icon(
        icon: const Icon(Icons.notifications_active_outlined),
        label: const Text('Mostrar notificação'),
        onPressed: () => _restaurar(context, ref)),
      TextButton.icon(
        icon: const Icon(Icons.settings_outlined),
        label: const Text('Configurar notificação do cronômetro'),
        onPressed: () => _configurar(context)),
    ]);
  }
}
