// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../biblioteca/regras_item.dart';
import 'ofensiva.dart';

const _dias = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];
const _meses = ['jan','fev','mar','abr','mai','jun','jul','ago','set','out','nov','dez'];

/// Mesma escala do calendário do Cotidia Web, baseada nos minutos do dia.
int nivelConstancia(int minutos) => switch (minutos) {
  <= 0 => 0,
  <= 30 => 1,
  <= 60 => 2,
  <= 120 => 3,
  _ => 4,
};

class DiaConstancia {
  const DiaConstancia(this.data, this.minutos);
  final DateTime data;
  final int minutos;
  int get nivel => nivelConstancia(minutos);
}

List<List<DiaConstancia?>> semanasConstancia(DateTime hoje, Map<String,int> minutos,
    {int dias = 365}) {
  if (dias < 1) throw ArgumentError.value(dias);
  final fim = DateTime(hoje.year, hoje.month, hoje.day);
  final inicio = DateTime(fim.year, fim.month, fim.day - dias + 1);
  final semanas = <List<DiaConstancia?>>[];
  var cursor = segunda(inicio);
  while (!cursor.isAfter(fim)) {
    semanas.add(List.generate(7, (i) {
      final d = DateTime(cursor.year, cursor.month, cursor.day + i);
      return d.isBefore(inicio) || d.isAfter(fim) ? null :
        DiaConstancia(d, minutos[dataCivil(d)] ?? 0);
    }));
    cursor = DateTime(cursor.year, cursor.month, cursor.day + 7);
  }
  return semanas;
}

List<Color> coresConstancia(Brightness brilho) => brilho == Brightness.dark
  ? const [Color(0xFF303E4B),Color(0xFF17616D),Color(0xFF168896),Color(0xFF30BAC9),Color(0xFF83E5ED)]
  : const [Color(0xFFE3E8EC),Color(0xFFBFE9EF),Color(0xFF6FD0DC),Color(0xFF00A3B8),Color(0xFF00707E)];

/// Cores e texto dos quadrinhos da semana, também no tema escuro.
({Color fundo, Color texto}) coresSemana(Brightness brilho, {required bool feito,
    required bool cumprida, required bool futuro}) {
  final escuro = brilho == Brightness.dark;
  if (feito && cumprida) {
    return escuro ? (fundo: const Color(0xFF82D38D), texto: const Color(0xFF13391C))
      : (fundo: const Color(0xFF267542), texto: Colors.white);
  }
  if (feito) {
    return escuro ? (fundo: const Color(0xFF73D8DE), texto: const Color(0xFF10393A))
      : (fundo: const Color(0xFF00A3B4), texto: const Color(0xFF102B30));
  }
  return escuro
    ? (fundo: futuro ? const Color(0xFF25333F) : const Color(0xFF344554),
      texto: const Color(0xFFDCE6EE))
    : (fundo: futuro ? const Color(0xFFEDF0F2) : const Color(0xFFE0E5E9),
      texto: const Color(0xFF43525E));
}

class SemanaQuadrinhos extends StatelessWidget {
  const SemanaQuadrinhos({super.key, required this.hoje, required this.feitos,
    required this.cumprida, this.minutos = const {}});
  final DateTime hoje;
  final Set<String> feitos;
  final bool cumprida;
  final Map<String,int> minutos;
  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final seg = segunda(hoje);
    final hojeCivil = dataCivil(hoje);
    return Row(children: [
      for (var i = 0; i < 7; i++) ...[
        if(i > 0) const SizedBox(width: 5),
        Expanded(child: Builder(builder: (context) {
          final d = DateTime(seg.year, seg.month, seg.day + i);
          final chave = dataCivil(d);
          final futuro = chave.compareTo(hojeCivil) > 0;
          final feito = feitos.contains(chave) && !futuro;
          final cores = coresSemana(tema.brightness, feito: feito, cumprida: cumprida, futuro: futuro);
          final situacao = futuro ? 'dia futuro' : !feito ? 'sem estudo' :
            minutos[chave] == null ? 'estudo feito' : '${minutos[chave]} min de estudo';
          final descricao = '${d.day}/${d.month}: $situacao';
          return Tooltip(message: descricao, triggerMode: TooltipTriggerMode.tap,
            child: Semantics(label: descricao, child: ExcludeSemantics(
              child: AspectRatio(aspectRatio: 1, child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(color: cores.fundo, borderRadius: BorderRadius.circular(10),
                  border: chave == hojeCivil ? Border.all(color: feito ? cores.texto : tema.colorScheme.primary, width: 2) : null),
                child: Text(_dias[i], style: tema.textTheme.labelLarge?.copyWith(color: cores.texto, fontWeight: FontWeight.w700)),
              )),
            )));
        })),
      ],
    ]);
  }
}

