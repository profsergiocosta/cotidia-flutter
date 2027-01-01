// Mantém a API Material do SDK durante a migração para material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/biblioteca/biblioteca_screen.dart';
import '../features/biblioteca/regras_item.dart';
import '../features/biblioteca/proximos_prazos.dart';
import '../features/colecoes/colecoes_screen.dart';
import '../features/progresso/ofensiva.dart';
import '../features/progresso/historico.dart';
import '../features/progresso/metas_widget.dart';
import '../features/progresso/metas_repository.dart';
import '../features/progresso/constancia_widget.dart';
import '../features/estudo/cronometro_widget.dart';
import '../features/estudo/cronometro_notificacao.dart';
import '../features/habitos/habitos_widget.dart';
import '../features/caderno/caderno_screen.dart';
import '../features/caderno/anotacoes_screen.dart';
import '../features/caderno/compartilhar_texto.dart';
import '../features/cartoes/cartoes_repository.dart';
import '../features/portabilidade/portabilidade_screen.dart';
import '../features/portabilidade/preferencia_backup.dart';
import '../features/producoes/producoes_screen.dart';
import 'providers.dart';
import '../features/ajuda/guia_primeiros_passos.dart';
import '../features/ajuda/sobre_cotidia.dart';
import '../core/ui/identidade.dart';
import '../core/ui/aparencia.dart';
import '../core/ui/mensagem_cotidia.dart';

class CotidiaApp extends ConsumerWidget {
  const CotidiaApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: nomeCotidia,
    locale: const Locale('pt', 'BR'),
    supportedLocales: const [Locale('pt', 'BR')],
    // ignore: deprecated_member_use
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: temaCotidia(Brightness.light),
    darkTheme: temaCotidia(Brightness.dark),
    themeMode: ref.watch(temaProvider).value ?? ThemeMode.system,
    home: const CompartilharTextoHost(child: NotificacaoCronometroHost(child: HomeShell())),
  );
}

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});
  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> with SingleTickerProviderStateMixin {
  int index = 0;
  late final TabController abasCaderno=TabController(length:3,vsync:this);
  @override
  void dispose(){abasCaderno.dispose();super.dispose();}
  void abrirAbaCaderno(int aba) {
    setState(() => index = 2);
    abasCaderno.animateTo(aba);
  }

  Future<void> _escolherTema() async {
    final atual = ref.read(temaProvider);
    if (atual.isLoading) return;
    final escolha = await escolherAparencia(context, atual.value ?? ThemeMode.system);
    if (!mounted || escolha == null) return;
    try {
      await ref.read(temaProvider.notifier).mudar(escolha);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Tema alterado nesta sessão. Não foi possível salvar a preferência.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final carregandoTema = ref.watch(temaProvider).isLoading;
    return Scaffold(
    appBar: AppBar(
      title: index == 0 ? const MarcaCotidia() : Text(['Cotidia', 'Biblioteca', 'Caderno', 'Progresso'][index]),
      actions: [
        if (index == 0) IconButton(tooltip: 'Novo item',
          onPressed: () => abrirEditor(context), icon: const Icon(Icons.add_rounded)),
        if (index == 1) PopupMenuButton<String>(
          tooltip: 'Adicionar à biblioteca', icon: const Icon(Icons.add_rounded),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'item', child: ListTile(leading: Icon(Icons.add), title: Text('Novo item'))),
            PopupMenuItem(value: 'bibliografia', child: ListTile(leading: Icon(Icons.upload_file), title: Text('Importar bibliografia'))),
          ],
          onSelected: (opcao) {
            if (opcao == 'item') abrirEditor(context);
            if (opcao == 'bibliografia') {
              Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const PortabilidadeScreen(somenteBibliografia: true)));
            }
          }),
        PopupMenuButton<String>(tooltip: 'Mais opções', onSelected: (opcao) {
          if (opcao == 'dados') {
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PortabilidadeScreen()));
          } else if (opcao == 'arquivados') {
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ScaffoldWithArchived()));
          } else if (opcao == 'aparencia') {
            _escolherTema();
          } else if (opcao == 'autor') {
            configurarAutor(context, ref);
          } else if (opcao == 'ajuda') {
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AjudaCotidiaScreen()));
          } else if (opcao == 'sobre') {
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SobreCotidiaScreen()));
          } else if (opcao == 'privacidade') {
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PrivacidadeCotidiaScreen()));
          }
        }, itemBuilder: (_) => [
          PopupMenuItem(value: 'aparencia', enabled: !carregandoTema,
            child: const ListTile(leading: Icon(Icons.brightness_6_outlined), title: Text('Aparência'))),
          const PopupMenuItem(value: 'autor', child: ListTile(leading: Icon(Icons.person_outline), title: Text('Meu nome como autor'))),
          const PopupMenuItem(value: 'dados', child: ListTile(leading: Icon(Icons.import_export), title: Text('Importar e exportar'))),
          const PopupMenuItem(value: 'arquivados', child: ListTile(leading: Icon(Icons.archive_outlined), title: Text('Arquivados'))),
          const PopupMenuItem(value: 'ajuda', child: ListTile(leading: Icon(Icons.help_outline), title: Text('Ajuda'))),
          const PopupMenuItem(value: 'privacidade', child: ListTile(leading: Icon(Icons.shield_outlined), title: Text('Política de privacidade'))),
          const PopupMenuItem(value: 'sobre', child: ListTile(leading: Icon(Icons.info_outline), title: Text('Sobre o Cotidia'))),
        ]),
      ],
    ),
    body: Column(children: [const FaixaCronometro(), Expanded(child: IndexedStack(index: index, children: [
      InicioScreen(onBiblioteca: () => setState(() => index = 1),
        onCaderno: () => abrirAbaCaderno(1), onRevisao: () => abrirAbaCaderno(2),
        onDiario: () => abrirAbaCaderno(0)),
      const BibliotecaComColecoes(),
      CadernoScreen(controlador:abasCaderno),
      const ProgressoScreen(),
    ]))]),
    bottomNavigationBar: NavigationBar(
      selectedIndex: index,
      onDestinationSelected: (i) => setState(() => index = i),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Início'),
        NavigationDestination(icon: Icon(Icons.local_library_outlined), selectedIcon: Icon(Icons.local_library), label: 'Biblioteca'),
        NavigationDestination(icon: Icon(Icons.article_outlined), selectedIcon: Icon(Icons.article), label: 'Caderno'),
        NavigationDestination(icon: Icon(Icons.insights_outlined), label: 'Progresso'),
      ],
    ),
  );
  }
}

