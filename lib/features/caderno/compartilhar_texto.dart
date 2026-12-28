import 'dart:async';
import 'dart:io';
// Mantém a API Material do SDK durante a migração para material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'caderno_screen.dart';
import 'anotacoes_screen.dart';

const _canal = MethodChannel('cotidia/compartilhar');

({String frente, String verso}) rascunhoCompartilhado(String texto) {
  final t = texto.trim();
  if (t.isEmpty || t.length > 5000) {
    throw const FormatException('Selecione um trecho de até 5.000 caracteres.');
  }
  return t.length <= 500 ? (frente: t, verso: '') : (frente: '', verso: t);
}

const limiteTextoCompartilhado = 50000;

({String titulo, String texto}) rascunhoAnotacaoCompartilhada(String texto) {
  if (texto.trim().isEmpty || texto.length > limiteTextoCompartilhado) {
    throw const FormatException('Selecione um texto de até 50.000 caracteres.');
  }
  final linha = texto.trimLeft().split(RegExp(r'\r?\n')).first.trim()
      .replaceFirst(RegExp(r'^#{1,6}\s+'), '');
  final titulo = String.fromCharCodes(linha.runes.take(80)).trim();
  return (titulo: titulo.isEmpty ? 'Anotação compartilhada' : titulo, texto: texto);
}

enum _DestinoTexto { cartao, anotacao }

/// A escolha precede a edição; o usuário pode cancelar sem criar registros.
Future<void> abrirTextoCompartilhado(BuildContext context, String texto, {String? destinoPreferido}) async {
  final nota = rascunhoAnotacaoCompartilhada(texto);
  final trechos = texto.trim().runes.take(241).toList();
  final previa = String.fromCharCodes(trechos.take(240)) + (trechos.length > 240 ? '…' : '');
  final cabeCartao = texto.trim().length <= 5000;
  final destino = destinoPreferido == 'anotacao' ? _DestinoTexto.anotacao :
      destinoPreferido == 'cartao' && cabeCartao ? _DestinoTexto.cartao :
      await showModalBottomSheet<_DestinoTexto>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('Salvar no Cotidia', style: Theme.of(ctx).textTheme.titleLarge)),
          const SizedBox(height: 8),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(previa, maxLines: 3, overflow: TextOverflow.ellipsis,
              style: Theme.of(ctx).textTheme.bodyMedium)),
          const SizedBox(height: 12),
          ListTile(leading: const Icon(Icons.add_card),
            title: const Text('Novo cartão'),
            enabled: cabeCartao,
            subtitle: Text(cabeCartao ? 'Para memorizar e revisar' : 'Limite de 5.000 caracteres'),
            onTap: cabeCartao ? () => Navigator.pop(ctx, _DestinoTexto.cartao) : null),
          ListTile(leading: const Icon(Icons.note_alt_outlined),
            title: const Text('Nova anotação'),
            subtitle: const Text('Para guardar ideias, textos e referências'),
            onTap: () => Navigator.pop(ctx, _DestinoTexto.anotacao)),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        ]),
    )),
  );
  if (!context.mounted || destino == null) return;
  if (destino == _DestinoTexto.cartao) {
    final r = rascunhoCompartilhado(texto);
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) =>
      EditorCartao(frente: r.frente, verso: r.verso)));
  } else {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) =>
      EditorAnotacao(tituloInicial: nota.titulo, textoInicial: nota.texto)));
  }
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
        final recebido = await _canal.invokeMapMethod<String, String>('consumeText');
        final texto = recebido?['texto'];
        if (texto == null || !mounted) break;
        try {
          await abrirTextoCompartilhado(context, texto, destinoPreferido: recebido?['destino']);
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
