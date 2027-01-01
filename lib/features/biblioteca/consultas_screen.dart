// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/database/app_database.dart';
import 'consultas_repository.dart';
import 'link_item.dart';
import 'regras_item.dart';

class ResumoConsultas extends ConsumerWidget {
  const ResumoConsultas({super.key, required this.itemId, required this.onAbrir});
  final String itemId;
  final ValueChanged<String> onAbrir;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consultas = ref.watch(consultasProvider).value ?? <ConsultaLocal>[];
    final feitas = consultas.where((c) => c.de == itemId).length;
    final recebidas = consultas.where((c) => c.para == itemId).length;
    return Card(child: ListTile(
      leading: const Icon(Icons.travel_explore),
      title: const Text('Consultas de estudo'),
      subtitle: Text(feitas == 0 && recebidas == 0 ? 'Registrar materiais consultados' :
        '$feitas feitas · $recebidas recebidas'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => ConsultasScreen(itemId: itemId, onAbrir: onAbrir)))));
  }
}

class ConsultasScreen extends ConsumerStatefulWidget {
  const ConsultasScreen({super.key, required this.itemId, required this.onAbrir});
  final String itemId;
  final ValueChanged<String> onAbrir;
  @override
  ConsumerState<ConsultasScreen> createState() => _ConsultasScreenState();
}

class _ConsultasScreenState extends ConsumerState<ConsultasScreen> {
  bool ocupado = false;

