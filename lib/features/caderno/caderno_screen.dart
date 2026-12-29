// Mantém a API Material do SDK durante a migração para material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../app/providers.dart';
import '../../core/database/app_database.dart';
import '../../core/ui/identidade.dart';
import '../../core/ui/editor_layout.dart';
import '../../core/ui/campo_topicos.dart';
import '../cartoes/cartoes_repository.dart';
import '../estudo/cronometro_widget.dart';
import 'diario.dart';
import 'anotacoes_screen.dart';
import 'markdown_anotacao.dart';
import 'grupos_caderno.dart';

void abrirCaderno(BuildContext context, String itemId) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) =>
      Scaffold(appBar: AppBar(title: const Text('Caderno do item')),
        body: Column(children: [const FaixaCronometro(),
          Expanded(child: CadernoScreen(itemId: itemId == idPraticaRevisao ? null : itemId,
            abaInicial: itemId == idPraticaRevisao ? 2 : 0))]))));

void abrirCartao(BuildContext context, {CartaoComTopicos? cartao, String? itemId, String? colecaoId,
    String frente = '', String verso = '', String referencia = '', List<String> topicos = const []}) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) =>
      EditorCartao(cartao: cartao, itemId: itemId, colecaoId: colecaoId, frente: frente, verso: verso, referencia: referencia, topicosIniciais:topicos)));

List<ItemLocal> _itens(WidgetRef ref) => [
  ...ref.watch(itensProvider(false)).value ?? <ItemLocal>[],
  ...ref.watch(itensProvider(true)).value ?? <ItemLocal>[],
];

void _erro(BuildContext context, Object e) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
      e is FormatException ? e.message : 'Não foi possível concluir a operação.')));

class CadernoScreen extends StatelessWidget {
  const CadernoScreen({super.key, this.itemId, this.colecaoId, this.abaInicial = 0,this.controlador});
  final String? itemId,colecaoId;
  final int abaInicial;
  final TabController? controlador;
  @override
  Widget build(BuildContext context) => DefaultTabController(length: 3, initialIndex: abaInicial,
    child: Column(children: [
      TabBar(controller:controlador,tabs: const [Tab(text: 'Diário'), Tab(text:'Anotações'), Tab(text: 'Cartões')]),
      Expanded(child: TabBarView(controller:controlador,children: [DiarioScreen(itemId: itemId,colecaoId:colecaoId),
        AnotacoesScreen(itemId:itemId,colecaoId:colecaoId),CartoesScreen(itemId: itemId,colecaoId:colecaoId)])),
    ]));
}

class DiarioScreen extends ConsumerStatefulWidget {
  const DiarioScreen({super.key, this.itemId,this.colecaoId});
  final String? itemId,colecaoId;
  @override
  ConsumerState<DiarioScreen> createState() => _DiarioScreenState();
}

