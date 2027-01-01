import 'dart:async';
import 'dart:typed_data';
// Mantém a API Material do SDK durante a migração para material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/database/app_database.dart';
import 'regras_item.dart';
import 'topicos_itens.dart';
import 'cadastro_tipo.dart';
import 'editor_metadados.dart';
import 'metadados_bibliograficos.dart';
import 'link_item.dart';
import 'visualizacoes.dart';
import 'editar_capa.dart';
import 'prazo_widget.dart';
import 'consulta_bibliografica.dart';
import 'referencias_screen.dart';
import 'consultas_screen.dart';
import 'leitor_isbn.dart';
import '../../core/ui/capas_locais.dart';
import '../../core/ui/identidade.dart';
import '../../core/ui/editor_layout.dart';
import '../estudo/cronometro_widget.dart';
import '../habitos/habitos_widget.dart';
import '../progresso/constancia_widget.dart';
import '../progresso/historico.dart';
import '../caderno/caderno_screen.dart';
import '../cartoes/cartoes_repository.dart';
import '../colecoes/colecoes_screen.dart';
import '../producoes/producoes_screen.dart';
import '../portabilidade/portabilidade_screen.dart';

void abrirEditor(BuildContext context, [ItemLocal? item]) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => EditorItem(item: item)));

void abrirDetalhe(BuildContext context, String id) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => DetalheItem(id: id)));

class ScaffoldWithArchived extends StatelessWidget {
  const ScaffoldWithArchived({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Arquivados')),
      body: const Column(children: [FaixaCronometro(), Expanded(child: BibliotecaScreen(arquivados: true))]));
}

/// Biblioteca, coleções e produções compartilham a mesma base de itens.
class BibliotecaComColecoes extends StatelessWidget {
  const BibliotecaComColecoes({super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(length:3,child:Column(children:[
    const TabBar(tabs:[Tab(text:'Itens'),Tab(text:'Coleções'),Tab(text:'Produções')]),
    Expanded(child:TabBarView(children:[
      const BibliotecaScreen(),
      ColecoesScreen(onAbrirItem:(id)=>abrirDetalhe(context,id)),
      ProducoesScreen(onAbrirItem: (id) => abrirDetalhe(context,id),
        onNovo: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => const EditorItem(novaProducao: true)))),
    ])),
  ]));
}

class BibliotecaScreen extends ConsumerStatefulWidget {
  const BibliotecaScreen({super.key, this.arquivados = false});
  final bool arquivados;
  @override
  ConsumerState<BibliotecaScreen> createState() => _BibliotecaScreenState();
}

class _BibliotecaScreenState extends ConsumerState<BibliotecaScreen> {
  final buscaController = TextEditingController();
  String busca = '';
  Set<String> filtrosTipo = {};
  Set<String> filtrosEstado = {};
  Set<String> filtrosTopicos = {};
  Set<String> filtrosColecoes = {};
  VisaoBiblioteca visao = VisaoBiblioteca.lista;
  OrdenacaoBiblioteca ordenacao = OrdenacaoBiblioteca.atualizados;
  final preferencias = const PreferenciaVisualizacao();
  bool selecionou = false;
  String? itemSelecionado;
  Future<void> filaPreferencias = Future.value();

  @override
  void initState() {
    super.initState();
    unawaited(_lerPreferencia());
  }

  Future<void> _lerPreferencia() async {
    try {
      final anterior = await preferencias.ler(widget.arquivados);
      if (mounted && !selecionou) setState(() => visao = anterior);
    } catch (_) {
      // Preferência visual opcional; usar a lista caso indisponível.
    }
  }

  void _mudarVisao(VisaoBiblioteca nova) {
    selecionou = true;
    setState(() => visao = nova);
    final arquivados = widget.arquivados;
    filaPreferencias = filaPreferencias.then((_) async {
      try {
        await preferencias.salvar(arquivados, nova);
      } catch (_) {
        // A visualização continua funcionando nesta sessão.
      }
    });
  }

  @override
  void dispose() {
    buscaController.dispose();
    super.dispose();
  }

  void _limparBuscaEFiltros() {
    buscaController.clear();
    setState(() {
      busca = '';
      filtrosTipo.clear(); filtrosEstado.clear();
      filtrosTopicos.clear(); filtrosColecoes.clear();
    });
  }