  Future<void> executar(Future<void> Function() acao) async {
    if (ocupado) return;
    setState(() => ocupado = true);
    try {
      await acao();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e is FormatException ? e.message : 'Não foi possível salvar a consulta.')));
      }
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  Future<void> ligar(List<ItemLocal> itens, List<ConsultaLocal> feitas) async {
    final repo = ref.read(consultasRepositoryProvider);
    final ligados = feitas.map((c) => c.para).toSet();
    final candidatos = itens.where((i) => i.id != widget.itemId && !ligados.contains(i.id))
      .toList()..sort((a,b) => a.titulo.compareTo(b.titulo));
    String busca = '';
    final id = await showDialog<String>(context: context, builder: (ctx) =>
      StatefulBuilder(builder: (_, atualizar) {
        final encontrados = candidatos.where((i) =>
          ('${i.titulo} ${i.doi ?? ''} ${i.isbn ?? ''}').toLowerCase().contains(busca)).take(100).toList();
        return AlertDialog(title: const Text('Ligar item da biblioteca'),
          content: SizedBox(width: 420, height: 340, child: Column(children: [
            TextField(onChanged: (v) => atualizar(() => busca = v.trim().toLowerCase()),
              decoration: const InputDecoration(labelText: 'Buscar título, ISBN ou DOI',
                prefixIcon: Icon(Icons.search))),
            Expanded(child: encontrados.isEmpty ? const Center(child: Text('Nenhum item encontrado.')) :
              ListView.builder(itemCount: encontrados.length, itemBuilder: (_, n) {
                final i = encontrados[n];
                return ListTile(title: Text(i.titulo), subtitle: i.arquivado ? const Text('Arquivado') : null,
                  onTap: () => Navigator.pop(ctx, i.id));
              })),
          ])),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar'))]);
      }));
    if (id != null && mounted) await executar(() => repo.adicionar(de: widget.itemId, para: id));
  }

  Future<void> link() async {
    final repo = ref.read(consultasRepositoryProvider);
    final form = GlobalKey<FormState>();
    String url = '', titulo = '', nota = '';
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Registrar link consultado'),
      content: SingleChildScrollView(child: Form(key: form, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(autofocus: true, keyboardType: TextInputType.url, maxLength: 1000,
          decoration: const InputDecoration(labelText: 'Endereço HTTP ou HTTPS'),
          onChanged: (v) => url = v, validator: (v) => urlDeEstudo(v) == null ? 'Endereço inválido' : null),
        TextFormField(maxLength: 300, decoration: const InputDecoration(labelText: 'Título (opcional)'),
          onChanged: (v) => titulo = v),
        TextFormField(maxLength: 300, maxLines: 3,
          decoration: const InputDecoration(labelText: 'Nota (opcional)'), onChanged: (v) => nota = v),
      ]))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        FilledButton(onPressed: () {if (form.currentState!.validate()) Navigator.pop(ctx,true);},
          child: const Text('Salvar')),
      ]));
    if (ok == true && mounted) {
      await executar(() => repo.adicionar(de: widget.itemId, url: url, titulo: titulo, nota: nota));
    }
  }

  Future<void> editar(ConsultaLocal c) async {
    final repo = ref.read(consultasRepositoryProvider);
    String nota = c.nota;
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Nota da consulta'),
      content: TextFormField(initialValue: nota, maxLength: 300, maxLines: 4, onChanged: (v) => nota = v),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('Salvar'))]));
    if (ok == true && mounted) await executar(() => repo.editarNota(c, nota));
  }

  Future<void> remover(ConsultaLocal c) async {
    final repo = ref.read(consultasRepositoryProvider);
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Retirar consulta?'),
      content: const Text('O item da biblioteca não será excluído.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('Retirar'))]));
    if (ok == true && mounted) await executar(() => repo.remover(c));
  }

  Future<void> converter(ConsultaLocal c) async {
    final repo = ref.read(consultasRepositoryProvider);
    String titulo = c.rotulo.length > 500 ? c.rotulo.substring(0,500) : c.rotulo;
    TipoItem tipo = TipoItem.outro;
    final form = GlobalKey<FormState>();
    final ok = await showDialog<bool>(context: context, builder: (ctx) =>
      StatefulBuilder(builder: (_, atualizar) => AlertDialog(
        title: const Text('Adicionar à biblioteca'),
        content: SingleChildScrollView(child: Form(key: form, child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Se já houver um único item com este endereço, ele será ligado em vez de criar uma cópia.'),
          TextFormField(initialValue: titulo, maxLength: 500, decoration: const InputDecoration(labelText: 'Título'),
            onChanged: (v) => titulo = v, validator: (v) => v == null || v.trim().isEmpty ? 'Informe o título' : null),
          DropdownButtonFormField<TipoItem>(initialValue: tipo, isExpanded: true,
            decoration: const InputDecoration(labelText: 'Tipo'),
            items: TipoItem.values.map((t) => DropdownMenuItem(value: t, child: Text(t.rotulo))).toList(),
            onChanged: (v) {if (v != null) atualizar(() => tipo = v);}),
        ]))),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(onPressed: () {if (form.currentState!.validate()) Navigator.pop(ctx,true);},
            child: const Text('Adicionar'))])));
    if (ok == true && mounted) await executar(() async {await repo.converter(c, tipo, titulo);});
  }

  Widget linha(ConsultaLocal c, Map<String, ItemLocal> itens, {bool recebida = false}) {
    final alvo = itens[recebida ? c.de : c.para];
    final uri = urlDeEstudo(c.url);
    return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(alvo?.titulo ?? c.rotulo, style: Theme.of(context).textTheme.titleMedium),
        if (!recebida) Text(c.para == null ? 'Link avulso' : 'Item da biblioteca'),
        if (c.nota.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(c.nota)),
        Wrap(children: [
          if (alvo != null) TextButton.icon(onPressed: () => widget.onAbrir(alvo.id),
            icon: const Icon(Icons.chevron_right), label: const Text('Abrir item')),
          if (!recebida && uri != null) TextButton.icon(onPressed: () => abrirLinkItem(context,uri),
            icon: const Icon(Icons.open_in_new), label: const Text('Abrir link')),
          if (!recebida && c.para == null) TextButton(onPressed: ocupado ? null : () => converter(c),
            child: const Text('Adicionar à biblioteca')),
          TextButton(onPressed: ocupado ? null : () => editar(c), child: const Text('Editar nota')),
          TextButton(onPressed: ocupado ? null : () => remover(c), child: const Text('Retirar')),
        ])
      ])));
  }

  @override
  Widget build(BuildContext context) {
    final ativos = ref.watch(itensProvider(false));
    final arquivados = ref.watch(itensProvider(true));
    final itens = [...?ativos.value, ...?arquivados.value];
    final porId = {for (final i in itens) i.id:i};
    return Scaffold(appBar: AppBar(title: const Text('Consultas de estudo')),
      body: SafeArea(top: false, child: ref.watch(consultasProvider).when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text('Não foi possível carregar as consultas.')),
        data: (consultas) {
          final feitas = consultas.where((c) => c.de == widget.itemId).toList().reversed.toList();
          final recebidas = consultas.where((c) => c.para == widget.itemId).toList().reversed.toList();
          return ListView(padding: const EdgeInsets.all(16), children: [
            const Text('Registre o que consultou durante o estudo. Links avulsos não ocupam espaço na biblioteca.'),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton.icon(onPressed: ocupado || ativos.isLoading || arquivados.isLoading ? null : () => ligar(itens,feitas),
                icon: const Icon(Icons.link), label: const Text('Ligar item')),
              FilledButton.icon(onPressed: ocupado ? null : link,
                icon: const Icon(Icons.add), label: const Text('Novo link')),
            ]),
            if (ocupado) const LinearProgressIndicator(),
            const SizedBox(height: 20),
            Text('Consultas feitas', style: Theme.of(context).textTheme.titleLarge),
            if (feitas.isEmpty) const Text('Nenhuma consulta registrada.'),
            ...feitas.map((c) => linha(c,porId)),
            const SizedBox(height: 20),
            Text('Consultado ao estudar', style: Theme.of(context).textTheme.titleLarge),
            if (recebidas.isEmpty) const Text('Nenhum outro item ligado.'),
            ...recebidas.map((c) => linha(c,porId,recebida:true)),
          ]);
        })));
  }
}
