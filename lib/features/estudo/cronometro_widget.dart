import 'dart:async';
// Mantém a API Material do SDK durante a migração para material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/database/app_database.dart';
import 'cronometro_repository.dart';
import '../biblioteca/link_item.dart';
import '../../core/ui/identidade.dart';
import 'cronometro_notificacao_config.dart';

String _tempo(int segundos) {
  final h = segundos ~/ 3600;
  final m = (segundos ~/ 60 % 60).toString().padLeft(2, '0');
  final s = (segundos % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:$m:$s' : '$m:$s';
}

void _erro(BuildContext context, Object e) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
    e is FormatException ? e.message : 'Não foi possível atualizar o cronômetro.')));
}

class BotoesCronometro extends ConsumerWidget {
  const BotoesCronometro({super.key, required this.item});
  final ItemLocal item;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (item.arquivado) {
      return const SizedBox.shrink();
    }
    final estado = ref.watch(cronometroProvider);
    if (estado.isLoading || estado.hasError || estado.value != null) {
      return const SizedBox.shrink();
    }
    final link = urlDeEstudo(item.url);
    Future<void> iniciar(bool foco, {bool abrir = false}) async {
      try {
        await ref.read(cronometroRepositoryProvider).iniciar(item.id, foco: foco);
        if (abrir && link != null && context.mounted) {
          await abrirLinkItem(context, link);
        }
      } catch (e) {
        if (context.mounted) {
          _erro(context, e);
        }
      }
    }
    return Padding(padding: const EdgeInsets.only(bottom: 10), child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: FilledButton.icon(onPressed: () => iniciar(false),
            icon: const Icon(Icons.play_arrow), label: const Text('Começar'))),
          const SizedBox(width: 8),
          OutlinedButton.icon(onPressed: () => iniciar(true),
            icon: const Icon(Icons.timer_outlined), label: const Text("Foco 25'")),
        ]),
        if (link != null) OutlinedButton.icon(onPressed: () => iniciar(false, abrir: true),
          icon: const Icon(Icons.play_circle_outline), label: const Text('Começar e abrir link')),
      ]));
  }
}

// O relógio visual não determina o tempo registrado: apenas lê os instantes do banco.
class FaixaCronometro extends ConsumerStatefulWidget {
  const FaixaCronometro({super.key});
  @override
  ConsumerState<FaixaCronometro> createState() => _FaixaCronometroState();
}

class _FaixaCronometroState extends ConsumerState<FaixaCronometro> {
  Timer? ticker;
  bool ocupado = false;

  @override
  void dispose() {
    ticker?.cancel();
    super.dispose();
  }

  Future<void> _acao(Future<void> Function() acao) async {
    if (ocupado) {
      return;
    }
    setState(() => ocupado = true);
    try {
      await acao();
    } catch (e) {
      if (mounted) {
        _erro(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => ocupado = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ativo = ref.watch(cronometroProvider).value;
    if (ativo == null) {
      ticker?.cancel();
      ticker = null;
      return const SizedBox.shrink();
    }
    ticker ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
    final item = ref.watch(itemProvider(ativo.itemId)).value;
    final repo = ref.read(cronometroRepositoryProvider);
    final agora = DateTime.now();
    final segundos = segundosEstudados(ativo, agora);
    final rodando = ativo.trechoUtc != null;
    final foco = ativo.focoSegundos;
    final pausa = ativo.pausaAteUtc;
    final restante = pausa?.difference(agora).inSeconds ?? 0;
    return Material(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            const Icon(Icons.timer_outlined, size: 20),
            const SizedBox(width: 6),
            Expanded(child: InkWell(
              onTap: ocupado ? null : () => _acao(() async {
                await Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => CronometroDetalhe(token: ativo.token)));
              }),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${_tempo(segundos)}${rodando ? '' : ' · Pausado'}',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Theme.of(context).colorScheme.onSecondaryContainer)),
                Text(item?.titulo ?? 'Sessão de estudo',
                  overflow: TextOverflow.ellipsis, maxLines: 1, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSecondaryContainer)),
              ]))),
            AbrirLinkItem(url: item?.url, compacto: true),
            IconButton(tooltip: rodando ? 'Pausar' : 'Continuar',
              onPressed: ocupado ? null : () => _acao(() => rodando
                ? repo.pausar(ativo.token) : repo.continuar(ativo.token)),
              icon: Icon(rodando ? Icons.pause : Icons.play_arrow)),
            IconButton(tooltip: 'Anotar', onPressed: ocupado ? null : () =>
              _acao(() => _editarNota(context, repo, ativo)), icon: const Icon(Icons.edit_note)),
            IconButton(tooltip: 'Encerrar e salvar', onPressed: ocupado ? null : () =>
              _acao(() async {
                await repo.pausar(ativo.token);
                if (context.mounted) {
                  await Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => CronometroDetalhe(token: ativo.token)));
                }
              }), icon: const Icon(Icons.stop_circle_outlined)),
          ]),
          if (pausa != null || foco != null || segundos >= 7200)
            Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(
              pausa != null ? (restante > 0 ? 'Intervalo: ${_tempo(restante)}' : 'Intervalo concluído. Continue quando quiser.')
              : foco != null ? (segundos < foco ? 'Foco: ${_tempo(foco - segundos)} restantes'
                  : 'Foco concluído. Toque no tempo para as opções.')
              : 'Mais de 2 horas. Confira se esqueceu o cronômetro ligado.',
              style: Theme.of(context).textTheme.bodySmall)),
        ])),
    );
  }
}