  // Uma seleção vazia representa todos os valores daquele grupo.
  Future<void> _abrirFiltros() async {
    final tipos = {...filtrosTipo}, estados = {...filtrosEstado};
    final topicos = {...filtrosTopicos}, colecoes = {...filtrosColecoes};
    final mapa = ref.read(topicosItensProvider).value ?? <String, List<String>>{};
    final grupos = ref.read(colecoesProvider).value ?? [];
    final disponiveis = {...mapa.values.expand((v) => v), ...topicos}.toList()..sort();
    final nomes = {for (final c in grupos) c.id: c.nome};
    final idsColecoes = {...nomes.keys, ...colecoes}.toList()
      ..sort((a,b) => (nomes[a] ?? a).compareTo(nomes[b] ?? b));
    String buscarOrganizacao = '';
    final escolha = await mostrarPainelInferior<({Set<String> tipos, Set<String> estados,
        Set<String> topicos, Set<String> colecoes})>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, atualizar) {
        final cores = Theme.of(ctx).colorScheme;
        Widget opcao(String rotulo, bool selecionada, ValueChanged<bool> mudar) =>
          FilterChip(label: Text(rotulo), selected: selecionada, onSelected: mudar,
            showCheckmark: true, selectedColor: cores.primary,
            checkmarkColor: cores.onPrimary,
            labelStyle: TextStyle(color: selecionada ? cores.onPrimary : cores.onSurface),
            side: BorderSide(color: selecionada ? cores.primary : cores.outlineVariant));
        void alternar(Set<String> grupo, String valor, bool marcar) {
          atualizar(() {
            if (marcar) { grupo.add(valor); } else { grupo.remove(valor); }
          });
        }

        return SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Filtrar biblioteca', style: Theme.of(ctx).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text('Selecione uma ou mais opções.', style: Theme.of(ctx).textTheme.bodyMedium),
            const SizedBox(height: 14),
            Text('Tipo', style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 3, children: [
              opcao('Tudo', tipos.isEmpty, (_) => atualizar(tipos.clear)),
              for (final t in TipoItem.values) opcao(t.rotulo, tipos.contains(t.name),
                (marcar) => alternar(tipos, t.name, marcar)),
            ]),
            const SizedBox(height: 16),
            Text('Estado', style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 3, children: [
              opcao('Todos', estados.isEmpty, (_) => atualizar(estados.clear)),
              for (final s in StatusItem.values) opcao(s.rotulo, estados.contains(s.codigo),
                (marcar) => alternar(estados, s.codigo, marcar)),
            ]),
            const SizedBox(height: 16),
            if (disponiveis.length + idsColecoes.length > 12)
              TextField(onChanged: (v) => atualizar(() => buscarOrganizacao = normalizarBuscaBiblioteca(v)),
                decoration: const InputDecoration(labelText: 'Buscar tópico ou coleção',
                  prefixIcon: Icon(Icons.search))),
            Text('Tópicos', style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 6),
            if (disponiveis.isEmpty) const Text('Nenhum tópico cadastrado.'),
            Wrap(spacing: 6, runSpacing: 3, children: [
              opcao('Todos', topicos.isEmpty, (_) => atualizar(topicos.clear)),
              for (final t in disponiveis.where((t) => topicos.contains(t) || normalizarBuscaBiblioteca(t).contains(buscarOrganizacao)))
                opcao(t, topicos.contains(t), (marcar) => alternar(topicos, t, marcar)),
            ]),
            const SizedBox(height: 16),
            Text('Coleções', style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 6),
            if (idsColecoes.isEmpty) const Text('Nenhuma coleção cadastrada.'),
            Wrap(spacing: 6, runSpacing: 3, children: [
              opcao('Todas', colecoes.isEmpty, (_) => atualizar(colecoes.clear)),
              for (final c in idsColecoes.where((c) => colecoes.contains(c) ||
                  normalizarBuscaBiblioteca(nomes[c] ?? '').contains(buscarOrganizacao)))
                opcao(nomes[c] ?? 'Coleção removida', colecoes.contains(c),
                  (marcar) => alternar(colecoes, c, marcar)),
            ]),
            const SizedBox(height: 18),
            FilledButton(onPressed: () => Navigator.pop(ctx,
                (tipos: tipos, estados: estados, topicos: topicos, colecoes: colecoes)),
              child: const Text('Aplicar filtros')),
            TextButton(onPressed: () => Navigator.pop(ctx,
                (tipos: <String>{}, estados: <String>{}, topicos: <String>{}, colecoes: <String>{})),
              child: const Text('Limpar filtros')),
          ]));
      }));
    if (escolha != null && mounted) {
      setState(() { filtrosTipo = escolha.tipos; filtrosEstado = escolha.estados;
        filtrosTopicos = escolha.topicos; filtrosColecoes = escolha.colecoes; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dados = ref.watch(itensProvider(widget.arquivados));
    final itens = dados.value ?? <ItemLocal>[];
    final mapaTopicos = ref.watch(topicosItensProvider).value ?? <String, List<String>>{};
    final colecoes = ref.watch(colecoesProvider).value ?? [];
    final nomesColecoes = {for (final c in colecoes) c.id: c.nome};
    final colecoesPorItem = <String, Set<String>>{};
    for (final c in colecoes) {
      for (final e in c.entradas) {
        (colecoesPorItem[e.itemId] ??= {}).add(c.id);
      }
    }
    final estadoAutores = ref.watch(dadosProducaoProvider);
    final dadosAutores = estadoAutores.value;
    final autores = {for (final i in itens) i.id: dadosAutores?.autores(i.id) ?? const <String>[]};
    final estadoSessoes = ordenacao == OrdenacaoBiblioteca.sessao ? ref.watch(todasSessoesProvider) : null;
    final ultimasSessoes = <String,String>{};
    for (final s in estadoSessoes?.value ?? const <SessaoLocal>[]) {
      if (s.data.compareTo(ultimasSessoes[s.itemId] ?? '') > 0) {
        ultimasSessoes[s.itemId] = s.data;
      }
    }
    final filtrados = itens.where((i) => correspondeBuscaBiblioteca(i, busca,
      autores: autores[i.id] ?? [], topicos: mapaTopicos[i.id] ?? []) &&
      (filtrosTipo.isEmpty || filtrosTipo.contains(i.tipo)) &&
      (filtrosEstado.isEmpty || filtrosEstado.contains(i.status)) &&
      atendeFiltrosOrganizacao(topicosItem: mapaTopicos[i.id] ?? [],
        colecoesItem: colecoesPorItem[i.id] ?? {},
        topicos: filtrosTopicos, colecoes: filtrosColecoes)).toList();
    ordenarBiblioteca(filtrados, ordenacao, autores: autores, ultimasSessoes: ultimasSessoes);
    final ativos = filtrosTipo.length + filtrosEstado.length + filtrosTopicos.length + filtrosColecoes.length;
    final tema = Theme.of(context);
    return LayoutBuilder(builder: (context, limites) {
    final lado = limites.maxWidth >= 860 && MediaQuery.textScalerOf(context).scale(14) <= 18.2;
    final painel = Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 6, 16, 0), child: TextField(
        controller: buscaController,
        decoration: InputDecoration(prefixIcon: const Icon(Icons.search, size: 21),
          hintText: 'Título, autor, DOI, ISBN…',
          suffixIcon: busca.isEmpty ? null : IconButton(tooltip: 'Limpar busca',
            icon: const Icon(Icons.close, size: 19), onPressed: () {
              buscaController.clear();
              setState(() => busca = '');
            })),
        onChanged: (v) => setState(() => busca = normalizarBuscaBiblioteca(v)),
      )),
      Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 4), child: Row(children: [
        Expanded(child: Text(dados.isLoading ? '' : '${filtrados.length} ${filtrados.length == 1 ? 'item' : 'itens'}',
          style: tema.textTheme.labelLarge?.copyWith(color: tema.colorScheme.onSurfaceVariant),
          overflow: TextOverflow.ellipsis)),
        IconButton.filledTonal(tooltip: ativos == 0 ? 'Filtros' : ativos == 1 ? '1 filtro ativo' : '$ativos filtros ativos',
          onPressed: _abrirFiltros, icon: Badge(isLabelVisible: ativos > 0,
            label: Text('$ativos'), child: const Icon(Icons.tune_rounded, size: 22))),
        PopupMenuButton<OrdenacaoBiblioteca>(
          tooltip: 'Ordenar biblioteca',
          icon: Icon(Icons.sort_rounded, color: ordenacao == OrdenacaoBiblioteca.atualizados
            ? tema.colorScheme.onSurfaceVariant : tema.colorScheme.primary),
          onSelected: (valor) => setState(() => ordenacao = valor),
          itemBuilder: (_) => [
            for (final o in OrdenacaoBiblioteca.values)
              CheckedPopupMenuItem(value: o, checked: o == ordenacao, child: Text(o.rotulo)),
          ]),
        SeletorVisaoBiblioteca(visao: visao, onMudar: _mudarVisao),
      ])),
      if ((busca.isNotEmpty || ordenacao == OrdenacaoBiblioteca.autor) && estadoAutores.isLoading ||
          estadoSessoes?.isLoading == true) const LinearProgressIndicator(),
      if ((busca.isNotEmpty || ordenacao == OrdenacaoBiblioteca.autor) && estadoAutores.hasError ||
          estadoSessoes?.hasError == true)
        const Padding(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Text('Alguns dados de busca ou ordenação estão indisponíveis.')),
      if (ativos > 0) Align(alignment: Alignment.centerLeft,
        child: SingleChildScrollView(scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
        child: Row(children: [
          for (final t in TipoItem.values.where((t) => filtrosTipo.contains(t.name)))
            Padding(padding: const EdgeInsets.only(right: 6), child: InputChip(
              label: Text(t.rotulo), deleteButtonTooltipMessage: 'Remover filtro ${t.rotulo}',
              onDeleted: () => setState(() => filtrosTipo.remove(t.name)))),
          for (final s in StatusItem.values.where((s) => filtrosEstado.contains(s.codigo)))
            Padding(padding: const EdgeInsets.only(right: 6), child: InputChip(
              label: Text(s.rotulo), deleteButtonTooltipMessage: 'Remover filtro ${s.rotulo}',
              onDeleted: () => setState(() => filtrosEstado.remove(s.codigo)))),
          for (final t in filtrosTopicos)
            Padding(padding: const EdgeInsets.only(right: 6), child: InputChip(
              label: Text(t), deleteButtonTooltipMessage: 'Remover tópico $t',
              onDeleted: () => setState(() => filtrosTopicos.remove(t)))),
          for (final c in filtrosColecoes)
            Padding(padding: const EdgeInsets.only(right: 6), child: InputChip(
              label: Text(nomesColecoes[c] ?? 'Coleção removida'),
              deleteButtonTooltipMessage: 'Remover filtro de coleção',
              onDeleted: () => setState(() => filtrosColecoes.remove(c)))),
        ]))),
    Expanded(child: dados.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erro ao carregar: $e')),
      data: (itens) {
        final lista = filtrados;
        if (lista.isEmpty) {
          return Center(child: Padding(padding: const EdgeInsets.all(24),
            child: EstadoVazio(icone: Icons.local_library_outlined,
              titulo: itens.isEmpty ? 'Biblioteca vazia' : 'Nenhum item encontrado',
              mensagem: itens.isEmpty && !widget.arquivados
                ? 'Adicione seu primeiro livro, artigo, prática ou curso para registrar sessões e acompanhar o progresso.'
                : 'Tente alterar os filtros ou a busca.',
              acao: itens.isEmpty && !widget.arquivados
                ? Column(mainAxisSize: MainAxisSize.min, children: [
                    FilledButton(onPressed: () => abrirEditor(context), child: const Text('Novo item')),
                    TextButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => const PortabilidadeScreen(somenteBibliografia: true))),
                      icon: const Icon(Icons.upload_file), label: const Text('Importar bibliografia')),
                  ])
                : (ativos > 0 || busca.isNotEmpty)
                  ? FilledButton(onPressed: _limparBuscaEFiltros, child: const Text('Limpar busca e filtros'))
                  : null)));
        }
        void abrir(String id) {
          if (lado) { setState(() => itemSelecionado = id); }
          else { abrirDetalhe(context, id); }
        }
        return switch(visao) {
          VisaoBiblioteca.lista => ListaBiblioteca(itens:lista,onAbrir:abrir,autores:autores,selecionado: lado ? itemSelecionado : null),
          VisaoBiblioteca.estante => EstanteBiblioteca(itens:lista,onAbrir:abrir,selecionado: lado ? itemSelecionado : null),
        };
      },
    )),
  ]);
    return Row(children: [
      Expanded(key: const ValueKey('lista-biblioteca'), flex: 4, child: painel),
      if (lado) const VerticalDivider(width: 1),
      if (lado) Expanded(flex: 6, child: itemSelecionado == null
        ? const Center(child: Text('Selecione um item para ver os detalhes.'))
        : DetalheItem(key: ValueKey(itemSelecionado), id: itemSelecionado!,
          onFechar: () => setState(() => itemSelecionado = null))),
    ]);
    });
  }
}

