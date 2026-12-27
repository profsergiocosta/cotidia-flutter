// Mantém a API Material do SDK durante a migração para material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/biblioteca/biblioteca_screen.dart';
import '../features/biblioteca/regras_item.dart';
import '../features/progresso/ofensiva.dart';
import '../features/estudo/cronometro_widget.dart';
import '../features/habitos/habitos_widget.dart';
import '../features/caderno/caderno_screen.dart';
import '../features/cartoes/cartoes_repository.dart';
import '../features/portabilidade/portabilidade_screen.dart';
import 'providers.dart';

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
    theme: ThemeData(useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF356C56)),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder())),
    darkTheme: ThemeData(useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF356C56), brightness: Brightness.dark),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder())),
    home: const HomeShell(),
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
      title: Text(['Coti·dia', 'Biblioteca', 'Caderno', 'Progresso'][index]),
      actions: [
        IconButton(tooltip: 'Importação e exportação',
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => const PortabilidadeScreen())),
          icon: const Icon(Icons.import_export)),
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
    floatingActionButton: index == 1 ? FloatingActionButton.extended(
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
        final emAndamento = lista.where((i) => i.status == 'estudando' && i.metaSemanal == null && i.id != idPraticaRevisao).take(5).toList();
        return ListView(padding: const EdgeInsets.all(20), children: [
          Text('Estudo de todo dia.', style: Theme.of(context).textTheme.headlineMedium),
          Text('Cotidia 0.5.0', style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 18),
          const ResumoSemanal(),
          ref.watch(cartoesProvider).when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (lista) {
              final hoje = ref.watch(diaAtualProvider).value ?? DateTime.now();
              final n = lista.where((c) => venceHoje(c.cartao, hoje)).length;
              return Card(child: ListTile(leading: const Icon(Icons.style_outlined),
                title: Text(n == 0 ? 'Caderno' : '$n cartões para revisar hoje'),
                trailing: const Icon(Icons.chevron_right), onTap: onCaderno));
            }),
          const SizedBox(height: 24),
          HabitosHoje(itens: lista, onAbrir: (id) {
            if (id == idPraticaRevisao) { onCaderno(); } else { abrirDetalhe(context, id); }
          }),
          const SizedBox(height: 24),
          Text('Continuar', style: Theme.of(context).textTheme.titleLarge),
          if (emAndamento.isEmpty)
            const Padding(padding: EdgeInsets.symmetric(vertical: 16),
              child: Text('Nenhum item em andamento. Escolha algo para estudar.')),
          ...emAndamento.map((i) => ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: Text(i.titulo),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => abrirDetalhe(context, i.id))),
          const SizedBox(height: 12),
          FilledButton.tonal(onPressed: onBiblioteca, child: const Text('Abrir biblioteca')),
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
      final hoje = DateTime.now();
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
          Text('$feitos de 4 dias de estudo • $minutos min'),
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
                    semanticLabel: feito ? 'Estudou' : 'Sem estudo'),
              ]);
            })),
          const SizedBox(height: 12),
          Text('Ofensiva: $seq ${seq == 1 ? 'semana' : 'semanas'}'),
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