class InicioScreen extends ConsumerWidget {
  const InicioScreen({super.key, required this.onBiblioteca, required this.onCaderno,
    required this.onRevisao, required this.onDiario});
  final VoidCallback onBiblioteca, onCaderno, onRevisao, onDiario;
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
        return ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 24), children: [
          Text('Hoje', style: Theme.of(context).textTheme.headlineMedium),
          Text('${dias[hoje.weekday - 1]}, ${hoje.day} de ${meses[hoje.month - 1]}',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 12),
          const GuiaPrimeirosPassos(),
          const ResumoSemanal(),
          const SizedBox(height: 20),
          HabitosHoje(itens: lista, onAbrir: (id) {
            if (id == idPraticaRevisao) { onRevisao(); } else { abrirDetalhe(context, id); }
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
              ListTile(leading: CapaItem(tipo: i.tipo, largura: 32, titulo: i.titulo, id: i.id),
                title: Text(i.titulo, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(recentes[i.id] == null ? TipoItem.values.byName(i.tipo).rotulo :
                  'Última sessão: ${recentes[i.id]!.split('-').reversed.join('/')}'),
                trailing: IniciarRapido(item: i), onTap: () => abrirDetalhe(context, i.id)),
            ],
          ])),
          const SizedBox(height: 20),
          Text('Caderno', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Card(child: Column(children: [
            ListTile(
              leading: const Icon(Icons.note_alt_outlined),
              title: const Text('Anotações'),
              trailing: IconButton(tooltip: 'Nova anotação', icon: const Icon(Icons.add),
                onPressed: () => abrirAnotacao(context)), onTap: onCaderno),
            const Divider(height: 1, indent: 56),
            ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: const Text('Diário de estudo'),
              trailing: const Icon(Icons.chevron_right), onTap: onDiario),
            const Divider(height: 1, indent: 56),
            ref.watch(cartoesProvider).when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => ListTile(
                title: const Text('Cartões'), subtitle: const Text('Contagem indisponível'),
                onTap: onRevisao),
              data: (cartoes) {
                final n = cartoes.where((c) => venceHoje(c.cartao, hoje)).length;
                return ListTile(
                  leading: Icon(Icons.style_outlined, color: Theme.of(context).colorScheme.primary),
                  title: Text(n == 0 ? 'Cartões' : '$n cartões para revisar'),
                  trailing: const Icon(Icons.chevron_right), onTap: onRevisao);
              }),
          ])),
          const SizedBox(height: 20),
          ProximosPrazos(prazos: listarPrazos(lista, ref.watch(colecoesProvider).value ?? []),
            hoje: hoje, onItem: (id) => abrirDetalhe(context, id),
            onColecao: (id) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) =>
              ColecaoDetalhe(id: id, onAbrirItem: (item) => abrirDetalhe(context, item))))),
          if(ref.watch(estadoBackupProvider).value?.pendente(hoje)==true) ...[
            const SizedBox(height: 12),
            Card(child:ListTile(
              leading:const Icon(Icons.backup_outlined),
              title:const Text('Hora de criar um backup'),
              subtitle:const Text('Guarde uma cópia ZIP dos seus dados.'),
              trailing:const Icon(Icons.chevron_right),
              onTap:()=>Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>const PortabilidadeScreen())))),
          ],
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
      final datasFeitas = semana.where((d) => d.compareTo(dataCivil(hoje)) <= 0 && (porDia[d] ?? 0) > 0).toSet();
      final feitos = datasFeitas.length;
      final minutos = datasFeitas.fold<int>(0, (sum, d) => sum + (porDia[d] ?? 0));
      final meta = ref.watch(metasProvider).value?.geral ?? const MetaSemanal();
      final feito = meta.porMinutos ? minutos : feitos;
      final cumprida = feito >= meta.valor;
      final seq = ofensiva(minutosPorDia: porDia, hoje: hoje,meta:meta.valor,porMinutos:meta.porMinutos);
      return Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(spacing: 8, runSpacing: 5, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text('Esta semana', style: Theme.of(context).textTheme.titleLarge),
            if (cumprida) SeloCotidia(texto: 'Meta cumprida', icone: Icons.check,
              cor: corEstadoCotidia(context, StatusItem.concluido)),
            IconButton(tooltip:'Alterar meta semanal',icon:const Icon(Icons.edit_outlined,size:18),
              onPressed:()=>editarMetaGeral(context,ref,meta)),
          ]),
          const SizedBox(height: 12),
          SemanaQuadrinhos(hoje: hoje, feitos: datasFeitas, cumprida: cumprida, minutos: porDia),
          const SizedBox(height: 14),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${minutos ~/ 60}h ${minutos % 60}m', style: Theme.of(context).textTheme.headlineMedium),
              Text('tempo de estudo', style: Theme.of(context).textTheme.bodySmall),
            ])),
            const SizedBox(width: 8),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$feito/${meta.valor}', style: Theme.of(context).textTheme.headlineMedium),
              Text(meta.porMinutos?'minutos da meta':'dias da meta', style: Theme.of(context).textTheme.bodySmall),
            ])),
          ]),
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
      const SizedBox(height: 12),
      const TempoProducaoSemanal(),
      const SizedBox(height: 12),
      const CalendarioConstancia(),
      const SizedBox(height: 12),
      const ResumoHabitosWidget(),
      const SizedBox(height: 12),
      const MetasPainel(),
      const SizedBox(height: 18),
      const AtividadeRecente(),
    ],
  );
}