class EditorItem extends ConsumerStatefulWidget {
  const EditorItem({super.key, this.item, this.novaProducao = false, this.tituloInicial='', this.urlInicial='', this.doiInicial='', this.isbnInicial='', this.notasIniciais='', this.escolherTipoInicial=false});
  final ItemLocal? item;
  final bool novaProducao;
  final String tituloInicial,urlInicial,doiInicial,isbnInicial,notasIniciais;
  final bool escolherTipoInicial;
  @override
  ConsumerState<EditorItem> createState() => _EditorItemState();
}

class _EditorItemState extends ConsumerState<EditorItem> {
  final form = GlobalKey<FormState>();
  late final TextEditingController titulo, notas, doi, isbn, url, posicao, total;
  final novoTopico = TextEditingController();
  List<String> topicos = [], topicosIniciais = [];
  bool carregandoTopicos = false, topicosIndisponiveis = false;
  late TipoItem tipo;
  late bool tipoEscolhido;
  int? metaSemanal;
  late StatusItem status;
  late String medida;
  bool salvando = false;
  bool consultando = false;
  DadosBibliograficos? bibliografia;
  Map<String,dynamic> metadadosManuais = {};
  Uint8List? capaConsultada;
  String? identificadorConsultado;
  bool consultaIsbn = false;
  late bool novaProducao;
  static const medidas = {'': 'Conforme o tipo', 'percentual': 'Porcentagem',
    'posicoes': 'Posições Kindle', 'paginas': 'Páginas', 'capitulos': 'Capítulos',
    'aulas': 'Aulas', 'minutos': 'Minutos', 'secoes': 'Seções', 'unidades': 'Unidades'};
  @override
  void initState() {
    super.initState();
    final i = widget.item;
    novaProducao = widget.novaProducao;
    titulo = TextEditingController(text: i?.titulo??widget.tituloInicial);
    notas = TextEditingController(text: i?.notas??widget.notasIniciais);
    doi = TextEditingController(text: i?.doi ?? widget.doiInicial);
    isbn = TextEditingController(text: i?.isbn??widget.isbnInicial);
    url = TextEditingController(text: i?.url??widget.urlInicial);
    posicao = TextEditingController(text: i?.posicao?.toString());
    total = TextEditingController(text: i?.total?.toString());
    tipo = i == null ? (widget.doiInicial.isNotEmpty ? TipoItem.artigo : widget.isbnInicial.isNotEmpty || widget.urlInicial.isEmpty?TipoItem.livro:TipoItem.outro) : TipoItem.values.byName(i.tipo);
    tipoEscolhido = i != null || (!widget.escolherTipoInicial && (widget.doiInicial.isNotEmpty || widget.isbnInicial.isNotEmpty || widget.urlInicial.isNotEmpty || widget.tituloInicial.isNotEmpty));
    metaSemanal = i?.metaSemanal;
    status = i == null ? StatusItem.queroEstudar : StatusItem.fromCode(i.status);
    medida = i?.medida ?? medidaSugerida(tipo);
    if (i != null) {
      carregandoTopicos = true;
      unawaited(_carregarTopicos(i.id));
    }
  }

  Future<void> _carregarTopicos(String id) async {
    try {
      final dados = await ref.read(bibliotecaProvider).topicosDoItem(id);
      if (!mounted) return;
      setState(() { topicos = [...dados]; topicosIniciais = [...dados]; });
    } catch (_) {
      if (mounted) setState(() => topicosIndisponiveis = true);
    } finally {
      if (mounted) setState(() => carregandoTopicos = false);
    }
  }

