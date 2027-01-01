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
  constraints: const BoxConstraints(maxWidth: 640),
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
      child: LarguraConteudo(largura: 720,
        child: FilledButton(onPressed: onPressed, child: Text(rotulo))),
    )),
  );
}

const margemEditor = EdgeInsets.fromLTRB(20, 20, 20, 32);

/// Lista com largura medida pelas restrições reais do painel, inclusive em
/// janela dividida, teclado aberto ou em testes com superfícies menores.
class ListaEditor extends StatelessWidget {
  const ListaEditor({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LarguraConteudo(largura: 760,
    child: ListView(padding: margemEditor, children: children));
}

class LarguraConteudo extends StatelessWidget {
  const LarguraConteudo({super.key, required this.largura, required this.child});
  final double largura;
  final Widget child;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter, heightFactor: 1,
    child: ConstrainedBox(constraints: BoxConstraints(maxWidth: largura),
      child: SizedBox(width: double.infinity, child: child)),
  );
}

/// Seções em sequência no celular, lado a lado quando há espaço real.
class SecoesAdaptativas extends StatelessWidget {
  const SecoesAdaptativas({super.key, required this.primeira, required this.segunda});
  final Widget primeira, segunda;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, limites) {
    final escala = MediaQuery.textScalerOf(context).scale(14) / 14;
    if (limites.maxWidth >= 760 && escala <= 1.3) {
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: primeira), const SizedBox(width: 20), Expanded(child: segunda),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      primeira, const SizedBox(height: 20), segunda,
    ]);
  });
}

/// Mantém o conteúdo na mesma posição da árvore durante a rotação.
class NavegacaoCotidia extends StatelessWidget {
  const NavegacaoCotidia({super.key, required this.indice, required this.onSelecionar,
    required this.child, this.appBar});
  final int indice;
  final ValueChanged<int> onSelecionar;
  final Widget child;
  final PreferredSizeWidget? appBar;
  static const destinos = [
    (Icons.home_outlined, Icons.home_rounded, 'Início'),
    (Icons.local_library_outlined, Icons.local_library, 'Biblioteca'),
    (Icons.article_outlined, Icons.article, 'Caderno'),
    (Icons.insights_outlined, Icons.insights_outlined, 'Progresso'),
  ];
  @override
  Widget build(BuildContext context) {
    final tamanho = MediaQuery.sizeOf(context);
    final lateral = tamanho.width >= 600 && tamanho.height >= 480 &&
      MediaQuery.textScalerOf(context).scale(14) <= 18.2;
    return Scaffold(appBar: appBar,
      body: Row(children: [
        if (lateral) SafeArea(top: false, right: false, child: NavigationRail(
          minWidth: 88, labelType: NavigationRailLabelType.all,
          selectedIndex: indice, onDestinationSelected: onSelecionar,
          destinations: [for (final (icone, selecionado, nome) in destinos)
            NavigationRailDestination(icon: Icon(icone), selectedIcon: Icon(selecionado),
              label: Text(nome))],
        )),
        if (lateral) const VerticalDivider(width: 1),
        Expanded(key: const ValueKey('conteudo-navegacao'), child: SafeArea(
          top: false, left: false, right: lateral, bottom: lateral, child: child)),
      ]),
      bottomNavigationBar: lateral ? null : NavigationBar(
        selectedIndex: indice, onDestinationSelected: onSelecionar,
        destinations: [for (final (icone, selecionado, nome) in destinos)
          NavigationDestination(icon: Icon(icone), selectedIcon: Icon(selecionado), label: nome)],
      ),
    );
  }
}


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
