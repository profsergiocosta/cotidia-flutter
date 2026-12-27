import 'dart:async';
// Mantém a API Material do SDK durante a migração para material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/database/app_database.dart';
import 'regras_item.dart';
import 'link_item.dart';
import 'visualizacoes.dart';
import '../../core/ui/identidade.dart';
import '../estudo/cronometro_widget.dart';
import '../habitos/habitos_widget.dart';
import '../progresso/constancia_widget.dart';
import '../caderno/caderno_screen.dart';
import '../cartoes/cartoes_repository.dart';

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

class BibliotecaScreen extends ConsumerStatefulWidget {
  const BibliotecaScreen({super.key, this.arquivados = false});
  final bool arquivados;
  @override
  ConsumerState<BibliotecaScreen> createState() => _BibliotecaScreenState();
}

class _BibliotecaScreenState extends ConsumerState<BibliotecaScreen> {
  String busca = '';
  String filtro = 'todos';
  String filtroStatus = 'todos';
  VisaoBiblioteca visao = VisaoBiblioteca.lista;
  final preferencias = const PreferenciaVisualizacao();
  bool selecionou = false;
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

  Future<void> _mover(ItemLocal item, StatusItem novo) async {
    if (novo == StatusItem.concluido && item.total != null &&
        (item.posicao ?? 0) < item.total!) {
      final confirmar = await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
        title:const Text('Marcar como concluído?'),
        content:const Text('O progresso será ajustado ao total do item, como na edição.'),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancelar')),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Concluir')),
        ]));
      if(confirmar != true || !mounted) return;
    }
    try {
      await ref.read(bibliotecaProvider).alterarStatus(item.id,novo);
    } catch (_) {
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Não foi possível mover o item.')));
      }
    }
  }
  @override
  Widget build(BuildContext context) => Column(children: [
    Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), child: TextField(
      decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar na biblioteca'),
      onChanged: (v) => setState(() => busca = v.toLowerCase().trim()),
    )),
    Padding(padding:const EdgeInsets.symmetric(horizontal:16), child:Wrap(
      alignment:WrapAlignment.spaceBetween, crossAxisAlignment:WrapCrossAlignment.center,
      spacing:8,runSpacing:6,children:[
        SizedBox(width:160,child:DropdownButtonFormField<String>(isExpanded:true,
          initialValue:filtro,decoration:const InputDecoration(labelText:'Tipo'),
          items:[const DropdownMenuItem(value:'todos',child:Text('Todos os tipos',overflow:TextOverflow.ellipsis)),
            ...TipoItem.values.map((v)=>DropdownMenuItem(value:v.name,child:Text(v.rotulo,overflow:TextOverflow.ellipsis)))],
          onChanged:(value)=>setState(()=>filtro=value??'todos'))),
        SeletorVisaoBiblioteca(visao:visao,onMudar:_mudarVisao),
      ])),
    Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 4), child: SingleChildScrollView(
      scrollDirection: Axis.horizontal, child: Row(children: [
        ChoiceChip(label: const Text('Todos'), selected: filtroStatus == 'todos',
          onSelected: (_) => setState(() => filtroStatus = 'todos')),
        ...StatusItem.values.map((s) => Padding(padding: const EdgeInsets.only(left: 6),
          child: ChoiceChip(label: Text(s.rotulo), selected: filtroStatus == s.codigo,
            onSelected: (_) => setState(() => filtroStatus = s.codigo)))),
      ]))),
    Expanded(child: ref.watch(itensProvider(widget.arquivados)).when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erro ao carregar: $e')),
      data: (itens) {
        final lista = itens.where((i) => i.titulo.toLowerCase().contains(busca) &&
            (filtro == 'todos' || i.tipo == filtro) &&
            (filtroStatus == 'todos' || i.status == filtroStatus)).toList();
        if (lista.isEmpty) {
          return Center(child: Padding(padding: const EdgeInsets.all(24),
            child: EstadoVazio(icone: Icons.local_library_outlined,
              titulo: itens.isEmpty ? 'Biblioteca vazia' : 'Nenhum item encontrado',
              mensagem: itens.isEmpty && !widget.arquivados
                ? 'Adicione um livro, artigo, prática ou curso.'
                : 'Tente alterar os filtros ou a busca.',
              acao: itens.isEmpty && !widget.arquivados
                ? FilledButton(onPressed: () => abrirEditor(context), child: const Text('Novo item')) : null)));
        }
        void abrir(String id) => abrirDetalhe(context,id);
        return switch(visao) {
          VisaoBiblioteca.lista => ListaBiblioteca(itens:lista,onAbrir:abrir),
          VisaoBiblioteca.estante => EstanteBiblioteca(itens:lista,onAbrir:abrir),
          VisaoBiblioteca.tabela => TabelaBiblioteca(itens:lista,onAbrir:abrir),
          VisaoBiblioteca.kanban => KanbanBiblioteca(itens:lista,onAbrir:abrir,onMover:(item,novo)=>unawaited(_mover(item,novo))),
        };
      },
    )),
  ]);
}

