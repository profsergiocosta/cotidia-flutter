// ignore: deprecated_member_use
import 'package:flutter/material.dart';

enum ModoCaderno { topico, fonte, lista }

/// Um registro sem chaves fica no grupo nulo; múltiplas chaves não
/// multiplicam o registro dentro de um mesmo grupo.
class GrupoCaderno<T> {
  const GrupoCaderno(this.chave, this.titulo, this.registros);
  final String? chave;
  final String titulo;
  final List<T> registros;
}

List<GrupoCaderno<T>> agruparCaderno<T>(Iterable<T> registros,
    Iterable<String> Function(T) chaves, String Function(String?) rotulo) {
  final grupos = <String?, List<T>>{};
  for (final registro in registros) {
    final unicas = chaves(registro).where((c) => c.isNotEmpty).toSet();
    if (unicas.isEmpty) {
      (grupos[null] ??= []).add(registro);
    } else {
      for (final chave in unicas) {
        (grupos[chave] ??= []).add(registro);
      }
    }
  }
  final resultado = [
    for (final e in grupos.entries) GrupoCaderno<T>(e.key, rotulo(e.key), e.value),
  ]..sort((a, b) {
    if (a.chave == null) return b.chave == null ? 0 : 1;
    if (b.chave == null) return -1;
    return a.titulo.toLowerCase().compareTo(b.titulo.toLowerCase());
  });
  return resultado;
}

bool pertenceAoGrupo(Iterable<String> chaves, String? grupo) =>
    grupo == null ? !chaves.any((c) => c.isNotEmpty) : chaves.contains(grupo);

class SeletorModoCaderno extends StatelessWidget {
  const SeletorModoCaderno({super.key, required this.modo, required this.onChanged,
    this.comFonte = false});
  final ModoCaderno modo;
  final ValueChanged<ModoCaderno> onChanged;
  final bool comFonte;
  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 4, children: [
    for (final (valor, texto, icone) in [
      (ModoCaderno.topico, 'Tópicos', Icons.label_outline),
      if (comFonte) (ModoCaderno.fonte, 'Fontes', Icons.book_outlined),
      (ModoCaderno.lista, 'Lista', Icons.view_list_outlined),
    ])
      ChoiceChip(label: Text(texto), avatar: Icon(icone, size: 18),
        selected: modo == valor, onSelected: (_) => onChanged(valor)),
  ]);
}

class GrupoCadernoLinha extends StatelessWidget {
  const GrupoCadernoLinha({super.key, required this.titulo, required this.contagem,
    required this.onTap, this.acao, this.icone = Icons.label_outline});
  final String titulo, contagem;
  final VoidCallback onTap;
  final Widget? acao;
  final IconData icone;
  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icone, color: Theme.of(context).colorScheme.primary),
    title: Text(titulo, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
    subtitle: Text(contagem),
    onTap: onTap,
    trailing: acao ?? const Icon(Icons.chevron_right),
  );
}