class _DiarioScreenState extends ConsumerState<DiarioScreen> {
  TipoNota? filtro;
  String busca = '';
  @override
  Widget build(BuildContext context) {
    final itens = {for (final i in _itens(ref)) i.id: i.titulo};
    final membros = widget.colecaoId==null?null:(ref.watch(colecoesProvider).value??[]).where((c)=>c.id==widget.colecaoId).expand((c)=>c.entradas.map((e)=>e.itemId)).toSet();
    return ref.watch(todasSessoesProvider).when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const Center(child: Text('Não foi possível carregar o diário.')),
      data: (sessoes) {
        final lista = sessoes.where((s) => s.nota.trim().isNotEmpty &&
          !s.nota.startsWith(prefixoNotaRevisao) &&
          (widget.itemId == null || s.itemId == widget.itemId) && (membros==null||membros.contains(s.itemId))).toList()
          ..sort((a, b) {
            final d = b.data.compareTo(a.data);
            return d == 0 ? b.criadaEm.compareTo(a.criadaEm) : d;
          });
        return ListView(padding: const EdgeInsets.all(16), children: [
          TextField(decoration: const InputDecoration(hintText: 'Buscar anotações',
            prefixIcon: Icon(Icons.search)), onChanged: (v) => setState(() => busca = v.trim().toLowerCase())),
          const SizedBox(height: 8),
          Wrap(spacing: 6, children: [
            ChoiceChip(label: const Text('Todas'), selected: filtro == null,
              onSelected: (_) => setState(() => filtro = null)),
            ...TipoNota.values.map((t) => ChoiceChip(label: Text(t.rotulo),
              selected: filtro == t, onSelected: (_) => setState(() => filtro = t))),
          ]),
          const SizedBox(height: 8),
          if (lista.isEmpty) const Padding(padding: EdgeInsets.all(20),
            child: Text('As anotações das suas sessões de estudo aparecem aqui.')),
          ...lista.map((s) {
            final titulo = itens[s.itemId] ?? 'Item de estudo';
            final blocos = blocosNota(s.nota).where((b) => (filtro == null || b.tipo == filtro) &&
              (b.texto.toLowerCase().contains(busca) || titulo.toLowerCase().contains(busca))).toList();
            if (blocos.isEmpty) return const SizedBox.shrink();
            return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(titulo, style: Theme.of(context).textTheme.titleMedium),
                Text('${s.data.split('-').reversed.join('/')} · ${s.minutos} min', style: Theme.of(context).textTheme.bodySmall),
                ...blocos.map((b) => Padding(padding: const EdgeInsets.only(top: 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SeloCotidia(texto: b.tipo.rotulo),
                    SelectableText(b.texto, contextMenuBuilder: (ctx, estado) =>
                      AdaptiveTextSelectionToolbar.buttonItems(
                        anchors: estado.contextMenuAnchors,
                        buttonItems: [
                          ...estado.contextMenuButtonItems,
                          if (!estado.textEditingValue.selection.isCollapsed)
                            ContextMenuButtonItem(label: 'Criar cartão', onPressed: () {
                              final selecao = estado.textEditingValue.selection;
                              final texto = selecao.textInside(estado.textEditingValue.text);
                              ContextMenuController.removeAny();
                              if (texto.trim().isEmpty) return;
                              if (texto.length > 5000) {
                                _erro(context, const FormatException('Selecione um trecho de até 5.000 caracteres.'));
                                return;
                              }
                              abrirCartao(context, itemId: s.itemId,colecaoId:widget.colecaoId,
                                frente: b.tipo == TipoNota.duvida && texto.length <= 500 ? texto : '',
                                verso: b.tipo == TipoNota.duvida && texto.length <= 500 ? '' : texto,
                                referencia: s.posicao == null ? s.data : 'Posição ${s.posicao}');
                            }),
                        ])),
                    Align(alignment: Alignment.centerRight, child: TextButton.icon(
                      onPressed: () => abrirCartao(context, itemId: s.itemId,colecaoId:widget.colecaoId,
                        frente: b.tipo == TipoNota.duvida && b.texto.length <= 500 ? b.texto : '',
                        verso: b.tipo == TipoNota.duvida && b.texto.length <= 500 ? '' : b.texto,
                        referencia: s.posicao == null ? s.data : 'Posição ${s.posicao}'),
                      icon: const Icon(Icons.add_card), label: const Text('Criar cartão'))),
                  ]))),
              ])));
          }),
        ]);
      });
  }
}

class CartoesScreen extends ConsumerStatefulWidget {
  const CartoesScreen({super.key, this.itemId,this.colecaoId});
  final String? itemId,colecaoId;
  @override
  ConsumerState<CartoesScreen> createState() => _CartoesScreenState();
}