  void _adicionarTopico(String nome) {
    try {
      final tags = normalizarTopicosItens([...topicos, nome]);
      setState(() { topicos = tags; novoTopico.clear(); });
    } on FormatException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  void dispose() {
    for (final c in [titulo, notas, doi, isbn, url, posicao, total, novoTopico]) { c.dispose(); }
    super.dispose();
  }

  bool temAlteracao(){
    if (bibliografia != null || metadadosManuais.isNotEmpty || novoTopico.text.trim().isNotEmpty ||
        topicos.join('\n') != topicosIniciais.join('\n')) {
      return true;
    }
    final i=widget.item;
    if(i==null) {
      return metaSemanal != null || status != StatusItem.queroEstudar ||
        novaProducao != widget.novaProducao || [titulo,notas,doi,isbn,url,posicao,total].any((c)=>c.text.trim().isNotEmpty);
    }
    return titulo.text!=i.titulo||notas.text!=i.notas||
      doi.text!=(i.doi??'')||isbn.text!=(i.isbn??'')||url.text!=i.url||
      posicao.text!=(i.posicao?.toString()??'')||total.text!=(i.total?.toString()??'')||
      tipo.name!=i.tipo||status!=StatusItem.fromCode(i.status)||medida!=i.medida||metaSemanal!=i.metaSemanal;
  }

  Future<void> lerIsbn() async {
    final codigo = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const LeitorIsbn()));
    if (codigo == null || !mounted) return;
    setState(() => isbn.text = codigo);
  }

  Future<void> consultar(bool porIsbn) async {
    if (consultando || salvando) return;
    final campo = porIsbn ? isbn : doi;
    setState(() => consultando = true);
    try {
      final codigo = porIsbn ? normalizarIsbn(campo.text) : normalizarDoi(campo.text);
      if (codigo == null) throw const FormatException('Informe o identificador antes de buscar.');
      final servico = ConsultaBibliografica();
      final dados = porIsbn ? await servico.isbn(codigo) : await servico.doi(codigo);
      if (!mounted) return;
      if (dados == null) throw const FormatException('Nenhuma obra encontrada. Você pode cadastrar manualmente.');
      final atual = porIsbn ? normalizarIsbn(campo.text) : normalizarDoi(campo.text);
      if (atual != codigo) return;
      final escolha = await showDialog<int>(context: context, builder: (context) => AlertDialog(
        title: Text(dados.titulo),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Fonte: ${dados.fonte}'),
            if (dados.autores.isNotEmpty) Text(dados.autores.join(', ')),
            if (dados.ano != null) Text('Ano: ${dados.ano}'),
            if (dados.paginas != null) Text('${dados.paginas} páginas'),
            if (dados.referencias != null) Text('${dados.referencias!.length} referências bibliográficas'),
            if (dados.metadados['editora'] is Map) Text('Editora: ${dados.metadados['editora']['nome']}'),
            if (dados.metadados['onde'] is Map) Text('Publicação: ${dados.metadados['onde']['nome']}'),
            const SizedBox(height: 12),
            const Text('Preencher campos vazios. Dados já cadastrados serão preservados. Confira antes de salvar.'),
          ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(context, 1), child: const Text('Usar dados')),
          if (dados.capa != null) FilledButton(onPressed: () => Navigator.pop(context, 2),
            child: const Text('Dados e capa')),
        ]));
      if (!mounted || escolha == null) return;
      setState(() {
        bibliografia = dados;
        identificadorConsultado = codigo;
        consultaIsbn = porIsbn;
        capaConsultada = null;
        if (titulo.text.trim().isEmpty) titulo.text = dados.titulo;
        if (url.text.trim().isEmpty) url.text = dados.url;
        if (widget.item == null && tipo == TipoItem.outro) tipo = dados.tipo;
        if (total.text.trim().isEmpty && posicao.text.trim().isEmpty && dados.paginas != null &&
            (medida.isEmpty || medida == 'paginas')) {
          medida = 'paginas';
          total.text = dados.paginas.toString();
        }
      });
      if (escolha == 2 && dados.capa != null) {
        try {
          final bytes = await servico.baixarCapa(dados.capa!);
          if (!mounted) return;
          if (bytes == null) throw const FormatException('Capa indisponível.');
          setState(() => capaConsultada = bytes);
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Dados preenchidos; não foi possível baixar a capa.')));
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
          e is FormatException ? e.message : 'Não foi possível consultar. Confira a conexão ou cadastre manualmente.')));
      }
    } finally {
      if (mounted) setState(() => consultando = false);
    }
  }

  DadosBibliograficos? _consultaAtual() {
    if (bibliografia == null) return null;
    try {
      final atual = consultaIsbn ? normalizarIsbn(isbn.text) : normalizarDoi(doi.text);
      return atual == identificadorConsultado ? bibliografia : null;
    } on FormatException { return null; }
  }

  Future<void> _editarMetadados() async {
    if (consultando || salvando) return;
    setState(() => consultando = true);
    try {
      final i = widget.item;
      final base = i == null ? <String,dynamic>{} :
        await ref.read(bibliotecaProvider).metadadosDoItem(i.id);
      if (!mounted) return;
      final dados = _consultaAtual();
      final atual = aplicarEdicaoMeta(preencherMetadados({
        ...base,'ano':i?.ano,'grau':i?.grau??'',
      },{...?dados?.metadados,if(dados?.ano != null) 'ano':dados!.ano}),metadadosManuais);
      final patch = await Navigator.of(context).push<Map<String,dynamic>>(MaterialPageRoute(
        builder:(_) => EditorMetadados(tipo:tipo,dados:atual)));
      if (mounted && patch != null) setState(() => metadadosManuais = {...metadadosManuais,...patch});
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content:Text('Não foi possível abrir os detalhes do item.')));
      }
    } finally { if (mounted) setState(() => consultando = false); }
  }

  Future<void> salvar() async {
    if (!tipoEscolhido || consultando || carregandoTopicos) return;
    if (validarNumero(posicao.text) != null || validarNumero(total.text, minimo: 1) != null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Confira os valores de progresso.')));
      return;
    }
    if (!form.currentState!.validate()) return;
    setState(() => salvando = true);
    try {
      final dados = _consultaAtual();
      final id = await ref.read(bibliotecaProvider).salvar(id: widget.item?.id, titulo: titulo.text,
        tipo: tipo, status: status, notas: notas.text, doi: doi.text, isbn: isbn.text,
        url: url.text, posicao: int.tryParse(posicao.text.trim()),
        total: int.tryParse(total.text.trim()), medida: medida,
        producao: widget.item == null ? novaProducao : null,
        metaSemanal: metaSemanal, alterarMetaSemanal: metaSemanal != widget.item?.metaSemanal,
        anoBibliografico: dados?.ano, metadadosBibliograficos: dados?.metadados,
        metadadosManuais:metadadosManuais,
        referenciasCrossref: dados?.referencias,
        topicos: topicosIndisponiveis || (novoTopico.text.trim().isEmpty &&
          topicos.join('\n') == topicosIniciais.join('\n')) ? null :
          normalizarTopicosItens([...topicos, novoTopico.text]));
      if (dados != null && capaConsultada != null) {
        try {
          if (!await CapasLocais.instancia.existe(id)) {
            await CapasLocais.instancia.salvar(id, capaConsultada!);
          }
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Item salvo; não foi possível guardar a capa.')));
          }
        }
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
          e is FormatException ? e.message : 'Não foi possível salvar o item.')));
      }
    } finally {
      if (mounted) setState(() => salvando = false);
    }
  }

  String? validarNumero(String? valor, {int minimo = 0}) {
    final s = valor?.trim() ?? '';
    if (s.isEmpty) return null;
    final n = int.tryParse(s);
    return n == null || n < minimo ? 'Informe um inteiro válido' : null;
  }

  void _escolherTipo(TipoItem novo) {
    setState(() {
      if (posicao.text.isEmpty && total.text.isEmpty &&
          (medida.isEmpty || medida == medidaSugerida(tipo))) {
        medida = medidaSugerida(novo);
      }
      tipo = novo;
      tipoEscolhido = true;
    });
  }

  IconData _iconeTipo(TipoItem t) => switch (t) {
    TipoItem.livro => Icons.menu_book_outlined,
    TipoItem.artigo => Icons.article_outlined,
    TipoItem.pratica => Icons.repeat,
    TipoItem.curso => Icons.school_outlined,
    TipoItem.video => Icons.play_circle_outline,
    TipoItem.capitulo => Icons.book_outlined,
    TipoItem.tese => Icons.description_outlined,
    TipoItem.palestra => Icons.record_voice_over_outlined,
    TipoItem.podcast => Icons.headphones,
    TipoItem.documentacao => Icons.description_outlined,
    TipoItem.repositorio => Icons.code,
    TipoItem.outro => Icons.more_horiz,
  };

  Widget _seletorInicial() {
    final tipos = [TipoItem.livro, TipoItem.artigo, TipoItem.pratica, TipoItem.curso,
      TipoItem.video, TipoItem.capitulo, TipoItem.tese, TipoItem.podcast,
      TipoItem.documentacao, TipoItem.repositorio, TipoItem.palestra, TipoItem.outro];
    return Scaffold(appBar: AppBar(title: Text(widget.novaProducao ? 'Nova produção' : 'Novo item')),
      body: SafeArea(top: false, child: LayoutBuilder(builder: (context, limites) =>
        ListView(padding: margemEditorAdaptativa(context), children: [
          Text('O que você quer adicionar?', style: Theme.of(context).textTheme.headlineSmall),
          if (titulo.text.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8),
            child: Text(titulo.text, maxLines: 3, overflow: TextOverflow.ellipsis)),
          const SizedBox(height: 16),
          GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: limites.maxWidth < 350 ? 2 : limites.maxWidth < 600 ? 3 : 4,
              mainAxisExtent: 114, crossAxisSpacing: 8, mainAxisSpacing: 8),
            itemCount: tipos.length, itemBuilder: (context, n) {
              final t = tipos[n];
              return OutlinedButton(onPressed: () => _escolherTipo(t),
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(8)),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(_iconeTipo(t), size: 28),
                  const SizedBox(height: 6),
                  Flexible(child: Text(t.rotulo, textAlign: TextAlign.center,
                    maxLines: 3, overflow: TextOverflow.ellipsis)),
                ]));
            }),
        ]))));
  }

  Widget _isbn() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    TextFormField(controller: isbn, enabled: !consultando && !salvando,
      decoration: InputDecoration(labelText: 'ISBN', suffixIcon: IconButton(
        tooltip: 'Ler ISBN pela câmera', icon: const Icon(Icons.qr_code_scanner),
        onPressed: consultando || salvando ? null : lerIsbn))),
    OutlinedButton.icon(onPressed: consultando || salvando ? null : () => consultar(true),
      icon: const Icon(Icons.search), label: const Text('Buscar livro')),
  ]);

  Widget _doi() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    TextFormField(controller: doi, enabled: !consultando && !salvando,
      decoration: const InputDecoration(labelText: 'DOI')),
    OutlinedButton.icon(onPressed: consultando || salvando ? null : () => consultar(false),
      icon: const Icon(Icons.search), label: const Text('Buscar DOI')),
  ]);

  @override
  Widget build(BuildContext context) {
    if (!tipoEscolhido) {
      return widget.escolherTipoInicial ? ProtegerRascunho(campos:[titulo,notas],temAlteracao:temAlteracao,
        child:_seletorInicial()) : _seletorInicial();
    }
    return ProtegerRascunho(
    campos:[titulo,notas,doi,isbn,url,posicao,total,novoTopico],temAlteracao:temAlteracao,
    ocupado:salvando||consultando,child:Scaffold(
    appBar: AppBar(title: Text(widget.item == null ? (widget.novaProducao ? 'Nova produção' : 'Novo item') : 'Editar item')),
    bottomNavigationBar: BarraSalvarEditor(rotulo:salvando?'Salvando…':'Salvar',onPressed:salvando||consultando||carregandoTopicos?null:salvar),
    body: SafeArea(top:false,child: Form(key: form, child: ListView(
      padding: margemEditorAdaptativa(context), children: [
        DropdownButtonFormField<TipoItem>(key: ValueKey(tipo), initialValue: tipo,
          decoration: const InputDecoration(labelText: 'Tipo'),
          items: TipoItem.values.map((v) => DropdownMenuItem(value: v, child: Text(v.rotulo))).toList(),
          onChanged: salvando || consultando ? null : (v) {if (v != null) _escolherTipo(v);}),
        const SizedBox(height: 12),
        TextFormField(controller: titulo, decoration: InputDecoration(labelText: rotuloTituloItem(tipo)),
          maxLength: 500, validator: (v) => (v ?? '').trim().isEmpty ? 'Informe o título' : null),
        if (mostraIsbn(tipo) || mostraDoi(tipo)) ...[
          const SizedBox(height: 8),
          if (mostraIsbn(tipo)) _isbn(),
          if (mostraDoi(tipo)) _doi(),
          Text('Consulta online opcional', style: Theme.of(context).textTheme.bodySmall),
        ],
        if (consultando) const LinearProgressIndicator(),
        if (bibliografia != null) Text('Dados de ${bibliografia!.fonte} selecionados'),
        if (tipo != TipoItem.pratica) ...[
          const SizedBox(height: 12),
          TextFormField(controller: url, keyboardType: TextInputType.url,
            decoration: InputDecoration(labelText: rotuloLinkItem(tipo))),
        ],
        if (tipo == TipoItem.pratica)
          ExpansionTile(tilePadding: EdgeInsets.zero, initiallyExpanded: url.text.isNotEmpty,
            title: const Text('Link opcional'),
            children: [TextFormField(controller: url, keyboardType: TextInputType.url,
              decoration: InputDecoration(labelText: rotuloLinkItem(tipo)))]),
        if ((!mostraIsbn(tipo) && isbn.text.isNotEmpty) ||
            (!mostraDoi(tipo) && doi.text.isNotEmpty) || tipo == TipoItem.livro || tipo == TipoItem.artigo)
          ExpansionTile(tilePadding: EdgeInsets.zero, title: const Text('Outros identificadores'),
            children: [
              if (!mostraIsbn(tipo) && (isbn.text.isNotEmpty || tipo == TipoItem.artigo)) _isbn(),
              if (!mostraDoi(tipo) && (doi.text.isNotEmpty || tipo == TipoItem.livro)) _doi(),
            ]),
        const SizedBox(height: 8),
        ListTile(contentPadding:EdgeInsets.zero,
          leading:const Icon(Icons.description_outlined),
          title:Text(rotuloDetalhesItem(tipo)),
          subtitle:metadadosManuais.isNotEmpty?const Text('Alterações para salvar'):null,
          trailing:const Icon(Icons.chevron_right),
          onTap:consultando||salvando?null:_editarMetadados),
        const SizedBox(height: 12),
        DropdownButtonFormField<StatusItem>(initialValue: status,
          decoration: const InputDecoration(labelText: 'Status'),
          items: StatusItem.values.map((v) => DropdownMenuItem(value: v, child: Text(v.rotulo))).toList(),
          onChanged: (v) => setState(() => status = v ?? status)),
        if (tipo == TipoItem.pratica || metaSemanal != null) ...[
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(initialValue: metaSemanal ?? 0,
            decoration: const InputDecoration(labelText: 'Meta semanal (opcional)'),
            items: [const DropdownMenuItem(value: 0, child: Text('Sem meta')),
              for (var n = 1; n <= 7; n++) DropdownMenuItem(value: n, child: Text(n == 1 ? '1 dia por semana' : '$n dias por semana'))],
            onChanged: salvando ? null : (v) => setState(() => metaSemanal = v == 0 ? null : v)),
        ],
        if (widget.item == null) SwitchListTile(contentPadding: EdgeInsets.zero,
          title: const Text('Minha produção'), value: novaProducao,
          onChanged: (v) => setState(() => novaProducao = v)),
        const SizedBox(height: 18),
        ExpansionTile(tilePadding: EdgeInsets.zero, maintainState: true,
          title: const Text('Tópicos (opcional)'),
          subtitle: topicos.isEmpty ? null : Text('${topicos.length} selecionados'),
          children: [
        if (carregandoTopicos) const LinearProgressIndicator()
        else if (topicosIndisponiveis) const Text('Não foi possível carregar os tópicos; serão preservados.')
        else ...[
          Wrap(spacing: 6, runSpacing: 3, children: [
            for (final t in topicos) InputChip(label: Text(t),
              deleteButtonTooltipMessage: 'Remover tópico $t',
              onDeleted: salvando ? null : () => setState(() => topicos.remove(t))),
          ]),
          TextField(controller: novoTopico, maxLength: 80, enabled: !salvando,
            onSubmitted: _adicionarTopico,
            decoration: InputDecoration(labelText: 'Adicionar tópico',
              suffixIcon: IconButton(tooltip: 'Adicionar tópico', icon: const Icon(Icons.add),
                onPressed: salvando ? null : () => _adicionarTopico(novoTopico.text)))),
          if (ref.watch(topicosItensProvider).value != null)
            Wrap(spacing: 6, runSpacing: 3, children: [
              for (final t in (ref.watch(topicosItensProvider).value!.values.expand((v) => v)
                    .where((t) => !topicos.contains(t)).toSet().toList()..sort()).take(10))
                ActionChip(label: Text(t), onPressed: salvando ? null : () => _adicionarTopico(t)),
            ]),
        ],
          ]),
        const SizedBox(height: 18),
        ExpansionTile(key: ValueKey('progresso-${tipo.name}'), tilePadding: EdgeInsets.zero,
          maintainState: true, initiallyExpanded: posicao.text.isNotEmpty || total.text.isNotEmpty,
          title: const Text('Acompanhar progresso (opcional)'), children: [
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(key: ValueKey(medida), initialValue: medida,
          decoration: const InputDecoration(labelText: 'Medida'),
          items: medidas.entries.map((v) => DropdownMenuItem(value: v.key, child: Text(v.value))).toList(),
          onChanged: (v) => setState(() { medida = v ?? ''; if (medida == 'percentual') total.text = '100'; })),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: TextFormField(controller: posicao, keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Onde parei'), validator: validarNumero)),
          const SizedBox(width: 12),
          Expanded(child: TextFormField(controller: total, keyboardType: TextInputType.number,
            enabled: medida != 'percentual', decoration: InputDecoration(labelText: rotuloTotal(medida)),
            validator: (v) => validarNumero(v, minimo: 1))),
        ]),
        ]),
        const SizedBox(height: 8),
        ExpansionTile(tilePadding: EdgeInsets.zero, maintainState: true,
          initiallyExpanded: notas.text.isNotEmpty, title: const Text('Anotações do item (opcional)'),
          children: [TextFormField(controller: notas, minLines: 4, maxLines: 10,
            decoration: const InputDecoration(labelText: 'Anotações', alignLabelWithHint: true))]),

      ],
    ))),
  ));
  }
}

