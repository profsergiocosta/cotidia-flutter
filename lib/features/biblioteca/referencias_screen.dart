// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/database/app_database.dart';
import 'consulta_bibliografica.dart';
import 'link_item.dart';
import 'referencias_repository.dart';

List<ItemLocal> _itens(WidgetRef ref) => [
  ...(ref.watch(itensProvider(false)).value ?? <ItemLocal>[]),
  ...(ref.watch(itensProvider(true)).value ?? <ItemLocal>[]),
];

List<ItemLocal> _citantes(ItemLocal item, List<ReferenciaLocal> refs, List<ItemLocal> itens) {
  final ids = refs.where((r) => r.item != item.id &&
    (r.alvo == item.id || (item.doi != null && r.doi == item.doi))).map((r) => r.item).toSet();
  return itens.where((i) => ids.contains(i.id)).toList()..sort((a,b) => a.titulo.compareTo(b.titulo));
}

class ResumoReferencias extends ConsumerWidget {
  const ResumoReferencias({super.key, required this.item, required this.onAbrir, required this.onAdicionar});
  final ItemLocal item;
  final ValueChanged<String> onAbrir;
  final ValueChanged<ReferenciaLocal> onAdicionar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final refs = ref.watch(referenciasProvider).value ?? [];
    final minhas = refs.where((r) => r.item == item.id).toList();
    final itens = _itens(ref);
    final citantes = _citantes(item, refs, itens);
    if (item.doi == null && minhas.isEmpty && citantes.isEmpty &&
      !['artigo','livro','capitulo','tese','documentacao','repositorio','outro'].contains(item.tipo)) {
      return const SizedBox.shrink();
    }
    final ligados = minhas.where((r) => r.vinculado(itens) != null).length;
    return Card(child: ListTile(leading: const Icon(Icons.link),
      title: const Text('Referências'),
      subtitle: Text(minhas.isEmpty && citantes.isEmpty ? 'Consultar ou ligar uma obra' :
        '${minhas.length} referências · $ligados na biblioteca'
        '${citantes.isEmpty ? '' : ' · Citado por ${citantes.length}'}'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => ReferenciasScreen(itemId: item.id, onAbrir: onAbrir, onAdicionar: onAdicionar)))));
  }
}

class ReferenciasScreen extends ConsumerStatefulWidget {
  const ReferenciasScreen({super.key, required this.itemId, required this.onAbrir, required this.onAdicionar});
  final String itemId;
  final ValueChanged<String> onAbrir;
  final ValueChanged<ReferenciaLocal> onAdicionar;
  @override
  ConsumerState<ReferenciasScreen> createState() => _ReferenciasScreenState();
}

class _ReferenciasScreenState extends ConsumerState<ReferenciasScreen> {
  bool ocupado = false;
  String busca = '';

  void _mensagem(String msg) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> buscar(ItemLocal item) async {
    if (ocupado || item.doi == null) return;
    final repo = ref.read(referenciasRepositoryProvider);
    setState(() => ocupado = true);
    try {
      final dados = await ConsultaBibliografica().doi(item.doi!);
      if (dados == null || dados.referencias == null) {
        _mensagem('Não foi possível encontrar referências para este DOI.');
        return;
      }
      await repo.atualizar(item.id, item.doi!, dados.referencias!);
      _mensagem(dados.referencias!.isEmpty ? 'O Crossref não disponibilizou referências.' :
        'Referências atualizadas. Nenhum item foi criado.');
    } catch (e) {
      _mensagem(e is FormatException ? e.message : 'Não foi possível consultar o Crossref. A lista local foi preservada.');
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  Future<void> ligar(List<ItemLocal> itens, List<ReferenciaLocal> minhas) async {
    final repo = ref.read(referenciasRepositoryProvider);
    final existentes = minhas.map((r) => r.vinculado(itens)?.id).toSet();
    final candidatos = itens.where((i) => i.id != widget.itemId && !existentes.contains(i.id))
      .toList()..sort((a,b) => a.titulo.compareTo(b.titulo));
    String filtro = '';
    final escolhido = await showDialog<String>(context: context, builder: (ctx) =>
      StatefulBuilder(builder: (context, atualizar) {
        final achados = candidatos.where((i) =>
          ('${i.titulo} ${i.doi ?? ''}').toLowerCase().contains(filtro)).take(40).toList();
        return AlertDialog(title: const Text('Ligar uma obra da biblioteca'),
          content: SizedBox(width: 420, height: 360, child: Column(children: [
            TextField(onChanged: (s) => atualizar(() => filtro = s.trim().toLowerCase()),
              decoration: const InputDecoration(labelText: 'Título ou DOI', prefixIcon: Icon(Icons.search))),
            const SizedBox(height: 8),
            Expanded(child: achados.isEmpty ? const Center(child: Text('Nenhuma obra encontrada.')) :
              ListView.builder(itemCount: achados.length, itemBuilder: (_, n) => ListTile(
                title: Text(achados[n].titulo, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: achados[n].doi == null ? null : Text(achados[n].doi!),
                onTap: () => Navigator.pop(ctx, achados[n].id)))),
          ])),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar'))]);
      }));
    if (escolhido == null || !mounted) return;
    try { await repo.ligar(widget.itemId, escolhido); }
    catch (e) { _mensagem(e is FormatException ? e.message : 'Não foi possível ligar a obra.'); }
  }

  Future<void> desligar(ReferenciaLocal r) async {
    final repo = ref.read(referenciasRepositoryProvider);
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Retirar esta referência?'),
      content: const Text('O item da biblioteca não será excluído.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Retirar')),
      ]));
    if (ok != true || !mounted) return;
    try { await repo.desligar(r); }
    catch (_) { _mensagem('Não foi possível retirar a referência.'); }
  }