Future<void> _editarNota(BuildContext context, CronometroRepository repo,
    CronometroLocal ativo) => showDialog<void>(context: context,
      builder: (_) => _NotaDialog(repo: repo, ativo: ativo));

class _NotaDialog extends StatefulWidget {
  const _NotaDialog({required this.repo, required this.ativo});
  final CronometroRepository repo;
  final CronometroLocal ativo;
  @override
  State<_NotaDialog> createState() => _NotaDialogState();
}

class _NotaDialogState extends State<_NotaDialog> {
  late final nota = TextEditingController(text: widget.ativo.nota);
  bool salvando = false;
  @override
  void dispose() {
    nota.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Anotações da sessão'),
    content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Wrap(spacing: 6, children: ['Resumo', 'Destaque', 'Ideia', 'Dúvida'].map((tipo) =>
        ActionChip(label: Text(tipo), onPressed: salvando ? null : () {
          nota.text += '${nota.text.isEmpty ? '' : '\n'}$tipo: ';
          nota.selection = TextSelection.collapsed(offset: nota.text.length);
        })).toList()),
      TextField(controller: nota, minLines: 4, maxLines: 8, maxLength: 2000,
        decoration: const InputDecoration(hintText: 'O que você está estudando?')),
    ])),
    actions: [
      TextButton(onPressed: salvando ? null : () => Navigator.pop(context), child: const Text('Cancelar')),
      FilledButton(onPressed: salvando ? null : () async {
        setState(() => salvando = true);
        try {
          await widget.repo.anotar(widget.ativo.token, nota.text);
          if (context.mounted) {
            Navigator.pop(context);
          }
        } catch (e) {
          if (context.mounted) {
            _erro(context, e);
            setState(() => salvando = false);
          }
        }
      }, child: const Text('Guardar nota')),
    ],
  );
}

class CronometroDetalhe extends ConsumerStatefulWidget {
  static int _abertos = 0;
  static bool get aberto => _abertos > 0;
  const CronometroDetalhe({super.key, required this.token});
  final String token;
  @override
  ConsumerState<CronometroDetalhe> createState() => _CronometroDetalheState();
}

class _CronometroDetalheState extends ConsumerState<CronometroDetalhe> {
  final minutos = TextEditingController();
  final posicao = TextEditingController();
  bool ocupado = false;
  bool editouMinutos = false;
  Timer? ticker;

  @override
  void initState() {
    super.initState();
    CronometroDetalhe._abertos++;
    ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }
  @override
  void dispose() {
    ticker?.cancel();
    CronometroDetalhe._abertos--;
    minutos.dispose();
    posicao.dispose();
    super.dispose();
  }

