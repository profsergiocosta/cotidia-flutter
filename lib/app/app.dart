// Mantém a API Material do SDK durante a migração para material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/biblioteca/biblioteca_screen.dart';
import '../features/biblioteca/regras_item.dart';
import '../features/progresso/ofensiva.dart';
import '../features/estudo/cronometro_widget.dart';
import '../features/estudo/cronometro_notificacao.dart';
import '../features/habitos/habitos_widget.dart';
import '../features/caderno/caderno_screen.dart';
import '../features/caderno/compartilhar_texto.dart';
import '../features/cartoes/cartoes_repository.dart';
import '../features/portabilidade/portabilidade_screen.dart';
import 'providers.dart';
import '../core/ui/identidade.dart';

class CotidiaApp extends StatelessWidget {
  const CotidiaApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Cotidia',
    locale: const Locale('pt', 'BR'),
    supportedLocales: const [Locale('pt', 'BR')],
    // ignore: deprecated_member_use
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: temaCotidia(Brightness.light),
    darkTheme: temaCotidia(Brightness.dark),
    home: const CompartilharTextoHost(child: NotificacaoCronometroHost(child: HomeShell())),
  );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int index = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: index == 0 ? const MarcaCotidia() : Row(children: [
        const MarcaCotidia(somenteSimbolo: true), const SizedBox(width: 10),
        Expanded(child: Text(['Cotidia', 'Biblioteca', 'Caderno', 'Progresso'][index])),
      ]),
      actions: [
        IconButton(tooltip: 'Importação e exportação',
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => const PortabilidadeScreen())),
          icon: const Icon(Icons.import_export)),
        if (index == 0) IconButton(tooltip: 'Sobre o Cotidia', icon: const Icon(Icons.info_outline),
          onPressed: () => showAboutDialog(context: context, applicationName: 'Cotidia',
            applicationVersion: '0.8.0', applicationIcon: const MarcaCotidia(somenteSimbolo: true))),
        if (index == 1) IconButton(
          tooltip: 'Arquivados',
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => const ScaffoldWithArchived())),
          icon: const Icon(Icons.archive_outlined)),
      ],
    ),
    body: Column(children: [const FaixaCronometro(), Expanded(child: IndexedStack(index: index, children: [
      InicioScreen(onBiblioteca: () => setState(() => index = 1), onCaderno: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) =>
        Scaffold(appBar: AppBar(title: const Text('Caderno')), body: const Column(children: [FaixaCronometro(),
          Expanded(child: CadernoScreen(abaInicial: 1))]))))),
      const BibliotecaScreen(),
      const CadernoScreen(),
      const ProgressoScreen(),
    ]))]),
    floatingActionButton: index <= 1 ? FloatingActionButton.extended(
      onPressed: () => abrirEditor(context),
      icon: const Icon(Icons.add), label: const Text('Novo item')) : null,
    bottomNavigationBar: NavigationBar(
      selectedIndex: index,
      onDestinationSelected: (i) => setState(() => index = i),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.today_outlined), label: 'Início'),
        NavigationDestination(icon: Icon(Icons.local_library_outlined), label: 'Biblioteca'),
        NavigationDestination(icon: Icon(Icons.menu_book_outlined), label: 'Caderno'),
        NavigationDestination(icon: Icon(Icons.insights_outlined), label: 'Progresso'),
      ],
    ),
  );
}

class InicioScreen extends ConsumerWidget {
  const InicioScreen({super.key, required this.onBiblioteca, required this.onCaderno});
  final VoidCallback onBiblioteca, onCaderno;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(itensProvider(false));
    return items.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Não foi possível abrir a biblioteca: $e')),
      data: (lista) {
        final hoje = ref.watch(diaAtualProvider).value ?? DateTime.now();
        final sessoes = ref.watch(todasSessoesProvider).value ?? [];
        final recentes = <String, String>{};
        for (final sessao in sessoes) {
          final anterior = recentes[sessao.itemId];
          if (anterior == null || sessao.data.compareTo(anterior) > 0) {
            recentes[sessao.itemId] = sessao.data;
          }
        }
        final emAndamento = lista.where((i) => i.status == 'estudando' &&
          i.metaSemanal == null && i.id != idPraticaRevisao).toList()
          ..sort((a, b) => (recentes[b.id] ?? '').compareTo(recentes[a.id] ?? ''));
        const dias = ['segunda-feira','terça-feira','quarta-feira','quinta-feira',
          'sexta-feira','sábado','domingo'];
        const meses = ['janeiro','fevereiro','março','abril','maio','junho',
          'julho','agosto','setembro','outubro','novembro','dezembro'];
        return ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 100), children: [
          Text('Hoje', style: Theme.of(context).textTheme.headlineMedium),
          Text('${dias[hoje.weekday - 1]}, ${hoje.day} de ${meses[hoje.month - 1]}',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 20),
          HabitosHoje(itens: lista, onAbrir: (id) {
            if (id == idPraticaRevisao) { onCaderno(); } else { abrirDetalhe(context, id); }
          }),
          const SizedBox(height: 20),
          Text('Caderno', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          ref.watch(cartoesProvider).when(
            loading: () => const LinearProgressIndicator(),
            error: (_, _) => const Text('Não foi possível carregar os cartões.'),
            data: (cartoes) {
              final n = cartoes.where((c) => venceHoje(c.cartao, hoje)).length;
              return Card(child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                leading: Icon(Icons.style_outlined, color: Theme.of(context).colorScheme.primary),
                title: Text(n == 0 ? 'Cartões e diário' : '$n cartões para revisar'),
                subtitle: Text(n == 0 ? 'Abra suas anotações e cartões' : 'Continue sua revisão de hoje'),
                trailing: const Icon(Icons.chevron_right), onTap: onCaderno));
            }),
          const SizedBox(height: 20),
          Text('Continuar', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          if (emAndamento.isEmpty)
            EstadoVazio(icone: Icons.auto_stories_outlined, titulo: 'Seu próximo estudo',
              mensagem: 'Escolha um item da biblioteca para começar.',
              acao: OutlinedButton(onPressed: onBiblioteca, child: const Text('Abrir biblioteca')))
          else Card(child: Column(children: [
            for (final (n, i) in emAndamento.take(5).indexed) ...[
              if (n > 0) const Divider(height: 1, indent: 68, endIndent: 12),
              ListTile(leading: CapaItem(tipo: i.tipo, largura: 32),
                title: Text(i.titulo, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(recentes[i.id] == null ? TipoItem.values.byName(i.tipo).rotulo :
                  'Última sessão: ${recentes[i.id]!.split('-').reversed.join('/')}'),
                trailing: IniciarRapido(item: i), onTap: () => abrirDetalhe(context, i.id)),
            ],
          ])),
          const SizedBox(height: 20),
          const ResumoSemanal(),
        ]);
      },
    );
  }
}

