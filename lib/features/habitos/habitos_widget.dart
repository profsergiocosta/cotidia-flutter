// Mantém a API Material do SDK durante a migração para material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../core/ui/editor_layout.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/database/app_database.dart';
import '../biblioteca/regras_item.dart';
import 'habitos.dart';
import '../../core/ui/identidade.dart';
import '../progresso/constancia_widget.dart';
import '../cartoes/cartoes_repository.dart';
import '../estudo/cronometro_widget.dart';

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
  Widget build(BuildContext context) => SemanaQuadrinhos(hoje: semana.hoje,
    feitos: semana.dias.where((d) => d.feito).map((d) => dataCivil(d.data)).toSet(),
    cumprida: semana.cumprida);
}

Future<void> definirMetaHabito(BuildContext context, ItemLocal item) =>
  showDialog<void>(context: context, builder: (_) => _MetaDialog(item: item));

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
            TextButton(onPressed: () => definirMetaHabito(context, item),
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
              Text('${semana.feitos} de $meta dias · ${semana.situacao}'),
              const SizedBox(height: 8),
              SemanaHabitoWidget(semana: semana),
              const SizedBox(height: 12),
              Text('Força do hábito: ${forca.percentual}% · ${forca.rotulo}', style: Theme.of(context).textTheme.bodySmall),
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
          final pendentes = lista.where((h) => !h.semana.feitoHoje).toList();
          final feitos = lista.where((h) => h.semana.feitoHoje).toList();
          Widget linha(_Habito h) => Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(children: [
              Icon(h.semana.feitoHoje ? Icons.check_circle : Icons.circle_outlined, size: 18,
                color: h.semana.feitoHoje ? Theme.of(context).colorScheme.secondary :
                  Theme.of(context).colorScheme.outline),
              const SizedBox(width: 10),
              Expanded(child: InkWell(onTap: () => onAbrir(h.item.id),
                child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(h.item.titulo, style: Theme.of(context).textTheme.titleMedium),
                    Text('${h.semana.feitos} de ${h.semana.meta} na semana'
                      '${h.semana.cumprida ? ' · Meta cumprida' : ''}',
                      style: Theme.of(context).textTheme.bodySmall),
                  ])))),
              if (h.semana.feitoHoje)
                Text('${h.minutosHoje} min', style: Theme.of(context).textTheme.labelMedium)
              else if (h.item.id == idPraticaRevisao)
                IconButton.filled(tooltip: 'Revisar cartões', style: estiloInicioRapido(context),
                  icon: Icon(Icons.play_arrow_rounded, color: Theme.of(context).colorScheme.onPrimary),
                  onPressed: () => onAbrir(h.item.id))
              else ...[
                IniciarRapido(item: h.item),
                IconButton.outlined(tooltip: 'Marcar como feito', icon: const Icon(Icons.check),
                  onPressed: () => showDialog<void>(context: context,
                    builder: (_) => _FeitoDialog(habito: h))),
              ],
            ]));
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.only(top: 5, bottom: 9),
              child: Text('${feitos.length} de ${lista.length} feitos hoje',
                style: Theme.of(context).textTheme.bodySmall)),
            Card(child: Column(children: [
              for (final (n, h) in pendentes.indexed) ...[
                if (n > 0) const Divider(height: 1, indent: 38, endIndent: 12),
                linha(h),
              ],
              if (feitos.isNotEmpty)
                ExpansionTile(key: const PageStorageKey('habitos-feitos'),
                  leading: Icon(Icons.check_circle_outline, color: Theme.of(context).colorScheme.secondary),
                  title: Text('${feitos.length} ${feitos.length == 1 ? 'feito' : 'feitos'}'),
                  children: feitos.map(linha).toList()),
            ])),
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

typedef HabitoResumo = ({String titulo, SemanaHabito semana});

