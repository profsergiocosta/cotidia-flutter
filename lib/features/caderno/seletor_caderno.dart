// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../biblioteca/visualizacoes.dart';

class OpcaoCaderno {
  const OpcaoCaderno(this.valor, this.rotulo, {this.termos = ''});
  final String valor, rotulo, termos;
}

/// Mantém os vínculos opcionais editáveis mesmo em bibliotecas extensas.
/// Cancelar não muda a seleção; o valor vazio é uma escolha explícita.
class SeletorCaderno extends StatelessWidget {
  const SeletorCaderno({super.key, required this.rotulo, required this.valor,
    required this.opcoes, required this.onChanged});
  final String rotulo, valor;
  final List<OpcaoCaderno> opcoes;
  final ValueChanged<String>? onChanged;

  String get nomeAtual {
    for (final o in opcoes) {
      if (o.valor == valor) return o.rotulo;
    }
    return 'Seleção indisponível';
  }

  Future<void> _abrir(BuildContext context) async {
    String busca = '';
    final resultado = await showDialog<String>(context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, alterar) {
        final visiveis = opcoes.where((o) => o.valor.isEmpty ||
          normalizarBuscaBiblioteca('${o.rotulo} ${o.termos}').contains(busca)).toList();
        final semResultado = busca.isNotEmpty && visiveis.every((o) => o.valor.isEmpty);
        return AlertDialog(
          title: Text(rotulo),
          content: SizedBox(width: double.maxFinite, height: 320, child: Column(children: [
            TextField(decoration: const InputDecoration(hintText: 'Buscar', prefixIcon: Icon(Icons.search)),
              onChanged: (v) => alterar(() => busca = normalizarBuscaBiblioteca(v))),
            const SizedBox(height: 8),
            Expanded(child: ListView.builder(itemCount: visiveis.length + (semResultado ? 1 : 0), itemBuilder: (_, n) {
              if (n == visiveis.length) return const ListTile(title: Text('Nenhuma opção encontrada.'));
              final o = visiveis[n];
              return ListTile(
                title: Text(o.rotulo),
                selected: o.valor == valor,
                trailing: o.valor == valor ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(ctx, o.valor),
              );
            })),
          ])),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar'))],
        );
      }));
    if (resultado != null && context.mounted) {
      onChanged?.call(resultado);
    }
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onChanged != null,
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onChanged == null ? null : () => _abrir(context),
      child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 48), child: InputDecorator(
        decoration: InputDecoration(labelText: rotulo, enabled: onChanged != null,
          suffixIcon: const Icon(Icons.arrow_drop_down)),
        child: Text(nomeAtual, maxLines: 2, overflow: TextOverflow.ellipsis),
      )),
    ),
  );
}
