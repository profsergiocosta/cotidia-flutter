// Mantém a API Material do SDK durante a migração para material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/database/app_database.dart';
import '../../core/ui/identidade.dart';
import '../biblioteca/regras_item.dart';
import 'producoes_repository.dart';

Future<void> _salvar(BuildContext context, Future<void> Function() acao) async {
  try {
    await acao();
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
        e is FormatException ? e.message : 'Não foi possível salvar a produção.')));
    }
  }
}

Future<void> configurarAutor(BuildContext context, WidgetRef ref) async {
  final repo = ref.read(producoesRepositoryProvider);
  DadosProducao dados;
  try {
    dados = await ref.read(dadosProducaoProvider.future);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Não foi possível carregar o nome.')));
    }
    return;
  }
  if (!context.mounted) return;
  var nome = dados.nomeAutor;
  final novo = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
    title: const Text('Meu nome como autor'), scrollable: true,
    content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('O nome fica só neste aparelho e é usado para sugerir obras do seu catálogo. Não cria conta.'),
      const SizedBox(height: 12),
      TextFormField(initialValue: nome, maxLength: 200, textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: 'Nome completo'), onChanged: (v) => nome = v),
      const Text('Para desativar sugestões, deixe o nome vazio. As produções já marcadas permanecem.'),
    ]), actions: [
      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
      FilledButton(onPressed: () => Navigator.pop(ctx, nome), child: const Text('Salvar')),
    ]));
  if (novo != null && context.mounted) {
    await _salvar(context, () => repo.definirAutor(novo));
  }
}

Future<void> _confirmarSugestoes(BuildContext context, ProducoesRepository repo, List<ItemLocal> itens, DadosProducao dados) async {
  final escolhidos = <String>{};
  final ids = await showDialog<List<String>>(context: context, builder: (ctx) =>
    StatefulBuilder(builder: (ctx, atualizar) => AlertDialog(
      title: const Text('Confirmar minhas produções'), scrollable: true,
      content: SizedBox(width: 440, child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Confira a autoria e escolha as obras que deseja adicionar. A etapa de produção ficará a definir.'),
        TextButton(onPressed: () => atualizar(() {
          if (escolhidos.length == itens.length) {
            escolhidos.clear();
          } else {
            escolhidos.addAll(itens.map((i) => i.id));
          }
        }), child: Text(escolhidos.length == itens.length ? 'Desmarcar todas' : 'Selecionar todas')),
        for (final i in itens) CheckboxListTile(contentPadding: EdgeInsets.zero,
          value: escolhidos.contains(i.id), title: Text(i.titulo),
          subtitle: Text(dados.autores(i.id).join(', ')),
          onChanged: (v) => atualizar(() {
            if (v == true) {
              escolhidos.add(i.id);
            } else {
              escolhidos.remove(i.id);
            }
          })),
      ])), actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        FilledButton(onPressed: escolhidos.isEmpty ? null : () => Navigator.pop(ctx, escolhidos.toList()),
          child: Text('Confirmar (${escolhidos.length})')),
      ])));
  if (ids != null && context.mounted) {
    await _salvar(context, () => repo.confirmar(ids));
  }
}

Future<void> editarProducao(BuildContext context, WidgetRef ref, ItemLocal item) async {
  final repo = ref.read(producoesRepositoryProvider);
  final dados = ref.read(dadosProducaoProvider).value;
  if (dados == null) return;
  final atual = dados.etapa(item);
  final escolha = await showDialog<String>(context: context, builder: (ctx) => SimpleDialog(
    title: Text(item.producao ? 'Etapa da produção' : 'Marcar como minha produção'),
    children: [
      for (final v in EtapaProducao.values) SimpleDialogOption(
        onPressed: () => Navigator.pop(ctx, v.name),
        child: ListTile(contentPadding: EdgeInsets.zero, title: Text(v.rotulo),
          trailing: item.producao && atual == v ? const Icon(Icons.check) : null)),
      if (item.producao) SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'remover'),
        child: const Text('Retirar de minhas produções')),
    ]));
  if (escolha != null && context.mounted) {
    await _salvar(context, () => repo.marcar(item.id,
      escolha == 'remover' ? null : EtapaProducao.ler(escolha)));
  }
}

class ControleProducao extends ConsumerWidget {
  const ControleProducao({super.key, required this.item});
  final ItemLocal item;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dados = ref.watch(dadosProducaoProvider).value;
    if (dados == null) return const SizedBox.shrink();
    final autores = dados.autores(item.id);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (autores.isNotEmpty) Text(autores.join(', '), style: Theme.of(context).textTheme.bodySmall),
      OutlinedButton.icon(onPressed: () => editarProducao(context,ref,item),
        icon: Icon(item.producao ? Icons.edit_note : Icons.draw_outlined),
        label: Text(item.producao ? 'Produção: ${dados.etapa(item).rotulo}' : 'Marcar como minha produção')),
    ]);
  }
}