  Widget _linha(ReferenciaLocal r, List<ItemLocal> itens) {
    final ligado = r.vinculado(itens);
    final uri = r.doi == null ? null : Uri(scheme: 'https', host: 'doi.org', path: '/${r.doi}');
    return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(ligado?.titulo ?? (r.texto.isNotEmpty ? r.texto : r.doi ?? r.titulo)),
        if (ligado != null) Text(ligado.arquivado ? 'Na biblioteca · arquivado' : 'Na biblioteca',
          style: TextStyle(color: Theme.of(context).colorScheme.primary)),
        if (r.doi != null) Text(r.doi!, style: Theme.of(context).textTheme.bodySmall),
        Wrap(spacing: 4, children: [
          if (ligado != null) TextButton.icon(onPressed: () => widget.onAbrir(ligado.id),
            icon: const Icon(Icons.chevron_right), label: const Text('Abrir item')),
          if (ligado == null && r.doi != null) TextButton.icon(onPressed: () => widget.onAdicionar(r),
            icon: const Icon(Icons.add), label: const Text('Adicionar')),
          if (uri != null) TextButton.icon(onPressed: () => abrirLinkItem(context, uri),
            icon: const Icon(Icons.open_in_new), label: const Text('DOI')),
          if (r.manual) TextButton(onPressed: () => desligar(r), child: const Text('Retirar vínculo')),
        ]),
      ])));
  }

  @override
  Widget build(BuildContext context) {
    final item = ref.watch(itemProvider(widget.itemId));
    final refs = ref.watch(referenciasProvider);
    final itens = _itens(ref);
    return Scaffold(appBar: AppBar(title: const Text('Referências')),
      body: SafeArea(top: false, child: item.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text('Não foi possível abrir o item.')),
        data: (i) {
          if (i == null) return const Center(child: Text('Item não encontrado.'));
          return refs.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => const Center(child: Text('Não foi possível carregar as referências.')),
            data: (todas) {
              final originais = todas.where((r) => r.item == i.id).toList();
              final minhas = [
                ...originais.where((r) => r.vinculado(itens) != null),
                ...originais.where((r) => r.vinculado(itens) == null),
              ];
              final ligados = minhas.where((r) => r.vinculado(itens) != null).length;
              final filtradas = minhas.where((r) => '${r.texto} ${r.titulo} ${r.doi ?? ''} ${r.vinculado(itens)?.titulo ?? ''}'
                .toLowerCase().contains(busca)).toList();
              final citantes = _citantes(i, todas, itens);
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(i.titulo, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium),
                    Text('${minhas.length} referências · $ligados na biblioteca'),
                    Wrap(spacing: 8, runSpacing: 4, children: [
                      if (i.doi != null) OutlinedButton.icon(onPressed: ocupado ? null : () => buscar(i),
                        icon: const Icon(Icons.cloud_download_outlined),
                        label: Text(ocupado ? 'Consultando…' : 'Buscar referências')),
                      OutlinedButton.icon(onPressed: ocupado ? null : () => ligar(itens, minhas),
                        icon: const Icon(Icons.link), label: const Text('Ligar obra')),
                    ]),
                    if (ocupado) const LinearProgressIndicator(),
                    if (minhas.isNotEmpty) TextField(onChanged: (s) => setState(() => busca = s.trim().toLowerCase()),
                      decoration: const InputDecoration(labelText: 'Filtrar referências', prefixIcon: Icon(Icons.search))),
                  ])),
                Expanded(child: ListView.builder(padding: const EdgeInsets.fromLTRB(16,0,16,20),
                  itemCount: (filtradas.isEmpty ? 1 : filtradas.length) + (citantes.isEmpty ? 0 : citantes.length + 1),
                  itemBuilder: (_, n) {
                    final tamanho = filtradas.isEmpty ? 1 : filtradas.length;
                    if (n < tamanho) {
                      if (filtradas.isEmpty) {
                        return Padding(padding: const EdgeInsets.all(12),
                          child: Text(minhas.isEmpty ? 'Nenhuma referência. Consulte o Crossref quando houver DOI ou ligue uma obra da biblioteca.' : 'Nenhuma referência corresponde à busca.'));
                      }
                      return _linha(filtradas[n], itens);
                    }
                    if (n == tamanho) {
                      return Padding(padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text('Citado por (${citantes.length})', style: Theme.of(context).textTheme.titleLarge));
                    }
                    final c = citantes[n-tamanho-1];
                    return Card(child: ListTile(title: Text(c.titulo), trailing: const Icon(Icons.chevron_right),
                      onTap: () => widget.onAbrir(c.id)));
                  })),
              ]);
            });
        },
      )));
  }
}
