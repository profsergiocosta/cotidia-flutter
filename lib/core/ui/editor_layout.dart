// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// O useSafeArea da rota modal protege topo e laterais, mas não a base.
/// Reserve a área inferior do sistema dentro do painel, inclusive no Android
/// com navegação por três botões. O conteúdo recebe MediaQuery já ajustado.
Future<T?> mostrarPainelInferior<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => SafeArea(top: false, child: Builder(builder: builder)),
);

/// A ação principal permanece acessível sem encostar na navegação do Android.
class BarraSalvarEditor extends StatelessWidget {
  const BarraSalvarEditor({super.key, required this.rotulo, required this.onPressed});
  final String rotulo;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    child: SafeArea(top: false, child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: SizedBox(width: double.infinity,
        child: FilledButton(onPressed: onPressed, child: Text(rotulo))),
    )),
  );
}

const margemEditor = EdgeInsets.fromLTRB(20, 20, 20, 32);


/// Protege o conteúdo ainda não salvo, inclusive o texto recebido de outro app.
/// Salvar e excluir continuam usando Navigator.pop após concluir a operação.
class ProtegerRascunho extends StatefulWidget {
  const ProtegerRascunho({super.key, required this.campos,
    required this.temAlteracao, required this.child, this.ocupado = false,this.onDescartar});
  final List<Listenable> campos;
  final bool Function() temAlteracao;
  final Widget child;
  final bool ocupado;
  final Future<void> Function()? onDescartar;

  @override
  State<ProtegerRascunho> createState() => _ProtegerRascunhoState();
}

class _ProtegerRascunhoState extends State<ProtegerRascunho> {
  bool confirmando = false;

  Future<void> _voltar(bool didPop, Object? result) async {
    if (didPop) {
      if(!widget.temAlteracao()) await widget.onDescartar?.call();
      return;
    }
    if (widget.ocupado || confirmando) return;
    if (!widget.temAlteracao()) {
      Navigator.of(context).pop(result);
      return;
    }
    confirmando = true;
    try {
      final descartar = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Descartar alterações?'),
          content: const Text('O conteúdo que ainda não foi salvo será perdido.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Continuar editando')),
            TextButton(onPressed: () => Navigator.pop(ctx, true),
              child: Text('Descartar', style: TextStyle(
                color: Theme.of(ctx).colorScheme.error))),
          ],
        ),
      );
      if (descartar == true && mounted) {
        await widget.onDescartar?.call();
        if(mounted) Navigator.of(context).pop(result);
      }
    } finally {
      confirmando = false;
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge(widget.campos),
    child: widget.child,
    builder: (_, child) => PopScope<Object?>(
      canPop: !widget.ocupado && !widget.temAlteracao(),
      onPopInvokedWithResult: _voltar,
      child: child!,
    ),
  );
}