class ResumoHabitosWidget extends ConsumerWidget {
  const ResumoHabitosWidget({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itens=ref.watch(itensProvider(false)).value;
    final sessoes=ref.watch(todasSessoesProvider).value;
    final hoje=ref.watch(diaAtualProvider).value??DateTime.now();
    if(itens==null||sessoes==null) return const SizedBox.shrink();
    final habitos=itens.where((i)=>i.metaSemanal!=null&&!i.arquivado&&i.status!='concluido');
    final semanas=<HabitoResumo>[
      for(final i in habitos) (titulo:i.titulo,semana:SemanaHabito(
        datas:sessoes.where((s)=>s.itemId==i.id).map((s)=>s.data).toSet(),meta:i.metaSemanal!,hoje:hoje)),
    ];
    if(semanas.isEmpty) return const SizedBox.shrink();
    return ResumoHabitosCard(habitos:semanas);
  }
}

class ResumoHabitosCard extends StatelessWidget {
  const ResumoHabitosCard({super.key,required this.habitos});
  final List<HabitoResumo> habitos;

  void _detalhes(BuildContext context){
    final grupos=[
      ('Metas atingidas',habitos.where((h)=>h.semana.cumprida).toList()),
      ('Ainda possíveis de cumprir',habitos.where((h)=>!h.semana.cumprida&&h.semana.noRitmo).toList()),
      ('Não atingíveis nesta semana',habitos.where((h)=>!h.semana.noRitmo).toList()),
    ];
    mostrarPainelInferior<void>(context:context,
      builder:(ctx)=>FractionallySizedBox(heightFactor:.85,child:ListView(padding:const EdgeInsets.all(20),children:[
        Text('Hábitos desta semana',style:Theme.of(ctx).textTheme.headlineSmall),
        const Text('A semana vai de segunda a domingo. Cada dia com uma sessão registrada conta uma vez.'),
        const SizedBox(height:16),
        for(final (rotulo,lista) in grupos) ...[
          Text('$rotulo (${lista.length})',style:Theme.of(ctx).textTheme.titleMedium),
          const SizedBox(height:6),
          if(lista.isEmpty) const Padding(padding:EdgeInsets.only(bottom:12),child:Text('Nenhum hábito nesta situação.')),
          for(final h in lista) Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(
            crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(h.titulo,style:Theme.of(ctx).textTheme.titleMedium),
              Text('${h.semana.feitos} de ${h.semana.meta} dias · ${h.semana.cumprida?'Meta atingida':'Faltam ${h.semana.faltam} ${h.semana.faltam==1?'dia':'dias'}'}'),
              if(!h.semana.cumprida) Text('${h.semana.diasDisponiveis} ${h.semana.diasDisponiveis==1?'dia disponível':'dias disponíveis'} até domingo'),
              const SizedBox(height:8),SemanaHabitoWidget(semana:h.semana),
            ]))),
          const SizedBox(height:12),
        ],
      ])));
  }
  @override
  Widget build(BuildContext context){
    final total=habitos.length;
    if(total==0) return const SizedBox.shrink();
    final atingidas=habitos.where((h)=>h.semana.cumprida).length;
    final possiveis=habitos.where((h)=>!h.semana.cumprida&&h.semana.noRitmo).length;
    Widget linha(IconData icone,String rotulo,int n,Color cor)=>Padding(
      padding:const EdgeInsets.symmetric(vertical:3),child:Row(children:[
        Icon(icone,size:20,color:cor),const SizedBox(width:10),Expanded(child:Text(rotulo)),
        Text('$n',style:Theme.of(context).textTheme.titleSmall),
      ]));
    final tema=Theme.of(context);
    return Card(child:InkWell(borderRadius:BorderRadius.circular(16),onTap:()=>_detalhes(context),
      child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Row(children:[Expanded(child:Text('Hábitos desta semana',style:tema.textTheme.titleLarge)),
          const Icon(Icons.chevron_right)]),
        const SizedBox(height:8),
        Text('$atingidas de $total metas atingidas',style:tema.textTheme.titleMedium),
        const SizedBox(height:8),LinearProgressIndicator(value:atingidas/total),
        const SizedBox(height:12),
        linha(Icons.check_circle_outline,'Atingidas',atingidas,tema.colorScheme.secondary),
        linha(Icons.schedule,'Ainda possíveis de cumprir',possiveis,tema.colorScheme.primary),
        linha(Icons.event_busy_outlined,'Não atingíveis nesta semana',total-atingidas-possiveis,tema.colorScheme.onSurfaceVariant),
        const SizedBox(height:6),Text('Toque para ver os hábitos',style:tema.textTheme.bodySmall),
      ]))));
  }
}
