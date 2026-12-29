import 'dart:async';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/database/app_database.dart';
import '../../core/ui/mensagem_cotidia.dart';
import '../biblioteca/biblioteca_screen.dart';
import '../caderno/anotacoes_screen.dart';
import '../caderno/caderno_screen.dart';
import '../cartoes/cartoes_repository.dart';
import '../habitos/habitos_widget.dart';
import 'preferencia_guia.dart';

class GuiaPrimeirosPassos extends ConsumerStatefulWidget {
  const GuiaPrimeirosPassos({super.key, this.modoAjuda = false});
  final bool modoAjuda;

  @override
  ConsumerState<GuiaPrimeirosPassos> createState() => _GuiaPrimeirosPassosState();
}

class _GuiaPrimeirosPassosState extends ConsumerState<GuiaPrimeirosPassos> {
  void _definirDepois(bool mostrar, bool? anterior) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final atual = ref.read(guiaProvider);
      if (!atual.isLoading && atual.hasValue && atual.value == anterior) {
        unawaited(ref.read(guiaProvider.notifier).definir(mostrar));
      }
    });
  }

  Future<ItemLocal?> _escolherItem(List<ItemLocal> itens) async {
    if (itens.isEmpty) {
      abrirEditor(context);
      return null;
    }
    if (itens.length == 1) return itens.single;
    return showDialog<ItemLocal>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Escolha um item'),
      content: SizedBox(width: double.maxFinite, height: 300,
        child: ListView.builder(itemCount: itens.length, itemBuilder: (_, n) {
          final i = itens[n];
          return ListTile(title: Text(i.titulo, maxLines: 2, overflow: TextOverflow.ellipsis),
            onTap: () => Navigator.pop(ctx, i));
        })),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar'))],
    ));
  }

  Future<void> _registrar(List<ItemLocal> itens) async {
    final i = await _escolherItem(itens);
    if (!mounted || i == null) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => RegistrarSessao(itemId: i.id)));
  }

  Future<void> _habito(List<ItemLocal> itens) async {
    final i = await _escolherItem(itens);
    if (!mounted || i == null) return;
    await definirMetaHabito(context, i);
  }

  Future<void> _caderno() async {
    final destino = await showDialog<int>(context: context, builder: (ctx) => SimpleDialog(
      title: const Text('O que deseja criar?'),
      children: [
        SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 1), child: const Text('Nova anotação')),
        SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 2), child: const Text('Novo cartão')),
      ],
    ));
    if (!mounted) return;
    if (destino == 1) abrirAnotacao(context);
    if (destino == 2) abrirCartao(context);
  }

  @override
  Widget build(BuildContext context) {
    final preferencia = ref.watch(guiaProvider);
    if (!widget.modoAjuda && preferencia.value == false) return const SizedBox.shrink();
    final ativos = ref.watch(itensProvider(false));
    final arquivados = ref.watch(itensProvider(true));
    final sessoes = ref.watch(todasSessoesProvider);
    final notas = ref.watch(anotacoesProvider);
    final cartoes = ref.watch(cartoesProvider);
    final colecoes = ref.watch(colecoesProvider);
    final fontes = [ativos, arquivados, sessoes, notas, cartoes, colecoes];
    if (fontes.any((f) => !f.hasValue) || (!widget.modoAjuda && !preferencia.hasValue)) {
      if (!widget.modoAjuda) return const SizedBox.shrink();
      return fontes.any((f) => f.hasError)
        ? const Text('Não foi possível carregar seus primeiros passos.')
        : const LinearProgressIndicator();
    }
    final itens = [...ativos.value!, ...arquivados.value!]
      .where((i) => i.id != idPraticaRevisao).toList();
    final disponiveis = ativos.value!.where((i) => i.id != idPraticaRevisao).toList();
    final fez = [
      itens.isNotEmpty,
      sessoes.value!.isNotEmpty,
      itens.any((i) => i.metaSemanal != null),
      notas.value!.isNotEmpty || cartoes.value!.isNotEmpty,
    ];
    final total = fez.where((ok) => ok).length;
    if (!widget.modoAjuda) {
      // Quem já usa o Cotidia não recebe um tutorial de instalação nova.
      if (preferencia.value == null) {
        final existente = total > 0 || colecoes.value!.isNotEmpty;
        _definirDepois(!existente, null);
        if (existente) return const SizedBox.shrink();
      } else if (total == fez.length) {
        _definirDepois(false, true);
        return const SizedBox.shrink();
      }
    }
    final tema = Theme.of(context);
    Widget etapa(int n, IconData icone, String titulo, String subtitulo, VoidCallback acao) =>
      Semantics(
        value: fez[n] ? 'Concluído' : 'Pendente',
        child: ListTile(
          leading: Icon(fez[n] ? Icons.check_circle_outline : icone,
            color: fez[n] ? tema.colorScheme.secondary : tema.colorScheme.primary),
          title: Text(titulo),
          subtitle: Text(subtitulo),
          trailing: const Icon(Icons.chevron_right),
          onTap: acao,
        ),
      );
    return Card(child: Padding(padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.modoAjuda ? 'Primeiros passos' : 'Bem-vindo ao Cotidia!',
              style: tema.textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(widget.modoAjuda ? 'Organize seus estudos e crie hábitos. Tudo fica no seu aparelho.' : mensagemCotidia),
            if (!widget.modoAjuda) const Text(compromissoCotidia),
            const SizedBox(height: 10),
            Text('$total de ${fez.length} etapas concluídas', style: tema.textTheme.labelMedium),
            const SizedBox(height: 6),
            LinearProgressIndicator(value: total / fez.length),
          ])),
        const SizedBox(height: 8),
        etapa(0, Icons.menu_book_outlined, 'Adicione um item',
          'Livro, artigo, curso ou prática.', () => abrirEditor(context)),
        etapa(1, Icons.timer_outlined, 'Registre uma sessão',
          disponiveis.isEmpty ? 'Adicione um item para começar.' : 'Registre o tempo e o que aprendeu.',
          () => _registrar(disponiveis)),
        etapa(2, Icons.calendar_today_outlined, 'Estabeleça um hábito',
          disponiveis.isEmpty ? 'Adicione um item para definir uma meta.' : 'Escolha quantos dias estudar por semana.',
          () => _habito(disponiveis)),
        etapa(3, Icons.note_alt_outlined, 'Construa seu caderno',
          'Crie anotações ou cartões de revisão.', _caderno),
        if (!widget.modoAjuda)
          TextButton(onPressed: () => unawaited(ref.read(guiaProvider.notifier).definir(false)),
            child: const Text('Dispensar guia')),
      ]),
    ));
  }
}