class EditorItem extends ConsumerStatefulWidget {
  const EditorItem({super.key, this.item});
  final ItemLocal? item;
  @override
  ConsumerState<EditorItem> createState() => _EditorItemState();
}

class _EditorItemState extends ConsumerState<EditorItem> {
  final form = GlobalKey<FormState>();
  late final TextEditingController titulo, notas, doi, isbn, url, posicao, total;
  late TipoItem tipo;
  late StatusItem status;
  late String medida;
  bool salvando = false;
  static const medidas = {'': 'Conforme o tipo', 'percentual': 'Porcentagem',
    'posicoes': 'Posições Kindle', 'paginas': 'Páginas', 'capitulos': 'Capítulos',
    'aulas': 'Aulas', 'minutos': 'Minutos', 'secoes': 'Seções', 'unidades': 'Unidades'};
  @override
  void initState() {
    super.initState();
    final i = widget.item;
    titulo = TextEditingController(text: i?.titulo);
    notas = TextEditingController(text: i?.notas);
    doi = TextEditingController(text: i?.doi);
    isbn = TextEditingController(text: i?.isbn);
    url = TextEditingController(text: i?.url);
    posicao = TextEditingController(text: i?.posicao?.toString());
    total = TextEditingController(text: i?.total?.toString());
    tipo = i == null ? TipoItem.livro : TipoItem.values.byName(i.tipo);
    status = i == null ? StatusItem.queroEstudar : StatusItem.fromCode(i.status);
    medida = i?.medida ?? '';
  }

  @override
  void dispose() {
    for (final c in [titulo, notas, doi, isbn, url, posicao, total]) { c.dispose(); }
    super.dispose();
  }

  Future<void> salvar() async {
    if (!form.currentState!.validate()) return;
    setState(() => salvando = true);
    try {
      await ref.read(bibliotecaProvider).salvar(id: widget.item?.id, titulo: titulo.text,
        tipo: tipo, status: status, notas: notas.text, doi: doi.text, isbn: isbn.text,
        url: url.text, posicao: int.tryParse(posicao.text.trim()),
        total: int.tryParse(total.text.trim()), medida: medida);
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

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.item == null ? 'Novo item' : 'Editar item')),
    body: SafeArea(child: Form(key: form, child: ListView(
      padding: const EdgeInsets.all(20), children: [
        TextFormField(controller: titulo, decoration: const InputDecoration(labelText: 'Título'),
          maxLength: 500, validator: (v) => (v ?? '').trim().isEmpty ? 'Informe o título' : null),
        const SizedBox(height: 12),
        DropdownButtonFormField<TipoItem>(initialValue: tipo,
          decoration: const InputDecoration(labelText: 'Tipo'),
          items: TipoItem.values.map((v) => DropdownMenuItem(value: v, child: Text(v.rotulo))).toList(),
          onChanged: (v) => setState(() => tipo = v ?? tipo)),
        const SizedBox(height: 12),
        DropdownButtonFormField<StatusItem>(initialValue: status,
          decoration: const InputDecoration(labelText: 'Status'),
          items: StatusItem.values.map((v) => DropdownMenuItem(value: v, child: Text(v.rotulo))).toList(),
          onChanged: (v) => setState(() => status = v ?? status)),
        const SizedBox(height: 18),
        Text('Progresso', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(initialValue: medida,
          decoration: const InputDecoration(labelText: 'Medida'),
          items: medidas.entries.map((v) => DropdownMenuItem(value: v.key, child: Text(v.value))).toList(),
          onChanged: (v) => setState(() { medida = v ?? ''; if (medida == 'percentual') total.text = '100'; })),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: TextFormField(controller: posicao, keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Onde parei'), validator: validarNumero)),
          const SizedBox(width: 12),
          Expanded(child: TextFormField(controller: total, keyboardType: TextInputType.number,
            enabled: medida != 'percentual', decoration: const InputDecoration(labelText: 'Total'),
            validator: (v) => validarNumero(v, minimo: 1))),
        ]),
        const SizedBox(height: 18),
        TextFormField(controller: notas, minLines: 4, maxLines: 10,
          decoration: const InputDecoration(labelText: 'Anotações', alignLabelWithHint: true)),
        const SizedBox(height: 18),
        Text('Identificadores opcionais', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        TextFormField(controller: doi, decoration: const InputDecoration(labelText: 'DOI')),
        const SizedBox(height: 12),
        TextFormField(controller: isbn, decoration: const InputDecoration(labelText: 'ISBN')),
        const SizedBox(height: 12),
        TextFormField(controller: url, keyboardType: TextInputType.url,
          decoration: const InputDecoration(labelText: 'URL')),
        const SizedBox(height: 24),
        FilledButton(onPressed: salvando ? null : salvar,
          child: Text(salvando ? 'Salvando…' : 'Salvar')),
      ],
    ))),
  );
}