/// Calendário horizontal, do mais antigo à esquerda ao mais recente à direita.
/// Inicia no período mais recente, sem depender de rede.
class CalendarioConstancia extends ConsumerWidget {
  const CalendarioConstancia({super.key, this.itemId, this.dias = 365});
  final String? itemId;
  final int dias;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hoje = ref.watch(diaAtualProvider).value ?? DateTime.now();
    final sessoes = ref.watch(todasSessoesProvider);
    return sessoes.when(
      loading: () => const LinearProgressIndicator(),
      error: (_, _) => const Text('Não foi possível carregar a constância.'),
      data: (lista) {
        final minutos = <String,int>{};
        for (final s in lista) {
          if(itemId == null || s.itemId == itemId) {
            minutos.update(s.data, (v) => v + s.minutos, ifAbsent: () => s.minutos);
          }
        }
        return CalendarioMapa(hoje: hoje, minutos: minutos, dias: dias);
      },
    );
  }
}

class CalendarioMapa extends StatelessWidget {
  const CalendarioMapa({super.key, required this.hoje, required this.minutos, this.dias = 365});
  final DateTime hoje;
  final Map<String,int> minutos;
  final int dias;
  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = coresConstancia(tema.brightness);
    final semanas = semanasConstancia(hoje,minutos,dias:dias);
    final validos = semanas.expand((s) => s).whereType<DiaConstancia>();
    final diasAtivos = validos.where((d) => d.minutos > 0).length;
    final total = validos.fold<int>(0,(n,d)=>n+d.minutos);
    const passo = 19.0, quadrado = 15.0, topo = 24.0;
    final meses = <int,String>{};
    int? ultimo;
    for (var i=0; i<semanas.length; i++) {
      for(final dia in semanas[i].whereType<DiaConstancia>()) {
        if (dia.data.month != ultimo) {
          meses[i] = _meses[dia.data.month-1];
          ultimo = dia.data.month;
        }
      }
    }
    final estilo = tema.textTheme.labelSmall?.copyWith(color: tema.colorScheme.onSurfaceVariant);
    return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(dias == 365 ? 'Últimos 12 meses' : 'Últimos 6 meses', style: tema.textTheme.titleMedium),
        const SizedBox(height: 6),
        Text('$diasAtivos dias de estudo · ${total ~/ 60}h ${total % 60}min', style: tema.textTheme.bodyMedium),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 29, child: Column(children: [
            const SizedBox(height: topo),
            for (var i=0;i<7;i++) SizedBox(height: passo,
              child: Align(alignment: Alignment.centerLeft,
                child: Text(switch(i){0=>'seg',2=>'qua',4=>'sex',_=>''}, style: estilo, maxLines: 1, overflow: TextOverflow.ellipsis))),
          ])),
          Expanded(child: SingleChildScrollView(scrollDirection: Axis.horizontal, reverse: true,
            child: SizedBox(width: semanas.length * passo, height: topo + 7 * passo,
              child: Stack(children: [
                for(final mes in meses.entries) Positioned(left: mes.key * passo, top: 0,
                  child: Text(mes.value, style: estilo)),
                Positioned(left:0, top:topo, child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for(final semana in semanas) SizedBox(width:passo, child: Column(children: [
                    for(final dia in semana) SizedBox(height:passo, width:passo, child: Center(
                      child: dia == null ? const SizedBox.shrink() : Tooltip(
                        message: '${dia.data.day}/${dia.data.month}/${dia.data.year}: ${dia.minutos} min',
                        triggerMode: TooltipTriggerMode.tap,
                        child: Container(width:quadrado,height:quadrado,
                          decoration: BoxDecoration(color:cores[dia.nivel],borderRadius:BorderRadius.circular(3),
                            border: dia.nivel == 0 ? Border.all(color:tema.colorScheme.outlineVariant.withValues(alpha:.6)) : null)),
                      ),
                    )),
                  ])),
                ])),
              ])))),
        ]),
        const SizedBox(height: 8),
        Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 5, runSpacing: 4, children: [
          Text('Menos',style:estilo),
          for(final (i,cor) in cores.indexed) Tooltip(
            message: ['Sem estudo','1–30 min','31–60 min','61–120 min','Mais de 120 min'][i],
            triggerMode: TooltipTriggerMode.tap,
            child: Container(width: 16,height: 16,decoration: BoxDecoration(color:cor,borderRadius:BorderRadius.circular(3)))),
          Text('Mais',style:estilo),
        ]),
        const SizedBox(height: 4),
        Text('Deslize para ver outras semanas. Toque em um quadrinho para ver o tempo.',style:estilo),
      ],
    )));
  }
}