class ProducoesScreen extends ConsumerWidget {
  const ProducoesScreen({super.key, required this.onAbrirItem, required this.onNovo});
  final ValueChanged<String> onAbrirItem;
  final VoidCallback onNovo;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ativos = ref.watch(itensProvider(false));
    final arquivados = ref.watch(itensProvider(true));
    final estado = ref.watch(dadosProducaoProvider);
    if (ativos.hasError || arquivados.hasError || estado.hasError) {
      return const Center(child: Text('Não foi possível abrir as produções.'));
    }
    if (ativos.value == null || arquivados.value == null || estado.value == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final dados = estado.value!;
    final itens = [...ativos.value!, ...arquivados.value!];
    final sugestoes = dados.sugerir(itens);
    final producoes = itens.where((i) => i.producao).toList();
    final repo = ref.watch(producoesRepositoryProvider);
    final tema = Theme.of(context);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Wrap(alignment: WrapAlignment.spaceBetween, spacing: 8, runSpacing: 4, children: [
        FilledButton.icon(onPressed: onNovo, icon: const Icon(Icons.add), label: const Text('Nova produção')),
        OutlinedButton.icon(onPressed: () => configurarAutor(context,ref),
          icon: const Icon(Icons.person_outline), label: const Text('Meu nome')),
      ]),
      const SizedBox(height: 12),
      if (dados.nomeAutor.isEmpty)
        Text('Informe seu nome para encontrar obras de sua autoria na biblioteca.', style: tema.textTheme.bodySmall)
      else Text(dados.nomeAutor, style: tema.textTheme.bodyMedium),
      if (sugestoes.isNotEmpty) Card(child: ListTile(
        leading: const Icon(Icons.person_search_outlined), title: Text('${sugestoes.length} possíveis obras suas'),
        subtitle: const Text('Revise e confirme a autoria.'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _confirmarSugestoes(context,repo,sugestoes,dados))),
      const SizedBox(height: 12),
      if (producoes.isEmpty) const EstadoVazio(icone: Icons.draw_outlined,
        titulo: 'Minhas produções', mensagem: 'Crie uma produção ou marque um item existente no seu detalhe.'),
      for (final etapa in [EtapaProducao.produzindo, EtapaProducao.planejada,
        EtapaProducao.indefinida, EtapaProducao.pausada, EtapaProducao.concluida, EtapaProducao.publicada])
        if (producoes.any((i) => dados.etapa(i) == etapa)) ...[
          Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(
            '${etapa.rotulo} · ${producoes.where((i) => dados.etapa(i) == etapa).length}',
            style: tema.textTheme.titleMedium)),
          for (final i in producoes.where((i) => dados.etapa(i) == etapa))
            Card(child: ListTile(
              leading: CapaItem(tipo: i.tipo, titulo: i.titulo, id: i.id, largura: 32),
              title: Text(i.titulo, maxLines: 3, overflow: TextOverflow.ellipsis),
              subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${TipoItem.values.byName(i.tipo).rotulo}${i.arquivado ? ' · Arquivado' : ''}'),
                if (i.total != null && i.total! > 0) ...[
                  const SizedBox(height: 6),
                  LinearProgressIndicator(value: ProgressoItem(posicao:i.posicao,total:i.total).fracao ?? 0),
                ],
              ]),
              trailing: IconButton(tooltip: 'Alterar etapa', icon: const Icon(Icons.more_vert),
                onPressed: () => editarProducao(context,ref,i)),
              onTap: () => onAbrirItem(i.id))),
        ],
    ]);
  }
}

class TempoProducaoSemanal extends ConsumerWidget {
  const TempoProducaoSemanal({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ativos = ref.watch(itensProvider(false)).value;
    final arquivados = ref.watch(itensProvider(true)).value;
    final sessoes = ref.watch(todasSessoesProvider).value;
    final hoje = ref.watch(diaAtualProvider).value ?? DateTime.now();
    if (ativos == null || arquivados == null || sessoes == null) return const SizedBox.shrink();
    final ids = [...ativos,...arquivados].where((i) => i.producao).map((i) => i.id).toSet();
    if (ids.isEmpty) return const SizedBox.shrink();
    final inicio = dataCivil(DateTime(hoje.year,hoje.month,hoje.day-hoje.weekday+1));
    final fim = dataCivil(hoje);
    final semana = sessoes.where((s) => s.data.compareTo(inicio) >= 0 && s.data.compareTo(fim) <= 0);
    final total = semana.fold<int>(0,(n,s) => n+s.minutos);
    final producao = semana.where((s) => ids.contains(s.itemId)).fold<int>(0,(n,s) => n+s.minutos);
    String tempo(int m) => '${m ~/ 60}h ${m % 60}m';
    return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Tempo desta semana', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: Text('${tempo(total-producao)}\nDemais itens')),
          Expanded(child: Text('${tempo(producao)}\nMinhas produções')),
        ]),
        const SizedBox(height: 6),
        Text('Classificação pelo item atual, não pela intenção de cada sessão.',
          style: Theme.of(context).textTheme.bodySmall),
      ])));
  }
}
