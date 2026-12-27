// Mantém a API Material do SDK durante a migração para material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/database/app_database.dart';
import '../biblioteca/regras_item.dart';
import 'habitos.dart';
import '../cartoes/cartoes_repository.dart';

class _Habito {
  _Habito(this.item, this.sessoes, DateTime hoje)
      : semana = SemanaHabito(datas: sessoes.map((s) => s.data).toSet(),
          meta: item.metaSemanal!, hoje: hoje);
  final ItemLocal item;
  final List<SessaoLocal> sessoes;
  final SemanaHabito semana;
  int get minutosHoje => sessoes.where((s) => s.data == dataCivil(semana.hoje))
      .fold(0, (n, s) => n + s.minutos);
  int get sugestao {
    final validas = sessoes.where((s) => s.data.compareTo(dataCivil(semana.hoje)) <= 0).toList()
      ..sort((a, b) {
        final d = b.data.compareTo(a.data);
        return d == 0 ? b.criadaEm.compareTo(a.criadaEm) : d;
      });
    return validas.isEmpty ? 10 : validas.first.minutos;
  }
}

class SemanaHabitoWidget extends StatelessWidget {
  const SemanaHabitoWidget({super.key, required this.semana});
  final SemanaHabito semana;
  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.spaceAround,
    children: List.generate(7, (i) {
      final dia = semana.dias[i];
      final hoje = i == semana.hoje.weekday - 1;
      return Column(children: [
        Text(['S', 'T', 'Q', 'Q', 'S', 'S', 'D'][i],
          style: TextStyle(fontWeight: hoje ? FontWeight.bold : FontWeight.normal)),
        Icon(dia.feito ? Icons.check_circle : Icons.circle_outlined, size: 21,
          color: dia.feito ? Theme.of(context).colorScheme.primary :
              Theme.of(context).colorScheme.outline,
          semanticLabel: '${dia.data.day}/${dia.data.month}: ${dia.feito ? 'feito' : 'sem sessão'}'),
      ]);
    }));
}

class MetaHabitoItem extends ConsumerWidget {
  const MetaHabitoItem({super.key, required this.item});
  final ItemLocal item;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessoes = ref.watch(sessoesProvider(item.id));
    final hoje = ref.watch(diaAtualProvider).value ?? DateTime.now();
    final meta = item.metaSemanal;
    return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(meta == null ? 'Sem meta de hábito' : 'Hábito · $meta dias por semana',
            style: Theme.of(context).textTheme.titleMedium)),
          if (!item.arquivado)
            TextButton(onPressed: () => showDialog<void>(context: context,
              builder: (_) => _MetaDialog(item: item)),
              child: Text(meta == null ? 'Definir' : 'Alterar')),
        ]),
        if (meta != null) sessoes.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => const Text('Não foi possível calcular o hábito.'),
          data: (lista) {
            final datas = lista.map((s) => s.data).toSet();
            final semana = SemanaHabito(datas: datas, meta: meta, hoje: hoje);
            final forca = forcaDoHabito(datas: datas, meta: meta, hoje: hoje);
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${semana.feitos} de $meta dias · ${semana.cumprida ? 'Meta cumprida' : semana.noRitmo ? 'No ritmo' : 'Meta não alcançável nesta semana'}'),
              const SizedBox(height: 8),
              SemanaHabitoWidget(semana: semana),
              const SizedBox(height: 12),
              Text('Força do hábito: ${forca.percentual}% · ${forca.rotulo}'),
              const SizedBox(height: 6),
              LinearProgressIndicator(value: forca.percentual / 100),
            ]);
          }),
      ])));
  }
}

class _MetaDialog extends ConsumerStatefulWidget {
  const _MetaDialog({required this.item});
  final ItemLocal item;
  @override
  ConsumerState<_MetaDialog> createState() => _MetaDialogState();
}

class _MetaDialogState extends ConsumerState<_MetaDialog> {
  late int dias = widget.item.metaSemanal ?? 3;
  bool salvando = false;
  Future<void> salvar(int? valor) async {
    setState(() => salvando = true);
    try {
      await ref.read(bibliotecaProvider).definirMetaSemanal(widget.item.id, valor);
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
          e is FormatException ? e.message : 'Não foi possível salvar a meta.')));
        setState(() => salvando = false);
      }
    }
  }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Meta do hábito'),
    content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.item.titulo),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(initialValue: dias,
          decoration: const InputDecoration(labelText: 'Dias por semana'),
          items: List.generate(7, (i) => DropdownMenuItem(value: i + 1,
            child: Text(i == 0 ? '1 dia' : '${i + 1} dias'))),
          onChanged: salvando ? null : (v) => setState(() => dias = v ?? dias)),
      ]),
    actions: [
      if (widget.item.metaSemanal != null)
        TextButton(onPressed: salvando ? null : () => salvar(null), child: const Text('Remover meta')),
      TextButton(onPressed: salvando ? null : () => Navigator.pop(context), child: const Text('Cancelar')),
      FilledButton(onPressed: salvando ? null : () => salvar(dias), child: const Text('Salvar')),
    ]);
}