class _CartoesScreenState extends ConsumerState<CartoesScreen> {
  String busca = '';
  String fonte = '';
  String filtroColecao = '';
  String topico = '';
  bool somenteHoje = false;
  ModoCaderno modo = ModoCaderno.topico;
  bool grupoAberto = false;
  String? chaveGrupo;
  @override
  Widget build(BuildContext context) {
    final hoje = ref.watch(diaAtualProvider).value ?? DateTime.now();
    final itens = _itens(ref);
    final nomes = {for (final i in itens) i.id: i.titulo};
    final cs=ref.watch(colecoesProvider).value??[];
    final nomesColecao={for(final c in cs)c.id:c.nome};
    final colecao=filtroColecao==':sem'||nomesColecao.containsKey(filtroColecao)?filtroColecao:'';
    return ref.watch(cartoesProvider).when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const Center(child: Text('Não foi possível carregar os cartões.')),
      data: (todos) {
        final base = todos.where((c) => (widget.itemId == null || c.cartao.itemId == widget.itemId) && (widget.colecaoId==null||c.cartao.colecaoId==widget.colecaoId)).toList();
        final topicos = base.expand((c) => c.topicos).toSet().toList()..sort();
        final selecionado = topico == ':sem' || topicos.contains(topico) ? topico : '';
        Iterable<String> chaves(CartaoComTopicos c) => modo == ModoCaderno.fonte
          ? [if(c.cartao.itemId!=null) c.cartao.itemId!] : c.topicos;
        String rotulo(String? chave) => modo == ModoCaderno.fonte
          ? (chave==null?'Sem fonte':nomes[chave]??'Fonte indisponível') : (chave??'Sem tópico');
        final lista = base.where((c) =>
          (!grupoAberto || pertenceAoGrupo(chaves(c),chaveGrupo)) &&
          (colecao.isEmpty||(colecao==':sem'?c.cartao.colecaoId==null:c.cartao.colecaoId==colecao)) &&
          (fonte.isEmpty || (fonte == ':sem' ? c.cartao.itemId == null : c.cartao.itemId == fonte)) &&
          (selecionado.isEmpty || (selecionado == ':sem' ? c.topicos.isEmpty : c.topicos.contains(selecionado))) &&
          [c.cartao.frente, c.cartao.verso, c.cartao.exemplo, ...c.topicos].any((t) => t.toLowerCase().contains(busca))).toList();
        final vencidos = lista.where((c) => venceHoje(c.cartao, hoje)).length;
        final visiveis = somenteHoje ? lista.where((c) => venceHoje(c.cartao, hoje)).toList() : lista;
        final grupos = agruparCaderno<CartaoComTopicos>(visiveis,chaves,rotulo);
        void revisar(bool antecipar, {List<CartaoComTopicos>? grupo}) {
          final rodada = selecionarRodada(grupo??lista, hoje, todos: antecipar);
          if (rodada.isNotEmpty) {
            Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => RevisaoScreen(cartoes: rodada)));
          }
        }
        return ListView(padding: const EdgeInsets.all(16), children: [
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$vencidos', style: Theme.of(context).textTheme.headlineMedium),
                  Text('para revisar · ${lista.length} cartões', style: Theme.of(context).textTheme.bodySmall),
                ])),
                OutlinedButton.icon(onPressed: () => abrirCartao(context, itemId: widget.itemId??(grupoAberto&&modo==ModoCaderno.fonte?chaveGrupo:null),colecaoId:widget.colecaoId,
                    topicos: [if(grupoAberto&&modo==ModoCaderno.topico&&chaveGrupo!=null) chaveGrupo!]),
                  icon: const Icon(Icons.add), label: const Text('Novo')),
              ]),
              const SizedBox(height: 12),
              FilledButton.icon(onPressed: vencidos == 0 ? null : () => revisar(false),
                icon: const Icon(Icons.school_outlined), label: Text('Revisar hoje ($vencidos)')),
              if (lista.length > vencidos)
                TextButton(onPressed: () => revisar(true), child: const Text('Revisar também os futuros')),
            ]))),
          const SizedBox(height: 8),
          TextField(decoration: const InputDecoration(hintText: 'Buscar cartões',
            prefixIcon: Icon(Icons.search)), onChanged: (v) => setState(() => busca = v.toLowerCase().trim())),
          const SizedBox(height: 8),
          ExpansionTile(title: const Text('Filtros de cartões'), tilePadding: EdgeInsets.zero,
            initiallyExpanded: fonte.isNotEmpty || topico.isNotEmpty || filtroColecao.isNotEmpty || somenteHoje,
            maintainState: true, children: [
          if (widget.itemId == null) DropdownButtonFormField<String>(
            isExpanded: true, initialValue: fonte, decoration: const InputDecoration(labelText: 'Fonte'),
            items: [const DropdownMenuItem(value: '', child: Text('Todas')),
              const DropdownMenuItem(value: ':sem', child: Text('Sem fonte')),
              ...itens.map((i) => DropdownMenuItem(value: i.id, child: Text(i.titulo, overflow: TextOverflow.ellipsis)))],
            onChanged: (v) => setState(() => fonte = v ?? '')),
          if(widget.colecaoId==null&&cs.isNotEmpty) DropdownButtonFormField<String>(
            key:ValueKey(cs.map((c)=>c.id).join('|')),isExpanded:true,initialValue:colecao,
            decoration:const InputDecoration(labelText:'Coleção'),
            items:[const DropdownMenuItem(value:'',child:Text('Todas')),const DropdownMenuItem(value:':sem',child:Text('Sem coleção')),
              for(final c in cs) DropdownMenuItem(value:c.id,child:Text(c.nome,overflow:TextOverflow.ellipsis))],
            onChanged:(v)=>setState(()=>filtroColecao=v??'')),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(key: ValueKey(topicos.join('|')), isExpanded: true,
            initialValue: selecionado,
            decoration: const InputDecoration(labelText: 'Tópico'),
            items: [const DropdownMenuItem(value: '', child: Text('Todos')),
              const DropdownMenuItem(value: ':sem', child: Text('Sem tópico')),
              ...topicos.where((t) => t != ':sem').map((t) => DropdownMenuItem(value: t,
                child: Text(t, overflow: TextOverflow.ellipsis)))],
            onChanged: (v) => setState(() => topico = v ?? '')),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Somente para revisar hoje'),
            value: somenteHoje, onChanged: (v) => setState(() => somenteHoje = v)),
            ]),
          SeletorModoCaderno(modo:modo,comFonte:true,onChanged:(v)=>setState((){modo=v;grupoAberto=false;chaveGrupo=null;})),
          if(grupoAberto) Row(children:[
            IconButton(tooltip:'Voltar aos grupos',onPressed:()=>setState(()=>grupoAberto=false),icon:const Icon(Icons.arrow_back)),
            Expanded(child:Text(rotulo(chaveGrupo),style:Theme.of(context).textTheme.titleLarge)),
          ]),
          const SizedBox(height:8),
          if (visiveis.isEmpty)
            Padding(padding: const EdgeInsets.all(12), child: Text(base.isEmpty
              ? 'Use Novo para criar seu primeiro cartão com uma pergunta e uma resposta. Volte para revisar quando ele estiver vencido.'
              : 'Nenhum cartão neste recorte. Tente alterar a busca ou os filtros.')),
          if(!grupoAberto&&modo!=ModoCaderno.lista&&grupos.isNotEmpty)
            Card(child:Column(children:[
              for(final (i,g) in grupos.indexed) ...[
                if(i>0) const Divider(height:1),
                GrupoCadernoLinha(titulo:g.titulo,contagem:'${g.registros.length} ${g.registros.length==1?'cartão':'cartões'}',
                  icone:modo==ModoCaderno.fonte?Icons.book_outlined:Icons.label_outline,
                  onTap:()=>setState((){grupoAberto=true;chaveGrupo=g.chave;}),
                  acao:OutlinedButton(onPressed:g.registros.any((c)=>venceHoje(c.cartao,hoje))?()=>revisar(false,grupo:g.registros):null,
                    child:Text('Revisar ${g.registros.where((c)=>venceHoje(c.cartao,hoje)).length}'))),
              ],
            ]))
          else ...visiveis.map((c) => Card(child: ListTile(
            onTap: () => abrirCartao(context, cartao: c),
            title: Text(resumoMarkdown(c.cartao.frente), maxLines: 3, overflow: TextOverflow.ellipsis),
            subtitle: Text([
              if (c.cartao.itemId != null) nomes[c.cartao.itemId] ?? 'Fonte',
              if(nomesColecao[c.cartao.colecaoId]!=null) nomesColecao[c.cartao.colecaoId]!,
              ...c.topicos, 'Caixa ${c.cartao.caixa}',
              venceHoje(c.cartao, hoje) ? 'Revisar hoje' :
                'Próxima: ${c.cartao.proximaRevisao!.split('-').reversed.join('/')}',
            ].join(' · ')), trailing: const Icon(Icons.edit_outlined)))),
        ]);
      });
  }
}