  Future<void> _acao(Future<void> Function() acao, {bool fechar = false}) async {
    if (ocupado) {
      return;
    }
    setState(() => ocupado = true);
    try {
      await acao();
      if (mounted && fechar) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        _erro(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => ocupado = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.watch(cronometroProvider).value;
    if (c == null || c.token != widget.token) {
      return Scaffold(appBar: AppBar(title: const Text('Cronômetro')),
        body: const Center(child: Text('Nenhuma sessão ativa.')));
    }
    final item = ref.watch(itemProvider(c.itemId)).value;
    final repo = ref.read(cronometroRepositoryProvider);
    final agora = DateTime.now();
    final s = segundosEstudados(c, agora);
    final rodando = c.trechoUtc != null;
    final foco = c.focoSegundos;
    final pausa = c.pausaAteUtc;
    final restante = pausa == null ? 0 : pausa.difference(agora).inSeconds;
    if (!editouMinutos) {
      final sugestao = minutosSugeridos(c, agora).toString();
      if (minutos.text != sugestao) {
        minutos.text = sugestao;
      }
    }
    return Scaffold(appBar: AppBar(title: const Text('Cronômetro')),
      body: SafeArea(top:false,child:ListView(padding: const EdgeInsets.fromLTRB(20,20,20,32), children: [
        Card(child: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
          SeloCotidia(texto: rodando ? 'Estudando' : 'Pausado', icone: rodando ? Icons.timer_outlined : Icons.pause,
            cor: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 12),
          Text(item?.titulo ?? 'Sessão de estudo', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          FittedBox(fit: BoxFit.scaleDown, child: Text(_tempo(s), textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.displayLarge)),
        ]))),
        AbrirLinkItem(url: item?.url),
        if (foco != null) ...[
          const SizedBox(height: 12),
          LinearProgressIndicator(value: (s / foco).clamp(0.0, 1.0).toDouble()),
          Text(s < foco ? 'Foco: ${_tempo(foco - s)} restantes' : 'Bloco de foco concluído'),
          OutlinedButton(onPressed: ocupado ? null : () => _acao(() => repo.maisFoco(c.token)),
            child: const Text('Adicionar 25 minutos de foco')),
          OutlinedButton(onPressed: ocupado ? null : () => _acao(() => repo.pausar(c.token, intervalo: true)),
            child: const Text('Intervalo de 5 minutos')),
        ],
        if (pausa != null)
          Text(restante > 0 ? 'Intervalo: ${_tempo(restante)}' : 'Intervalo concluído.'),
        if (s >= 7200)
          const Text('Mais de 2 horas de estudo. Revise a duração antes de salvar.'),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(onPressed: ocupado ? null : () => _acao(() =>
          rodando ? repo.pausar(c.token) : repo.continuar(c.token)),
          icon: Icon(rodando ? Icons.pause : Icons.play_arrow),
          label: Text(rodando ? 'Pausar' : 'Continuar')),
        OutlinedButton.icon(onPressed: ocupado ? null : () =>
          _acao(() => _editarNota(context, repo, c)), icon: const Icon(Icons.edit_note),
          label: Text(c.nota.isEmpty ? 'Anotar durante a sessão' : 'Editar anotações')),
        if (c.nota.isNotEmpty) SelectableText(c.nota),
        const SizedBox(height: 16),
        const ConfigNotificacaoCronometro(),
        const SizedBox(height: 24),
        Text('Registrar sessão', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        TextField(controller: minutos, keyboardType: TextInputType.number,
          onChanged: (_) => editouMinutos = true,
          decoration: const InputDecoration(labelText: 'Minutos estudados')),
        const SizedBox(height: 12),
        TextField(controller: posicao, keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: 'Onde parei (opcional)',
            helperText: item?.total == null ? null : 'Total: ${item!.total}')),
        const SizedBox(height: 16),
        FilledButton(onPressed: ocupado ? null : () => _acao(() async {
          final min = int.tryParse(minutos.text.trim());
          final pos = int.tryParse(posicao.text.trim());
          if (min == null || (posicao.text.trim().isNotEmpty && pos == null)) {
            throw const FormatException('Informe inteiros válidos.');
          }
          await repo.salvar(c.token, minutos: min, posicao: pos);
        }, fechar: true), child: const Text('Salvar sessão')),
        TextButton(onPressed: ocupado ? null : () async {
          final confirmado = await showDialog<bool>(context: context, builder: (ctx) =>
            AlertDialog(title: const Text('Descartar sessão?'),
              content: const Text('O tempo e a nota desta sessão não serão registrados.'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
                FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Descartar')),
              ]));
          if (confirmado == true && mounted) {
            await _acao(() => repo.descartar(c.token), fechar: true);
          }
        }, child: const Text('Descartar')),
      ])));
  }
}

class IniciarRapido extends ConsumerWidget {
  const IniciarRapido({super.key, required this.item});
  final ItemLocal item;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(cronometroProvider);
    final ativo = estado.value;
    final habilitado = !estado.isLoading && !estado.hasError && !item.arquivado;
    return IconButton.filled(
      style: estiloInicioRapido(context),
      tooltip: ativo?.itemId == item.id ? 'Abrir cronômetro' : 'Começar estudo',
      icon: Icon(ativo?.itemId == item.id ? Icons.timer_outlined : Icons.play_arrow_rounded,
        color: habilitado ? Theme.of(context).colorScheme.onPrimary : null),
      onPressed: !habilitado ? null : () async {
        try {
          if (ativo?.itemId == item.id) {
            await Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => CronometroDetalhe(token: ativo!.token)));
          } else {
            await ref.read(cronometroRepositoryProvider).iniciar(item.id);
          }
        } catch (e) {
          if (context.mounted) _erro(context, e);
        }
      });
  }
}
