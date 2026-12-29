// ignore: deprecated_member_use
import 'package:flutter/material.dart';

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