class DetalheItem extends ConsumerWidget {
  const DetalheItem({super.key, required this.id, this.onFechar});
  final String id;
  final VoidCallback? onFechar;
  void fechar(BuildContext context) {
    if (onFechar != null) { onFechar!(); } else { Navigator.pop(context); }
  }
  AppBar barra(BuildContext context) => AppBar(primary: onFechar == null,
    automaticallyImplyLeading: onFechar == null,
    leading: onFechar == null ? null : IconButton(tooltip: 'Fechar detalhes',
      icon: const Icon(Icons.close), onPressed: () => fechar(context)));
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref.watch(itemProvider(id)).when(
    loading: () => Scaffold(appBar: barra(context), body: const Center(child: CircularProgressIndicator())),
    error: (e, _) => Scaffold(appBar: barra(context), body: const Center(child: Text('Erro ao abrir item.'))),
    data: (i) {
      if (i == null) return Scaffold(appBar: barra(context), body: const Center(child: Text('Item não encontrado.')));
      final frac = ProgressoItem(posicao: i.posicao, total: i.total).fracao;
      final topicos = ref.watch(topicosItensProvider).value?[id] ?? const <String>[];
      return DefaultTabController(length: 3, child: Scaffold(appBar: AppBar(
        primary: onFechar == null, automaticallyImplyLeading: onFechar == null,
        leading: onFechar == null ? null : IconButton(tooltip: 'Fechar detalhes',
          icon: const Icon(Icons.close), onPressed: () => fechar(context)),
        title: const Text('Item'),
        bottom: const TabBar(isScrollable: true, tabAlignment: TabAlignment.start, tabs: [
          Tab(text: 'Resumo'), Tab(text: 'Histórico'), Tab(text: 'Referências'),
        ]), actions: [
        IconButton(icon: const Icon(Icons.edit_outlined), tooltip: 'Editar', onPressed: () => abrirEditor(context, i)),
        IconButton(icon: Icon(i.arquivado ? Icons.unarchive_outlined : Icons.archive_outlined),
          tooltip: i.arquivado ? 'Desarquivar' : 'Arquivar',
          onPressed: () async {
            await ref.read(bibliotecaProvider).arquivar(id, !i.arquivado);
            if (context.mounted) fechar(context);
          }),
        if (i.id != idPraticaRevisao) PopupMenuButton<String>(tooltip:'Mais opções',
          itemBuilder:(_)=>const [PopupMenuItem(value:'excluir',child:Text('Excluir item'))],
          onSelected:(_)async{
            final repo=ref.read(bibliotecaProvider);
            final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
              title:const Text('Excluir item definitivamente?'),
              content:const Text('Serão apagados o item, suas sessões e seus vínculos. Cartões e anotações permanecem no Caderno, sem o vínculo com este item. Para guardar o histórico, prefira arquivar.'),
              actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancelar')),
                FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Excluir'))]));
            if(ok!=true||!context.mounted) return;
            try{
              await repo.excluir(id);
              try{await CapasLocais.instancia.remover(id);}catch(_){ /* A exclusão do banco já foi concluída. */ }
              if(context.mounted) fechar(context);
            }catch(e){
              if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e is FormatException?e.message:'Não foi possível excluir o item.')));
            }
          }),
      ]),
      body: SafeArea(top: false, child: Column(children: [
        if (onFechar == null) const FaixaCronometro(),
        Expanded(child: TabBarView(children: [
          Builder(builder: (abaContext) => ListView(
            key: PageStorageKey('resumo-$id'), padding: margemEditor, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CapaItem(tipo: i.tipo, largura: 66, titulo: i.titulo, id: i.id),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(i.titulo, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 6),
                Text('${TipoItem.values.byName(i.tipo).rotulo}${i.ano == null ? '' : ' · ${i.ano}'}',
                  style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 6),
                SeloCotidia(texto: StatusItem.fromCode(i.status).rotulo,
                  cor: corEstadoCotidia(context, StatusItem.fromCode(i.status))),
              ])),
            ]),
            if (frac != null) ...[
              const SizedBox(height: 12),
              Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text('${(frac * 100).round()}%', style: Theme.of(context).textTheme.headlineMedium)),
                    Flexible(child: Text('${i.posicao ?? 0} de ${i.total}${i.medida.isEmpty ? '' : ' ${i.medida == 'secoes' ? 'seções' : i.medida == 'paginas' ? 'páginas' : i.medida == 'capitulos' ? 'capítulos' : i.medida == 'percentual' ? '%' : i.medida}'}',
                      style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.end)),
                  ]),
                  const SizedBox(height: 10), LinearProgressIndicator(value: frac),
                ]))),
            ],
            const SizedBox(height: 16),
            if (i.id != idPraticaRevisao) BotoesCronometro(item: i),
            if (i.id != idPraticaRevisao)
              OutlinedButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => RegistrarSessao(itemId: id))), icon: const Icon(Icons.add),
                label: const Text('Registrar sessão')),
            OutlinedButton.icon(onPressed: () => abrirCaderno(context, id),
              icon: const Icon(Icons.menu_book_outlined), label: const Text('Caderno e cartões')),
            AbrirLinkItem(url: i.url),
            const SizedBox(height: 12),
            _ResumoTempoItem(itemId: id,
              onAbrir: () => DefaultTabController.of(abaContext).animateTo(1)),
            const SizedBox(height: 12),
            _ResumoDadosBibliograficos(item: i),
            if (i.producao) ControleProducao(item: i),
            ExpansionTile(
              key: PageStorageKey('organizacao-$id'),
              tilePadding: EdgeInsets.zero,
              title: const Text('Organização'),
              leading: const Icon(Icons.folder_outlined),
              childrenPadding: const EdgeInsets.only(bottom: 8),
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (topicos.isNotEmpty)
                  Padding(padding: const EdgeInsets.only(bottom: 8), child: Wrap(spacing: 6, runSpacing: 3,
                    children: [for (final t in topicos)
                      Chip(label: Text(t))])),
                if (!i.arquivado) OutlinedButton.icon(onPressed: () => adicionarItemAColecao(context, ref, id),
                  icon: const Icon(Icons.create_new_folder_outlined), label: const Text('Adicionar à coleção')),
                OutlinedButton.icon(onPressed: () => abrirEditorCapa(context, id: i.id, tipo: i.tipo, titulo: i.titulo),
                  icon: const Icon(Icons.image_outlined), label: const Text('Alterar capa')),
                if (!i.producao) ControleProducao(item: i),
              ]),
            ExpansionTile(
              key: PageStorageKey('habitos-prazos-$id'),
              tilePadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined),
              title: const Text('Hábitos e prazos'),
              subtitle: (i.metaSemanal == null && i.terminarAte == null) ? null : Text([
                if (i.metaSemanal != null) '${i.metaSemanal} dias por semana',
                if (i.terminarAte != null) 'Prazo: ${i.terminarAte!.split('-').reversed.join('/')}',
              ].join(' · ')),
              children: [MetaHabitoItem(item: i), PrazoItem(item: i)],
            ),
            if (i.notas.isNotEmpty) ExpansionTile(
              key: PageStorageKey('notas-$id'),
              tilePadding: EdgeInsets.zero,
              leading: const Icon(Icons.notes_outlined),
              title: const Text('Anotações do item'),
              children: [Align(alignment: Alignment.centerLeft, child: SelectableText(i.notas))],
            ),
          ])),
          ListView(key: PageStorageKey('historico-$id'), padding: margemEditor, children: [
            Text(i.titulo, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            ResumoSessoesItem(itemId: id),
            const SizedBox(height: 16),
            ExpansionTile(
              key: PageStorageKey('constancia-$id'),
              tilePadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_month_outlined),
              title: const Text('Constância'),
              children: [CalendarioConstancia(itemId: id, dias: 183)],
            ),
          ]),
          ListView(key: PageStorageKey('referencias-$id'), padding: margemEditor, children: [
            Text(i.titulo, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            ResumoReferencias(item: i, onAbrir: (id) => abrirDetalhe(context, id),
              onAdicionar: (r) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) =>
                EditorItem(doiInicial: r.doi ?? '', tituloInicial: r.titulo)))),
            if (i.id != idPraticaRevisao) ResumoConsultas(itemId: id, onAbrir: (id) => abrirDetalhe(context, id)),
            if (i.id == idPraticaRevisao)
              const Text('As revisões de cartões são registradas no Caderno.'),
          ]),
        ])),
      ]))));
    },
  );
}