class ResumoSemanal extends ConsumerWidget {
  const ResumoSemanal({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref.watch(todasSessoesProvider).when(
    loading: () => const LinearProgressIndicator(),
    error: (e, _) => const Text('Não foi possível calcular o progresso.'),
    data: (sessoes) {
      final hoje = ref.watch(diaAtualProvider).value ?? DateTime.now();
      final seg = segunda(hoje);
      final porDia = <String, int>{};
      for (final s in sessoes) {
        porDia.update(s.data, (n) => n + s.minutos, ifAbsent: () => s.minutos);
      }
      final semana = List.generate(7, (i) => dataCivil(DateTime(seg.year, seg.month, seg.day + i)));
      final feitos = semana.where((d) => (porDia[d] ?? 0) > 0).length;
      final minutos = semana.fold<int>(0, (sum, d) => sum + (porDia[d] ?? 0));
      final seq = ofensiva(minutosPorDia: porDia, hoje: hoje);
      return Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Esta semana', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$feitos/4', style: Theme.of(context).textTheme.headlineMedium),
              const Text('dias de estudo'),
            ])),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('${minutos ~/ 60}h ${minutos % 60}m', style: Theme.of(context).textTheme.headlineMedium),
              const Text('tempo estudado'),
            ])),
          ]),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: (feitos / 4).clamp(0.0, 1.0).toDouble()),
          const SizedBox(height: 14),
          Row(mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(7, (i) {
              final feito = (porDia[semana[i]] ?? 0) > 0;
              return Column(children: [
                Text(['S', 'T', 'Q', 'Q', 'S', 'S', 'D'][i]),
                const SizedBox(height: 6),
                Icon(feito ? Icons.check_circle : Icons.circle_outlined,
                    color: feito ? Theme.of(context).colorScheme.secondary : Theme.of(context).colorScheme.outline,
                    semanticLabel: feito ? 'Estudou' : 'Sem estudo'),
              ]);
            })),
          const SizedBox(height: 12),
          Row(children: [Icon(Icons.local_fire_department_outlined, size: 20, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 6), Text('Ofensiva: $seq ${seq == 1 ? 'semana' : 'semanas'}')]),
        ],
      )));
    },
  );
}

class ProgressoScreen extends ConsumerWidget {
  const ProgressoScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => ListView(
    padding: const EdgeInsets.all(20), children: [
      const ResumoSemanal(),
      const ResumoHabitosWidget(),
      const SizedBox(height: 18),
      Text('Histórico', style: Theme.of(context).textTheme.titleLarge),
      ref.watch(todasSessoesProvider).when(
        loading: () => const LinearProgressIndicator(),
        error: (e, _) => const Text('Erro ao carregar sessões.'),
        data: (sessoes) {
          final porDia = <String, int>{};
          for (final s in sessoes) {
            porDia.update(s.data, (n) => n + s.minutos, ifAbsent: () => s.minutos);
          }
          final dias = porDia.keys.toList()..sort((a, b) => b.compareTo(a));
          if (dias.isEmpty) {
            return const Padding(padding: EdgeInsets.all(12),
                child: Text('Registre uma sessão para acompanhar seu estudo.'));
          }
          return Column(children: dias.take(30).map((d) =>
              ListTile(title: Text(d.split('-').reversed.join('/')),
                  trailing: Text('${porDia[d]} min'))).toList());
        }),
    ],
  );
}