class EditorCartao extends ConsumerStatefulWidget {
  const EditorCartao({super.key, this.cartao, this.itemId,this.colecaoId, this.frente = '',
    this.verso = '', this.referencia = '', this.topicosIniciais=const []});
  final CartaoComTopicos? cartao;
  final String? itemId,colecaoId;
  final String frente, verso, referencia;
  final List<String> topicosIniciais;
  @override
  ConsumerState<EditorCartao> createState() => _EditorCartaoState();
}

class _EditorCartaoState extends ConsumerState<EditorCartao> {
  late final frente = TextEditingController(text: widget.cartao?.cartao.frente ?? widget.frente);
  late final verso = TextEditingController(text: widget.cartao?.cartao.verso ?? widget.verso);
  late final exemplo = TextEditingController(text: widget.cartao?.cartao.exemplo ?? '');
  late final referencia = TextEditingController(text: widget.cartao?.cartao.referencia ?? widget.referencia);
  late final topicos = TextEditingController(text: (widget.cartao?.topicos??widget.topicosIniciais).join(', '));
  late String? itemId = widget.cartao?.cartao.itemId ?? widget.itemId;
  late String? colecaoId=widget.cartao?.cartao.colecaoId??widget.colecaoId;
  bool salvando = false;
  bool frenteInvalida = false;
  final focoFrente = FocusNode();
  late bool previa=widget.cartao!=null;
  bool temAlteracao(){
    final c=widget.cartao;
    if(c==null) return [frente,verso,exemplo,referencia].any((v)=>v.text.trim().isNotEmpty);
    return frente.text!=c.cartao.frente||verso.text!=c.cartao.verso||
      exemplo.text!=c.cartao.exemplo||referencia.text!=c.cartao.referencia||
      topicos.text!=c.topicos.join(', ')||itemId!=c.cartao.itemId||colecaoId!=c.cartao.colecaoId;
  }
  @override
  void dispose() {
    for (final c in [frente, verso, exemplo, referencia, topicos]) { c.dispose(); }
    focoFrente.dispose();
    super.dispose();
  }
  Future<void> _salvar() async {
    if(frente.text.trim().isEmpty){
      setState(() { previa=false; frenteInvalida=true; });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if(mounted) focoFrente.requestFocus();
      });
      return;
    }
    setState(() => salvando = true);
    try {
      await ref.read(cartoesRepositoryProvider).salvar(id: widget.cartao?.cartao.id,
        frente: frente.text, verso: verso.text, exemplo: exemplo.text,
        referencia: referencia.text, itemId: itemId, topicos: topicos.text.split(','),
        colecaoId:colecaoId,alterarColecao:true);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        _erro(context, e);
        setState(() => salvando = false);
      }
    }
  }
  Future<void> _excluir() async {
          final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
            title: const Text('Excluir cartão?'),
            content: const Text('O cartão e sua agenda de revisão serão removidos.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Excluir')),
            ]));
          if (ok == true && mounted) {
            setState(() => salvando = true);
            try {
              await ref.read(cartoesRepositoryProvider).remover(widget.cartao!.cartao.id);
              if (mounted) Navigator.pop(context);
            } catch (e) {
              if (mounted) {
                _erro(context, e);
                setState(() => salvando = false);
              }
            }
          }
  }
  @override
  Widget build(BuildContext context) {
    final itens = _itens(ref);
    final cs=ref.watch(colecoesProvider).value??[];
    return ProtegerRascunho(campos:[frente,verso,exemplo,referencia,topicos],
      temAlteracao:temAlteracao,ocupado:salvando,
      child:Scaffold(appBar: AppBar(title: Text(widget.cartao == null ? 'Novo cartão' : 'Editar cartão'), actions:[
        if(widget.cartao!=null) PopupMenuButton<String>(tooltip:'Mais opções',enabled:!salvando,
          itemBuilder:(_)=>[PopupMenuItem(value:'excluir',child:Text('Excluir cartão',
            style:TextStyle(color:Theme.of(context).colorScheme.error)))],onSelected:(_)=>_excluir()),
      ]), bottomNavigationBar:BarraSalvarEditor(rotulo:'Salvar cartão',onPressed:salvando?null:_salvar),
      body: SafeArea(top:false,child:ListView(padding: margemEditor, children: [
        Row(children:[
          Expanded(child:Text('Conteúdo Markdown',style:Theme.of(context).textTheme.titleMedium)),
          TextButton.icon(onPressed:()=>setState(()=>previa=!previa),
            icon:Icon(previa?Icons.edit_outlined:Icons.visibility_outlined),
            label:Text(previa?'Editar texto':'Visualizar')),
        ]),
        if(previa) Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(
          crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Text('Frente',style:Theme.of(context).textTheme.labelMedium),
            MarkdownAnotacao(fonte:frente.text.isEmpty?'(Sem frente)':frente.text),
            const Divider(height:24),
            Text('Verso',style:Theme.of(context).textTheme.labelMedium),
            MarkdownAnotacao(fonte:verso.text.isEmpty?'(Sem resposta cadastrada)':verso.text),
            if(exemplo.text.isNotEmpty) ...[
              const Divider(height:24),Text('Exemplo',style:Theme.of(context).textTheme.labelMedium),
              MarkdownAnotacao(fonte:exemplo.text),
            ],
          ])))
        else ...[
          TextField(controller: frente, focusNode:focoFrente, maxLength: 500, minLines: 2, maxLines: 5,
            onChanged: (_) { if(frenteInvalida) setState(()=>frenteInvalida=false); },
            decoration: InputDecoration(labelText: 'Frente (pergunta ou conceito)',
              errorText:frenteInvalida?'Informe a pergunta ou conceito.':null,
              helperText:widget.cartao==null&&widget.frente.isEmpty&&widget.verso.isNotEmpty
                ?'O texto recebido está no verso. Escreva uma pergunta na frente.':null,
              helperMaxLines:3)),
          const SizedBox(height: 12),
          TextField(controller: verso, maxLength: 5000, minLines: 3, maxLines: 10,
            decoration: const InputDecoration(labelText: 'Verso (resposta)')),
          const SizedBox(height: 12),
          TextField(controller: exemplo, maxLength: 5000, minLines: 2, maxLines: 8,
            decoration: const InputDecoration(labelText: 'Exemplo ou contexto')),
          const Text('Use Markdown: **negrito**, *itálico*, listas e código.'),
        ],
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(isExpanded: true,
          initialValue: itens.any((i) => i.id == itemId) ? itemId : '',
          decoration: const InputDecoration(labelText: 'Item de origem'),
          items: [const DropdownMenuItem(value: '', child: Text('Sem fonte')),
            ...itens.map((i) => DropdownMenuItem(value: i.id, child: Text(i.titulo, overflow: TextOverflow.ellipsis)))],
          onChanged: (v) => setState(() => itemId = v == '' ? null : v)),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(key:ValueKey(cs.map((c)=>c.id).join('|')),isExpanded:true,
          initialValue:cs.any((c)=>c.id==colecaoId)?colecaoId:'',decoration:const InputDecoration(labelText:'Coleção (opcional)'),
          items:[const DropdownMenuItem(value:'',child:Text('Sem coleção')),for(final c in cs) DropdownMenuItem(value:c.id,child:Text(c.nome,overflow:TextOverflow.ellipsis))],
          onChanged:(v)=>setState(()=>colecaoId=v==''?null:v)),
        const SizedBox(height:12),
        TextField(controller: referencia, maxLength: 100,
          decoration: const InputDecoration(labelText: 'Referência (página, capítulo...)')),
        const SizedBox(height: 12),
        CampoTopicos(controller:topicos),
      ]))));
  }
}