class _ResumoTempoItem extends ConsumerWidget {
  const _ResumoTempoItem({required this.itemId, required this.onAbrir});
  final String itemId;
  final VoidCallback onAbrir;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref.watch(sessoesProvider(itemId)).when(
    loading: () => const LinearProgressIndicator(),
    error: (_, _) => const Text('Não foi possível carregar sessões.'),
    data: (sessoes) {
      final lista = filtrarHistorico(sessoes);
      final total = lista.fold(0, (n, s) => n + s.minutos);
      return Card(child: ListTile(
        leading: const Icon(Icons.history),
        title: Text('${lista.length} ${lista.length == 1 ? 'sessão' : 'sessões'} · ${duracaoHistorico(total)}'),
        subtitle: Text(lista.isEmpty ? 'Nenhuma sessão registrada' :
          'Última sessão: ${lista.first.data.split('-').reversed.join('/')}'),
        trailing: const Icon(Icons.chevron_right),
        onTap: onAbrir,
      ));
    },
  );
}

final _metadadosItemProvider = StreamProvider.autoDispose.family<Map<String,dynamic>,String>((ref,id) =>
  ref.watch(bibliotecaProvider).observarMetadados(id));

class _ResumoDadosBibliograficos extends ConsumerWidget {
  const _ResumoDadosBibliograficos({required this.item});
  final ItemLocal item;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dados = ref.watch(_metadadosItemProvider(item.id)).value;
    if(dados == null) return const SizedBox.shrink();
    final autores = autoresMeta(dados['autores']).map(nomeAutor).where((n)=>n.isNotEmpty).join(', ');
    final linhas = [
      if(autores.isNotEmpty) autores,
      if(nomeVeiculo(dados['onde']).isNotEmpty) nomeVeiculo(dados['onde']),
      if(nomeVeiculo(dados['editora']).isNotEmpty) 'Editora: ${nomeVeiculo(dados['editora'])}',
      if(textoMeta(dados['titulo_obra']).isNotEmpty) 'Obra: ${dados['titulo_obra']}',
      if(item.grau.isNotEmpty) 'Grau: ${item.grau}',
      for(final e in const {'volume':'Volume','numero':'Número','paginas':'Páginas','edicao':'Edição','paginas_total':'Total de páginas'}.entries)
        if(textoMeta(dados[e.key]).isNotEmpty) '${e.value}: ${dados[e.key]}',
    ];
    if(linhas.isEmpty) return const SizedBox.shrink();
    return ExpansionTile(tilePadding:EdgeInsets.zero,title:const Text('Dados bibliográficos'),
      subtitle:autores.isEmpty?null:Text(autores,maxLines:2,overflow:TextOverflow.ellipsis),
      children:[Align(alignment:Alignment.centerLeft,child:SelectableText(linhas.join('\n')))]);
  }
}