class DetalheItem extends ConsumerWidget {
  const DetalheItem({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref.watch(itemProvider(id)).when(
    loading: () => Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator())),
    error: (e, _) => Scaffold(appBar: AppBar(), body: const Center(child: Text('Erro ao abrir item.'))),
    data: (i) {
      if (i == null) return Scaffold(appBar: AppBar(), body: const Center(child: Text('Item não encontrado.')));
      final frac = ProgressoItem(posicao: i.posicao, total: i.total).fracao;
      return Scaffold(appBar: AppBar(title: const Text('Item'), actions: [
        IconButton(icon: const Icon(Icons.edit_outlined), tooltip: 'Editar', onPressed: () => abrirEditor(context, i)),
        IconButton(icon: Icon(i.arquivado ? Icons.unarchive_outlined : Icons.archive_outlined),
          tooltip: i.arquivado ? 'Desarquivar' : 'Arquivar',
          onPressed: () async {
            await ref.read(bibliotecaProvider).arquivar(id, !i.arquivado);
            if (context.mounted) Navigator.pop(context);
          })
      ]),
      body: Column(children: [const FaixaCronometro(), Expanded(child: ListView(padding: const EdgeInsets.all(20), children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CapaItem(tipo: i.tipo, largura: 58),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(i.titulo, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text('${TipoItem.values.byName(i.tipo).rotulo} · ${StatusItem.fromCode(i.status).rotulo}'),
            if (i.ano != null) Text('${i.ano}'),
          ])),
        ]),
        if (frac != null) ...[
          const SizedBox(height: 16),
          Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('${(frac * 100).round()}%', style: Theme.of(context).textTheme.headlineMedium)),
                Text('${i.posicao ?? 0} de ${i.total}'),
              ]),
              const SizedBox(height: 6), LinearProgressIndicator(value: frac),
            ]))),
        ],
        const SizedBox(height: 20),
        if (i.id != idPraticaRevisao) BotoesCronometro(item: i),
        AbrirLinkItem(url: i.url),
        if (i.id != idPraticaRevisao) OutlinedButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => RegistrarSessao(itemId: id))), icon: const Icon(Icons.add),
          label: const Text('Registrar sessão')),
        OutlinedButton.icon(onPressed: () => abrirCaderno(context, id),
          icon: const Icon(Icons.menu_book_outlined), label: const Text('Caderno e cartões')),
        const SizedBox(height: 16),
        MetaHabitoItem(item: i),
        const SizedBox(height: 12),
        CalendarioConstancia(itemId: id, dias: 183),
        const SizedBox(height: 24),
        Text('Anotações', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        SelectableText(i.notas.isEmpty ? 'Nenhuma anotação.' : i.notas),
        const SizedBox(height: 24),
        Text('Sessões de estudo', style: Theme.of(context).textTheme.titleLarge),
        ref.watch(sessoesProvider(id)).when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => const Text('Erro ao carregar sessões.'),
          data: (lista) => lista.isEmpty ? const Text('Nenhuma sessão registrada.') :
            Column(children: lista.map((s) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${s.data.split('-').reversed.join('/')} · ${s.minutos} min'),
              subtitle: s.nota.isEmpty ? null : Text(s.nota))).toList()),
        ),
      ]))]));
    },
  );
}

class RegistrarSessao extends ConsumerStatefulWidget {
  const RegistrarSessao({super.key, required this.itemId});
  final String itemId;
  @override
  ConsumerState<RegistrarSessao> createState() => _RegistrarSessaoState();
}

class _RegistrarSessaoState extends ConsumerState<RegistrarSessao> {
  final minutos = TextEditingController(text: '25');
  final nota = TextEditingController();
  final posicao = TextEditingController();
  DateTime dia = DateTime.now();
  bool salvando = false;
  @override
  void dispose() { minutos.dispose(); nota.dispose(); posicao.dispose(); super.dispose(); }

  Future<void> salvar() async {
    final min = int.tryParse(minutos.text.trim());
    final pos = int.tryParse(posicao.text.trim());
    if (min == null || (posicao.text.trim().isNotEmpty && pos == null)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Informe inteiros válidos.')));
      return;
    }
    setState(() => salvando = true);
    try {
      await ref.read(estudoProvider).registrar(widget.itemId, minutos: min, data: dia,
          nota: nota.text, posicao: pos);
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
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Registrar sessão')),
    body: ListView(padding: const EdgeInsets.all(20), children: [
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
      FilledButton(onPressed: salvando ? null : salvar, child: const Text('Salvar sessão')),
    ]));
}