class RevisaoScreen extends ConsumerStatefulWidget {
  const RevisaoScreen({super.key, required this.cartoes});
  final List<CartaoComTopicos> cartoes;
  @override
  ConsumerState<RevisaoScreen> createState() => _RevisaoScreenState();
}

class _RevisaoScreenState extends ConsumerState<RevisaoScreen> with WidgetsBindingObserver {
  final cronometro = Stopwatch();
  final rodadaId = const Uuid().v4();
  int index = 0, acertos = 0, minutos = 0;
  bool mostrou = false, ocupado = false, finalizou = false;
  bool contandoSeparado = true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    contandoSeparado = ref.read(cronometroProvider).value?.trechoUtc == null;
    if (contandoSeparado) cronometro.start();
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !finalizou && !ocupado && contandoSeparado) {
      cronometro.start();
    } else {
      cronometro.stop();
    }
  }
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    cronometro.stop();
    super.dispose();
  }
  Future<void> responder(bool sabia) async {
    if (ocupado || finalizou) return;
    cronometro.stop();
    setState(() => ocupado = true);
    try {
      final registrada = await ref.read(cartoesRepositoryProvider).responder(widget.cartoes[index].cartao.id,
        sabia, quando: DateTime.now());
      if (!registrada) {
        if (mounted) {
          setState(() => ocupado = false);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Resposta não registrada: cartão respondido há instantes. Tente novamente.')));
          if (contandoSeparado &&
              WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
            cronometro.start();
          }
        }
        return;
      }
      if (mounted) {
        setState(() {
          if (sabia) acertos++;
          index++;
          mostrou = false;
          ocupado = false;
        });
        if (index == widget.cartoes.length) {
          await finalizar();
        } else if (contandoSeparado &&
            WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
          cronometro.start();
        }
      }
    } catch (e) {
      if (mounted) {
        _erro(context, e);
        setState(() => ocupado = false);
        if (contandoSeparado &&
            WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
          cronometro.start();
        }
      }
    }
  }
  Future<void> finalizar() async {
    if (ocupado || finalizou) return;
    cronometro.stop();
    setState(() => ocupado = true);
    try {
      if (index > 0 && contandoSeparado) {
        minutos = await ref.read(cartoesRepositoryProvider).registrarTempo(
          rodadaId, cronometro.elapsed.inSeconds, quando: DateTime.now());
      }
      if (mounted) setState(() { finalizou = true; ocupado = false; });
    } catch (e) {
      if (mounted) {
        _erro(context, e);
        setState(() => ocupado = false);
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    final atual = index < widget.cartoes.length ? widget.cartoes[index] : null;
    return PopScope(canPop: finalizou,
      onPopInvokedWithResult: (didPop, _) { if (!didPop) finalizar(); },
      child: Scaffold(appBar: AppBar(title: const Text('Revisar cartões')),
        body: SafeArea(top:false,child:ListView(padding: margemEditor, children: [
          if (finalizou || atual == null) ...[
            const Icon(Icons.check_circle_outline, size: 64),
            const SizedBox(height: 16),
            Text('Rodada concluída', style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center),
            Text('$index revisados · $acertos acertos', textAlign: TextAlign.center),
            if (minutos > 0) Text('$minutos min registrados em Revisão de cartões', textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton(onPressed: ocupado ? null : finalizou ? () => Navigator.pop(context) : finalizar,
              child: Text(finalizou ? 'Voltar ao caderno' : 'Concluir')),
          ] else ...[
            Text('Cartão ${index + 1} de ${widget.cartoes.length}'),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: index / widget.cartoes.length),
            const SizedBox(height: 24),
            Card(color: Theme.of(context).colorScheme.surface,
              child: InkWell(
              onTap: !mostrou && !ocupado ? () => setState(() => mostrou = true) : null,
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 260),
                child: Padding(padding: const EdgeInsets.all(24), child: Column(
                  mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text('Frente', textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelMedium),
                    const SizedBox(height: 12),
                    MarkdownAnotacao(fonte:atual.cartao.frente,selecionavel:mostrou,
                      estiloTexto:Theme.of(context).textTheme.headlineSmall),
                    if (mostrou) ...[
                      const Divider(height: 36),
                      Text('Resposta', textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelMedium),
                      const SizedBox(height: 12),
                      MarkdownAnotacao(fonte:atual.cartao.verso.isEmpty ? '(Sem resposta cadastrada)' : atual.cartao.verso,
                        estiloTexto:Theme.of(context).textTheme.titleLarge),
                      if (atual.cartao.exemplo.isNotEmpty) ...[
                        const SizedBox(height: 12), MarkdownAnotacao(fonte:atual.cartao.exemplo,estiloTexto:Theme.of(context).textTheme.bodyLarge?.copyWith(fontStyle:FontStyle.italic)),
                      ],
                      if (atual.cartao.referencia.isNotEmpty) ...[
                        const SizedBox(height: 8), Text(atual.cartao.referencia, textAlign: TextAlign.center),
                      ],
                    ],
                  ]))))),
            const SizedBox(height: 16),
            if (!mostrou)
              FilledButton(onPressed: ocupado ? null : () => setState(() => mostrou = true),
                child: const Text('Mostrar resposta'))
            else Row(children: [
              Expanded(child: OutlinedButton.icon(onPressed: ocupado ? null : () => responder(false),
                icon: const Icon(Icons.close), label: const Text('Não sabia'))),
              const SizedBox(width: 10),
              Expanded(child: FilledButton.icon(onPressed: ocupado ? null : () => responder(true),
                icon: const Icon(Icons.check), label: const Text('Sabia'))),
            ]),
            const SizedBox(height: 16),
            TextButton(onPressed: ocupado ? null : finalizar, child: const Text('Encerrar rodada')),
          ],
        ]))));
  }
}