class AtividadeRecente extends ConsumerWidget {
  const AtividadeRecente({super.key});
  @override
  Widget build(BuildContext context,WidgetRef ref)=>Column(
    crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text('Atividade recente',style:Theme.of(context).textTheme.titleLarge),
      const SizedBox(height:8),
      ref.watch(todasSessoesProvider).when(
        loading:()=>const LinearProgressIndicator(),
        error:(_,_)=>const Text('Erro ao carregar sessões.'),
        data:(sessoes){
          final dias=diasRecentes(sessoes);
          if(dias.isEmpty){
            return const Padding(padding:EdgeInsets.all(12),
              child:Text('Registre uma sessão em um item da biblioteca para acompanhar seu estudo.'));
          }
          return Card(child:Column(children:[
            for(final (n,d) in dias.indexed)...[
              if(n>0)const Divider(height:1,indent:48),
              ListTile(leading:const Icon(Icons.calendar_today_outlined,size:18),
                title:Text(d.dia.split('-').reversed.join('/')),
                trailing:Text(duracaoHistorico(d.minutos),style:Theme.of(context).textTheme.labelLarge),
                onTap:()=>Navigator.of(context).push(MaterialPageRoute<void>(
                  builder:(_)=>HistoricoSessoesScreen(dia:d.dia)))),
            ],
            const Divider(height:1),
            Padding(padding:const EdgeInsets.all(4),child:TextButton(
              onPressed:()=>Navigator.of(context).push(MaterialPageRoute<void>(
                builder:(_)=>const HistoricoSessoesScreen())),
              child:const Text('Ver histórico completo'))),
          ]));
        }),
    ]);
}

class AjudaCotidiaScreen extends StatelessWidget {
  const AjudaCotidiaScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ajuda')),
    body: SafeArea(top: false, child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const GuiaPrimeirosPassos(modoAjuda: true),
        const SizedBox(height: 12),
        Card(child: ListTile(
          leading: const Icon(Icons.backup_outlined),
          title: const Text('Proteja seus dados'),
          subtitle: const Text('O Cotidia funciona sem conta ou servidor. Guarde um backup ZIP fora do aparelho antes de desinstalar ou trocar de celular.'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PortabilidadeScreen())),
        )),
      ],
    )),
  );
}