/// O detalhe é um resumo: a tela dedicada mantém acesso a todas as sessões.
class ResumoSessoesItem extends ConsumerWidget {
  const ResumoSessoesItem({super.key, required this.itemId});
  final String itemId;
  static const limite = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Sessões de estudo', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      ref.watch(sessoesProvider(itemId)).when(
        loading: () => const LinearProgressIndicator(),
        error: (_, _) => const Text('Erro ao carregar sessões.'),
        data: (sessoes) {
          if (sessoes.isEmpty) return const Text('Nenhuma sessão registrada.');
          final lista = filtrarHistorico(sessoes);
          final total = lista.fold(0, (n, s) => n + s.minutos);
          return Card(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 8), child: Text(
              '${lista.length} ${lista.length == 1 ? 'sessão' : 'sessões'} · ${duracaoHistorico(total)}',
              style: Theme.of(context).textTheme.bodyMedium)),
            for (final s in lista.take(limite))
              ListTile(
                visualDensity: VisualDensity.compact,
                title: Text('${s.data.split('-').reversed.join('/')} · ${duracaoHistorico(s.minutos)}'),
                subtitle: s.nota.isEmpty ? null : Text(s.nota, maxLines: 2, overflow: TextOverflow.ellipsis),
                trailing: const Icon(Icons.edit_outlined, size: 18),
                onTap: () => abrirSessao(context, s)),
            if (lista.length > limite)
              Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(
                'Últimas $limite sessões de ${lista.length}',
                style: Theme.of(context).textTheme.bodySmall)),
            Padding(padding: const EdgeInsets.all(8), child: TextButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => HistoricoSessoesScreen(itemId: itemId))),
              icon: const Icon(Icons.history), label: const Text('Ver histórico completo'))),
          ]));
        },
      ),
    ]);
}

void abrirSessao(BuildContext context,SessaoLocal sessao)=>Navigator.of(context).push(MaterialPageRoute<void>(
  builder:(_)=>RegistrarSessao(itemId:sessao.itemId,sessao:sessao)));

class RegistrarSessao extends ConsumerStatefulWidget {
  const RegistrarSessao({super.key, required this.itemId,this.sessao});
  final String itemId;
  final SessaoLocal? sessao;
  @override
  ConsumerState<RegistrarSessao> createState() => _RegistrarSessaoState();
}

class _RegistrarSessaoState extends ConsumerState<RegistrarSessao> {
  late final TextEditingController minutos,nota,posicao;
  late DateTime dia;
  bool salvando = false;
  @override
  void initState(){
    super.initState();
    final s=widget.sessao;
    minutos=TextEditingController(text:s?.minutos.toString()??'25');
    nota=TextEditingController(text:s?.nota);
    posicao=TextEditingController(text:s?.posicao?.toString());
    dia=DateTime.tryParse(s?.data??'')??DateTime.now();
    dataInicial=dataCivil(dia);
  }
  @override
  void dispose() { minutos.dispose(); nota.dispose(); posicao.dispose(); super.dispose(); }

  bool temAlteracao() {
    final s=widget.sessao;
    return minutos.text!=(s?.minutos.toString()??'25')||
      nota.text!=(s?.nota??'')||posicao.text!=(s?.posicao?.toString()??'')||
      dataCivil(dia)!=(s?.data??dataInicial);
  }
  late final String dataInicial;