class HabitosHoje extends ConsumerWidget {
  const HabitosHoje({super.key, required this.itens, required this.onAbrir});
  final List<ItemLocal> itens;
  final ValueChanged<String> onAbrir;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitos = itens.where((i) => !i.arquivado && i.status != 'concluido' &&
        i.metaSemanal != null).toList();
    final hoje = ref.watch(diaAtualProvider).value ?? DateTime.now();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Hábitos de hoje', style: Theme.of(context).textTheme.titleLarge),
      if (habitos.isEmpty)
        const Padding(padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('Defina uma meta semanal em um item da biblioteca para criar um hábito.'))
      else ref.watch(todasSessoesProvider).when(
        loading: () => const LinearProgressIndicator(),
        error: (_, _) => const Text('Não foi possível carregar os hábitos.'),
        data: (sessoes) {
          final porItem = <String, List<SessaoLocal>>{};
          for (final s in sessoes) {
            (porItem[s.itemId] ??= []).add(s);
          }
          final lista = habitos.map((i) => _Habito(i, porItem[i.id] ?? [], hoje)).toList()
            ..sort((a, b) {
              final d = (a.semana.feitoHoje ? 1 : 0).compareTo(b.semana.feitoHoje ? 1 : 0);
              return d == 0 ? a.item.titulo.toLowerCase().compareTo(b.item.titulo.toLowerCase()) : d;
            });
          final feitos = lista.where((h) => h.semana.feitoHoje).length;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text('$feitos de ${lista.length} feitos hoje')),
            ...lista.map((h) => Card(child: Padding(padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: InkWell(onTap: () => onAbrir(h.item.id),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(h.item.titulo, style: Theme.of(context).textTheme.titleMedium),
                      Text('${h.semana.feitos}/${h.semana.meta} dias · ${h.semana.cumprida ? 'Meta cumprida' : h.semana.noRitmo ? 'No ritmo' : 'Fora do ritmo'}'),
                    ]))),
                  if (h.semana.feitoHoje)
                    Chip(avatar: const Icon(Icons.check, size: 18), label: Text('${h.minutosHoje} min'))
                  else if (h.item.id == idPraticaRevisao)
                    FilledButton.tonal(onPressed: () => onAbrir(h.item.id), child: const Text('Revisar'))
                  else FilledButton.tonalIcon(onPressed: () => showDialog<void>(context: context,
                    builder: (_) => _FeitoDialog(habito: h)),
                    icon: const Icon(Icons.check), label: const Text('Feito')),
                ]),
                const SizedBox(height: 8), SemanaHabitoWidget(semana: h.semana),
              ])))),
          ]);
        }),
    ]);
  }
}

class _FeitoDialog extends ConsumerStatefulWidget {
  const _FeitoDialog({required this.habito});
  final _Habito habito;
  @override
  ConsumerState<_FeitoDialog> createState() => _FeitoDialogState();
}

class _FeitoDialogState extends ConsumerState<_FeitoDialog> {
  late final minutos = TextEditingController(text: widget.habito.sugestao.toString());
  bool salvando = false;
  @override
  void dispose() {
    minutos.dispose();
    super.dispose();
  }
  Future<void> salvar() async {
    final n = int.tryParse(minutos.text.trim());
    if (n == null || n < 1 || n > 720) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Informe de 1 a 720 minutos.')));
      return;
    }
    setState(() => salvando = true);
    try {
      await ref.read(estudoProvider).registrarHabitoHoje(widget.habito.item.id,
          minutos: n, diaEsperado: dataCivil(widget.habito.semana.hoje));
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
          e is FormatException ? e.message : 'Não foi possível registrar o hábito.')));
        setState(() => salvando = false);
      }
    }
  }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Marcar como feito'),
    content: Column(mainAxisSize: MainAxisSize.min, children: [
      Text(widget.habito.item.titulo),
      const SizedBox(height: 14),
      TextField(controller: minutos, keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Minutos estudados hoje')),
    ]),
    actions: [
      TextButton(onPressed: salvando ? null : () => Navigator.pop(context), child: const Text('Cancelar')),
      FilledButton(onPressed: salvando ? null : salvar, child: const Text('Registrar')),
    ]);
}

class ResumoHabitosWidget extends ConsumerWidget {
  const ResumoHabitosWidget({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itens = ref.watch(itensProvider(false)).value;
    final sessoes = ref.watch(todasSessoesProvider).value;
    final hoje = ref.watch(diaAtualProvider).value ?? DateTime.now();
    if (itens == null || sessoes == null) {
      return const SizedBox.shrink();
    }
    final habitos = itens.where((i) => i.metaSemanal != null && !i.arquivado);
    final semanas = habitos.map((i) => SemanaHabito(
      datas: sessoes.where((s) => s.itemId == i.id).map((s) => s.data).toSet(),
      meta: i.metaSemanal!, hoje: hoje)).toList();
    if (semanas.isEmpty) {
      return const SizedBox.shrink();
    }
    final cumpridos = semanas.where((s) => s.cumprida).length;
    final noRitmo = semanas.where((s) => s.noRitmo).length;
    return Card(child: ListTile(
      leading: const Icon(Icons.checklist_rounded),
      title: Text('Hábitos: $cumpridos de ${semanas.length} metas cumpridas'),
      subtitle: Text('${noRitmo - cumpridos} ainda no ritmo · ${semanas.length - noRitmo} fora do ritmo')));
  }
}
