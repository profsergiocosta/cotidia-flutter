// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../core/database/app_database.dart';
import '../colecoes/colecoes_repository.dart';

class PrazoLocal {
  const PrazoLocal(this.titulo, this.data, {this.itemId, this.colecaoId});
  final String titulo;
  final DateTime data;
  final String? itemId, colecaoId;
  int dias(DateTime hoje) => DateTime.utc(data.year, data.month, data.day)
    .difference(DateTime.utc(hoje.year, hoje.month, hoje.day)).inDays;
}

List<PrazoLocal> listarPrazos(List<ItemLocal> itens, List<ColecaoLocal> colecoes) {
  final ativos = {for (final i in itens) if (!i.arquivado) i.id: i};
  final resultado = <PrazoLocal>[];
  for (final i in ativos.values) {
    final data = DateTime.tryParse(i.terminarAte ?? '');
    if (data != null && i.status != 'concluido') resultado.add(PrazoLocal(i.titulo, data, itemId: i.id));
  }
  for (final c in colecoes) {
    for (final s in c.secoes) {
      final data = DateTime.tryParse(s.ate ?? '');
      if (data == null) continue;
      final materiais = c.entradas.where((e) => e.secao == s.nome)
        .map((e) => ativos[e.itemId]).whereType<ItemLocal>().where((i) => i.tipo != 'pratica').toList();
      if (materiais.isNotEmpty && materiais.every((i) => i.status == 'concluido')) continue;
      resultado.add(PrazoLocal('${c.nome} · ${s.nome}', data, colecaoId: c.id));
    }
  }
  resultado.sort((a, b) {
    final ordem = a.data.compareTo(b.data);
    return ordem == 0 ? a.titulo.compareTo(b.titulo) : ordem;
  });
  return resultado;
}

class ProximosPrazos extends StatelessWidget {
  const ProximosPrazos({super.key, required this.prazos, required this.hoje,
    required this.onItem, required this.onColecao});
  final List<PrazoLocal> prazos;
  final DateTime hoje;
  final ValueChanged<String> onItem, onColecao;
  Widget _linha(BuildContext context, PrazoLocal p, {bool fechar = false}) {
    final dias = p.dias(hoje);
    final tema = Theme.of(context);
    final rotulo = dias < 0 ? 'Vencido há ${-dias} d' : dias == 0 ? 'Hoje' : 'Faltam $dias d';
    final data = '${p.data.day.toString().padLeft(2, '0')}/${p.data.month.toString().padLeft(2, '0')}/${p.data.year}';
    return ListTile(
      leading: Icon(p.itemId != null ? Icons.event_outlined : Icons.folder_outlined,
        color: dias < 0 ? tema.colorScheme.error : tema.colorScheme.primary),
      title: Text(p.titulo, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text('$data · $rotulo', style: TextStyle(color: dias < 0 ? tema.colorScheme.error : null)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        if (fechar) Navigator.pop(context);
        if (p.itemId != null) { onItem(p.itemId!); } else { onColecao(p.colecaoId!); }
      });
  }
  @override
  Widget build(BuildContext context) {
    if (prazos.isEmpty) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.only(top: 20), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Próximos prazos', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Card(child: Column(children: [
          for (final p in prazos.take(5)) _linha(context, p),
          if (prazos.length > 5) TextButton(onPressed: () => showDialog<void>(
            context: context, builder: (ctx) => AlertDialog(
              title: const Text('Todos os prazos'),
              content: SizedBox(width: 420, child: ListView(shrinkWrap: true,
                children: [for (final p in prazos) _linha(ctx, p, fechar: true)])),
              actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar'))])),
            child: Text('Ver todos (${prazos.length})')),
        ])),
      ]));
  }
}