  Future<void> salvar() async {
    final min = int.tryParse(minutos.text.trim());
    final pos = int.tryParse(posicao.text.trim());
    if (min == null || (posicao.text.trim().isNotEmpty && pos == null)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Informe inteiros válidos.')));
      return;
    }
    setState(() => salvando = true);
    try {
      final repo=ref.read(estudoProvider);
      if(widget.sessao==null){
        await repo.registrar(widget.itemId,minutos:min,data:dia,nota:nota.text,posicao:pos);
      }else{
        await repo.editar(widget.sessao!.id,minutos:min,data:dia,nota:nota.text,posicao:pos);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(e is FormatException ? e.message : 'Não foi possível registrar.')));
      }
    } finally {
      if (mounted) setState(() => salvando = false);
    }
  }
  Future<void> excluir()async{
    final repo=ref.read(estudoProvider);
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Excluir sessão?'),content:const Text('O tempo será retirado das estatísticas. O progresso atual do item não será alterado.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancelar')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Excluir'))]));
    if(ok!=true||!mounted) return;
    setState(()=>salvando=true);
    try{await repo.remover(widget.sessao!.id);if(mounted) Navigator.pop(context);}catch(e){
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e is FormatException?e.message:'Não foi possível excluir.')));
    }finally{if(mounted)setState(()=>salvando=false);}
  }
  @override
  Widget build(BuildContext context) => ProtegerRascunho(campos:[minutos,nota,posicao],
    temAlteracao:temAlteracao,ocupado:salvando,child:Scaffold(appBar: AppBar(title: Text(widget.sessao==null?'Registrar sessão':'Editar sessão'),actions:[
      if(widget.sessao!=null) PopupMenuButton<String>(tooltip:'Mais opções',enabled:!salvando,
        itemBuilder:(_)=>[PopupMenuItem(value:'excluir',child:Text('Excluir sessão',
          style:TextStyle(color:Theme.of(context).colorScheme.error)))],onSelected:(_)=>excluir()),
    ]),bottomNavigationBar:BarraSalvarEditor(rotulo:'Salvar sessão',onPressed:salvando?null:salvar),
    body: SafeArea(top:false,child:ListView(padding: margemEditorAdaptativa(context), children: [
      ListTile(contentPadding: EdgeInsets.zero, title: const Text('Data'),
        subtitle: Text(dataCivil(dia).split('-').reversed.join('/')),
        trailing: const Icon(Icons.calendar_today_outlined),
        onTap: () async {
          final escolhido = await showDatePicker(context: context, initialDate: dia,
            firstDate: DateTime(2000), lastDate: DateTime.now());
          if (escolhido != null && mounted) setState(() => dia = escolhido);
        }),
      const SizedBox(height: 12),
      TextField(controller: minutos, keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Minutos estudados')),
      const SizedBox(height: 12),
      TextField(controller: posicao, keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Onde parei (opcional)')),
      const SizedBox(height: 12),
      TextField(controller: nota, minLines: 3, maxLines: 8, maxLength: 2000,
        decoration: const InputDecoration(labelText: 'Nota da sessão')),
      const SizedBox(height: 20),
      if(widget.sessao!=null) const Padding(padding:EdgeInsets.only(bottom:12),child:Text('Editar o histórico não altera o progresso atual do item.')),
    ]))));
}

class HistoricoSessoesScreen extends ConsumerStatefulWidget{
  const HistoricoSessoesScreen({super.key,this.dia,this.itemId});
  final String? dia, itemId;
  @override
  ConsumerState<HistoricoSessoesScreen> createState()=>_HistoricoSessoesScreenState();
}

class _HistoricoSessoesScreenState extends ConsumerState<HistoricoSessoesScreen>{
  static const tamanhoPagina=40;
  int limite=tamanhoPagina;
  String mes='',item='';
  final _scroll=ScrollController();

  @override
  void dispose(){_scroll.dispose();super.dispose();}

  @override
  Widget build(BuildContext context){
    final ativos=ref.watch(itensProvider(false)).value??[];
    final arquivados=ref.watch(itensProvider(true)).value??[];
    final titulos={for(final i in [...ativos,...arquivados])i.id:i.titulo};
    final dia=widget.dia;
    final itemFixo=widget.itemId;
    final dados= itemFixo == null ? ref.watch(todasSessoesProvider) : ref.watch(sessoesProvider(itemFixo));
    return Scaffold(appBar:AppBar(title:Text(itemFixo!=null?'Histórico do item':dia==null?'Histórico de sessões':dia.split('-').reversed.join('/'))),
      body:SafeArea(top:false,child:Column(children:[
        const FaixaCronometro(),
        Expanded(child:dados.when(
          loading:()=>const Center(child:CircularProgressIndicator()),
          error:(_,_)=>const Center(child:Text('Não foi possível carregar as sessões.')),
          data:(sessoes){
            final meses=sessoes.map(mesDaSessao).toSet().toList()..sort((a,b)=>b.compareTo(a));
            final ids=sessoes.map((s)=>s.itemId).toSet().toList()..sort((a,b)=>
              (titulos[a]??a).toLowerCase().compareTo((titulos[b]??b).toLowerCase()));
            final selecionadoMes=meses.contains(mes)?mes:'';
            final selecionadoItem=itemFixo??(ids.contains(item)?item:'');
            final lista=filtrarHistorico(sessoes,dia:dia,mes:selecionadoMes,item:selecionadoItem);
            final totais=<String,int>{};
            for(final s in lista){
              totais.update(mesDaSessao(s),(n)=>n+s.minutos,ifAbsent:()=>s.minutos);
            }
            // A lista de linhas só cresce quando o usuário solicita mais sessões.
            final linhas=<Object>[];
            String? anterior;
            for(final s in lista.take(limite)){
              final m=mesDaSessao(s);
              if(dia==null&&m!=anterior){linhas.add(m);anterior=m;}
              linhas.add(s);
            }
            final temMais=lista.length>limite;
            return ListView.builder(controller:_scroll,padding:const EdgeInsets.fromLTRB(16,12,16,24),
              itemCount:linhas.length+2,
              itemBuilder:(context,n){
                if(n==0){
                  return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                  if(itemFixo!=null) Padding(padding:const EdgeInsets.only(bottom:12),
                    child:Text(titulos[itemFixo]??'Item',style:Theme.of(context).textTheme.titleLarge)),
                  if(dia==null)...[
                    DropdownButtonFormField<String>(
                      key:ValueKey('mes:$selecionadoMes'),initialValue:selecionadoMes,isExpanded:true,
                      decoration:const InputDecoration(labelText:'Período'),
                      items:[const DropdownMenuItem(value:'',child:Text('Todos os meses')),
                        for(final m in meses)DropdownMenuItem(value:m,child:Text(rotuloMesHistorico(m)))],
                      onChanged:(v)=>setState((){mes=v??'';limite=tamanhoPagina;})),
                    const SizedBox(height:10),
                    if(itemFixo==null) DropdownButtonFormField<String>(
                      key:ValueKey('item:$selecionadoItem'),initialValue:selecionadoItem,isExpanded:true,
                      decoration:const InputDecoration(labelText:'Item'),
                      items:[const DropdownMenuItem(value:'',child:Text('Todos os itens')),
                        for(final id in ids)DropdownMenuItem(value:id,
                          child:Text(titulos[id]??'Item não encontrado',overflow:TextOverflow.ellipsis))],
                      onChanged:(v)=>setState((){item=v??'';limite=tamanhoPagina;})),
                    const SizedBox(height:12),
                  ],
                  Text('${lista.length} ${lista.length==1?'sessão':'sessões'} · ${duracaoHistorico(lista.fold(0,(n,s)=>n+s.minutos))}',
                    style:Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height:12),
                  if(lista.isEmpty)const Padding(padding:EdgeInsets.symmetric(vertical:24),
                    child:Text('Nenhuma sessão neste recorte.')),
                ]);
                }
                if(n==linhas.length+1){
                  return temMais?Padding(
                  padding:const EdgeInsets.only(top:12),
                  child:OutlinedButton(onPressed:()=>setState(()=>limite+=tamanhoPagina),
                    child:Text('Carregar mais (${lista.length-limite} restantes)'))):const SizedBox.shrink();
                }
                final linha=linhas[n-1];
                if(linha is String){
                  return Padding(padding:const EdgeInsets.fromLTRB(4,14,4,6),
                  child:Semantics(header:true,child:Text(
                    '${rotuloMesHistorico(linha)} · ${duracaoHistorico(totais[linha]!)}',
                    style:Theme.of(context).textTheme.titleMedium)));
                }
                final s=linha as SessaoLocal;
                return Card(child:ListTile(
                  title:Text(itemFixo==null?(titulos[s.itemId]??'Item'):
                    '${s.data.split('-').reversed.join('/')} · ${duracaoHistorico(s.minutos)}',
                    maxLines:2,overflow:TextOverflow.ellipsis),
                  subtitle:itemFixo!=null&&s.nota.isEmpty?null:Text(itemFixo!=null?s.nota:
                    '${s.data.split('-').reversed.join('/')} · ${duracaoHistorico(s.minutos)}${s.nota.isEmpty?'':'\n${s.nota}'}',
                    maxLines:3,overflow:TextOverflow.ellipsis),
                  trailing:const Icon(Icons.edit_outlined),onTap:()=>abrirSessao(context,s)));
              });
          },
        )),
      ])));
  }
}
