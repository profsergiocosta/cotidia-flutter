import 'dart:async';
import 'dart:io';
// Mantém a API Material do SDK durante a migração para material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/database/app_database.dart';
import 'cronometro_repository.dart';
import 'cronometro_widget.dart';

const _canal = MethodChannel('cotidia/cronometro');

Map<String, Object> dadosNotificacao(CronometroLocal timer, String titulo, DateTime agora) {
  final segundos = segundosEstudados(timer, agora);
  return {
    'titulo': titulo,
    'rodando': timer.trechoUtc != null,
    'segundos': segundos,
    'inicioContagemMs': agora.millisecondsSinceEpoch - segundos * 1000,
  };
}

/// A notificação fica sincronizada com o timer local, sem manter timers Dart
/// em background. Android mostra o contador nativo a partir do timestamp.
class NotificacaoCronometroHost extends ConsumerStatefulWidget {
  const NotificacaoCronometroHost({super.key, required this.child});
  final Widget child;
  @override
  ConsumerState<NotificacaoCronometroHost> createState() => _NotificacaoCronometroHostState();
}

class _NotificacaoCronometroHostState extends ConsumerState<NotificacaoCronometroHost>
    with WidgetsBindingObserver {
  int geracao = 0;
  bool abrindo = false;

  @override
  void initState() {
    super.initState();
    if (!Platform.isAndroid) return;
    WidgetsBinding.instance.addObserver(this);
    _canal.setMethodCallHandler((call) async {
      if (call.method == 'notificationTapped') {
        await _verificarAbertura();
      }
    });
    ref.listenManual(cronometroProvider, (anterior, proximo) {
      if (proximo.hasValue) {
        unawaited(_sincronizar(proximo.value));
      }
    }, fireImmediately: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_verificarAbertura());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final estado = ref.read(cronometroProvider);
      if (estado.hasValue) unawaited(_sincronizar(estado.value));
      unawaited(_verificarAbertura());
    }
  }

  Future<void> _sincronizar(CronometroLocal? timer) async {
    final n = ++geracao;
    try {
      if (timer == null) {
        await _canal.invokeMethod<void>('cancel');
        return;
      }
      final item = await ref.read(bibliotecaProvider).observarItem(timer.itemId).first;
      if (!mounted || n != geracao) return;
      await _canal.invokeMethod<void>('show',
        dadosNotificacao(timer, item?.titulo ?? 'Sessão de estudo', DateTime.now()));
    } on PlatformException {
      // Negar permissão ou indisponibilidade do Android não impede o estudo.
    } on MissingPluginException {
      // Plataformas sem integração nativa continuam funcionando.
    }
  }

  Future<void> _verificarAbertura() async {
    if (!mounted || abrindo) return;
    abrindo = true;
    try {
      final abrir = await _canal.invokeMethod<bool>('consumeOpen') ?? false;
      if (!abrir || !mounted) return;
      final timer = await ref.read(cronometroRepositoryProvider).atual();
      if (!mounted || timer == null || CronometroDetalhe.aberto) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => CronometroDetalhe(token: timer.token)));
    } on PlatformException {
      // A atividade também pode ser acessada normalmente pela faixa do app.
    } on MissingPluginException {
      // Não há notificação a abrir.
    } finally {
      abrindo = false;
    }
  }

  @override
  void dispose() {
    if (Platform.isAndroid) {
      WidgetsBinding.instance.removeObserver(this);
      _canal.setMethodCallHandler(null);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

