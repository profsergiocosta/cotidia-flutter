import 'dart:async';
import 'dart:io';
// Mantém a API Material do SDK durante a migração para material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'caderno_screen.dart';

const _canal = MethodChannel('cotidia/compartilhar');

({String frente, String verso}) rascunhoCompartilhado(String texto) {
  final t = texto.trim();
  if (t.isEmpty || t.length > 5000) {
    throw const FormatException('Selecione um trecho de até 5.000 caracteres.');
  }
  return t.length <= 500 ? (frente: t, verso: '') : (frente: '', verso: t);
}

/// Abre um rascunho editável. Nenhum texto externo é salvo automaticamente.
class CompartilharTextoHost extends StatefulWidget {
  const CompartilharTextoHost({super.key, required this.child});
  final Widget child;
  @override
  State<CompartilharTextoHost> createState() => _CompartilharTextoHostState();
}

class _CompartilharTextoHostState extends State<CompartilharTextoHost> with WidgetsBindingObserver {
  bool ocupado = false;
  @override
  void initState() {
    super.initState();
    if (!Platform.isAndroid) return;
    WidgetsBinding.instance.addObserver(this);
    _canal.setMethodCallHandler((call) async {
      if(call.method == 'sharedText') unawaited(_receber());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_receber()));
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if(state == AppLifecycleState.resumed) unawaited(_receber());
  }

  Future<void> _receber() async {
    if (!mounted || ocupado) return;
    ocupado = true;
    try {
      while (mounted) {
        final texto = await _canal.invokeMethod<String>('consumeText');
        if (texto == null || !mounted) break;
        try {
          final r = rascunhoCompartilhado(texto);
          await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) =>
            EditorCartao(frente: r.frente, verso: r.verso)));
        } on FormatException catch (e) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
        }
      }
    } on PlatformException {
      // Integração opcional: o caderno continua acessível pelo app.
    } on MissingPluginException {
      // Sem integração nativa nesta plataforma.
    } finally { ocupado = false; }
  }
  @override
  void dispose() {
    if(Platform.isAndroid) {
      WidgetsBinding.instance.removeObserver(this);
      _canal.setMethodCallHandler(null);
    }
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => widget.child;
}
