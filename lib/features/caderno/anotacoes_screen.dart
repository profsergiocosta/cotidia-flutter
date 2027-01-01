import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
// Mantém a API Material do SDK durante a migração para material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import '../../app/providers.dart';
import '../../core/database/app_database.dart';
import '../../core/ui/identidade.dart';
import '../../core/ui/editor_layout.dart';
import '../../core/ui/campo_topicos.dart';
import '../biblioteca/regras_item.dart';
import 'anotacoes_repository.dart';
import 'rascunhos_anotacoes.dart';
import 'markdown_anotacao.dart';
import 'tarefas_markdown.dart';
import 'caderno_screen.dart';
import 'grupos_caderno.dart';
import 'seletor_caderno.dart';
import '../biblioteca/visualizacoes.dart';

void _erroNota(BuildContext context,Object e)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(
  content:Text(e is FormatException?e.message:'Não foi possível concluir a operação.')));

Future<void> _exportarNotas(BuildContext context,Iterable<AnotacaoLocal> notas)async{
  try{
    final texto=notas.map((n)=>n.titulo.isEmpty?'${n.texto}\n':'# ${n.titulo}\n\n${n.texto}\n').join('\n---\n\n');
    final caminho=await FilePicker.platform.saveFile(dialogTitle:'Exportar anotações Markdown',
      fileName:'cotidia-anotacoes-${dataCivil(DateTime.now())}.md',bytes:Uint8List.fromList(utf8.encode(texto)));
    if(caminho!=null&&context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Markdown exportado.')));
  }catch(e){if(context.mounted) _erroNota(context,e);}
}

void abrirAnotacao(BuildContext context,{AnotacaoLocal? nota,String? itemId,String? colecaoId,String titulo='',String texto='',List<String> topicos=const []})=>
  Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>EditorAnotacao(nota:nota,itemId:itemId,colecaoId:colecaoId,tituloInicial:titulo,textoInicial:texto,topicosIniciais:topicos)));

class AnotacoesScreen extends ConsumerStatefulWidget {
  const AnotacoesScreen({super.key,this.itemId,this.colecaoId});
  final String? itemId,colecaoId;
  @override
  ConsumerState<AnotacoesScreen> createState()=>_AnotacoesScreenState();
}
class _AnotacoesScreenState extends ConsumerState<AnotacoesScreen> {
  String busca='',colecao='',fonte='',topico='';
  final buscaController = TextEditingController();
  ModoCaderno modo=ModoCaderno.lista;
  bool grade = true, mostrarFiltros = false;
  @override
  void dispose() {
    buscaController.dispose();
    super.dispose();
  }
  bool grupoAberto=false;
  String? chaveGrupo;
  Future<void> importarMarkdown()async{
    try{
      final escolha=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['md','markdown','txt'],withData:false);
      if(escolha==null||!mounted) return;
      final f=escolha.files.single;
      if(f.path==null||f.size>200000) throw const FormatException('Selecione um texto de até 200 KB.');
      final arquivo=File(f.path!);
      if(await arquivo.length()>200000) throw const FormatException('Arquivo muito grande.');
      var texto=utf8.decode(await arquivo.readAsBytes());
      if(texto.startsWith('\uFEFF')) texto=texto.substring(1);
      if(texto.length>50000) throw const FormatException('O texto excede 50.000 caracteres.');
      var titulo=f.name.replaceFirst(RegExp(r'\.[^.]+$'),'');
      if(titulo.length>200) titulo=titulo.substring(0,200);
      if(mounted) abrirAnotacao(context,itemId:widget.itemId,colecaoId:widget.colecaoId,titulo:titulo,texto:texto);
    }catch(e){if(mounted) _erroNota(context,e);}
  }
  @override
  Widget build(BuildContext context){
    final cs=ref.watch(colecoesProvider).value??[];
    final itens=[...ref.watch(itensProvider(false)).value??<ItemLocal>[],...ref.watch(itensProvider(true)).value??<ItemLocal>[]];
    final nomes={for(final c in cs)c.id:c.nome};
    final titulos={for(final i in itens)i.id:i.titulo};
    final filtro=colecao==':sem'||nomes.containsKey(colecao)?colecao:'';
    final filtroFonte=fonte==':sem'||titulos.containsKey(fonte)?fonte:'';
    return ref.watch(anotacoesProvider).when(
      loading:()=>const Center(child:CircularProgressIndicator()),
      error:(_,_)=>const Center(child:Text('Não foi possível carregar as anotações.')),
      data:(notas){
        final escopo=notas.where((n)=>(widget.itemId==null||n.itemId==widget.itemId)&&
          (widget.colecaoId==null||n.colecaoId==widget.colecaoId)).toList();
        final tags={...escopo.expand(topicosAnotacao)}.toList()..sort();
        final filtroTopico=topico==':sem'||tags.contains(topico)?topico:'';
        final ativos=[filtro,filtroFonte,filtroTopico].where((v)=>v.isNotEmpty).length;
        final lista=escopo.where((n)=>
          (!grupoAberto||pertenceAoGrupo(topicosAnotacao(n),chaveGrupo))&&
          (filtro.isEmpty||(filtro==':sem'?n.colecaoId==null:n.colecaoId==filtro))&&
          (filtroFonte.isEmpty||(filtroFonte==':sem'?n.itemId==null:n.itemId==filtroFonte))&&
          (filtroTopico.isEmpty||(filtroTopico==':sem'?topicosAnotacao(n).isEmpty:topicosAnotacao(n).contains(filtroTopico)))&&
          busca.split(' ').every(normalizarBuscaBiblioteca([n.titulo,n.texto,...topicosAnotacao(n)].join(' ')).contains)).toList()
          ..sort((a,b){final ordem=b.atualizadoEm.compareTo(a.atualizadoEm);return ordem==0?a.id.compareTo(b.id):ordem;});
        final grupos=agruparCaderno<AnotacaoLocal>(lista,topicosAnotacao,(chave)=>chave??'Sem tópico');
        final fixadas=lista.where((n)=>n.fixada).toList();
        final recentes=lista.where((n)=>!n.fixada).toList();
        final tema=Theme.of(context);
        String resumo(AnotacaoLocal n)=>resumoMarkdown(n.texto);
        String titulo(AnotacaoLocal n)=>n.titulo.isNotEmpty?n.titulo:(resumo(n).isEmpty?'Sem título':resumo(n));
        String metadados(AnotacaoLocal n)=>[if(nomes[n.colecaoId]!=null) nomes[n.colecaoId]!,
          if(titulos[n.itemId]!=null) titulos[n.itemId]!,...topicosAnotacao(n)].join(' · ');
        String data(AnotacaoLocal n)=>dataCivil(n.atualizadoEm.toLocal()).split('-').reversed.join('/');
        Widget linha(AnotacaoLocal n) => Card(child:ListTile(
          leading:Icon(n.fixada?Icons.push_pin:Icons.description_outlined),
          title:Text(titulo(n),maxLines:2,overflow:TextOverflow.ellipsis),
          subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            if(n.titulo.isNotEmpty&&n.texto.isNotEmpty) Text(resumo(n),maxLines:3,overflow:TextOverflow.ellipsis),
            if(metadados(n).isNotEmpty) Text(metadados(n),maxLines:2,overflow:TextOverflow.ellipsis),
            Text(data(n),style:tema.textTheme.bodySmall),
          ]),trailing:const Icon(Icons.chevron_right),onTap:()=>abrirAnotacao(context,nota:n)));
        Widget bloco(AnotacaoLocal n)=>Card(clipBehavior:Clip.antiAlias,child:InkWell(
          onTap:()=>abrirAnotacao(context,nota:n),
          child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Expanded(child:Text(titulo(n),style:tema.textTheme.titleMedium,maxLines:3,overflow:TextOverflow.ellipsis)),
              if(n.fixada) const Padding(padding:EdgeInsets.only(left:4),child:Icon(Icons.push_pin,size:16,semanticLabel:'Fixada')),
            ]),
            const SizedBox(height:6),
            Expanded(child:Align(alignment:Alignment.topLeft,child:Text(n.titulo.isNotEmpty?resumo(n):'',maxLines:4,overflow:TextOverflow.ellipsis))),
            if(metadados(n).isNotEmpty) Text(metadados(n),style:tema.textTheme.bodySmall,maxLines:1,overflow:TextOverflow.ellipsis),
            Text(data(n),style:tema.textTheme.bodySmall,maxLines:1,overflow:TextOverflow.ellipsis),
          ]))));
        Widget cabecalho(String texto)=>Padding(padding:const EdgeInsets.fromLTRB(0,12,0,4),
          child:Semantics(header:true,child:Text(texto,style:tema.textTheme.titleMedium)));
        return LayoutBuilder(builder:(context,limites){
          final colunas=limites.maxWidth>=1000?4:limites.maxWidth>=680?3:limites.maxWidth>=350?2:1;
          final escala=MediaQuery.textScalerOf(context).scale(14)/14;
          final usarGrade=grade&&colunas>1&&escala<=1.4;
          Widget notasSliver(List<AnotacaoLocal> dados)=> usarGrade
            ? SliverGrid(delegate:SliverChildBuilderDelegate((_,i)=>bloco(dados[i]),childCount:dados.length),
                gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:colunas,
                  crossAxisSpacing:8,mainAxisSpacing:4,mainAxisExtent:210.0*escala.clamp(1.0,1.4)))
            : SliverList(delegate:SliverChildBuilderDelegate((_,i)=>linha(dados[i]),childCount:dados.length));
          return CustomScrollView(slivers:[
            SliverPadding(padding:const EdgeInsets.fromLTRB(16,16,16,0),sliver:SliverToBoxAdapter(child:Column(
              crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                Row(children:[
                  Expanded(child:Text('${lista.length} ${lista.length==1?'anotação':'anotações'}',style:tema.textTheme.titleMedium)),
                  IconButton(tooltip:'Exportar anotações filtradas',icon:const Icon(Icons.download_outlined),
                    onPressed:lista.isEmpty?null:()=>_exportarNotas(context,lista)),
                  FilledButton.icon(onPressed:()=>abrirAnotacao(context,
                    itemId:widget.itemId??(filtroFonte.isNotEmpty&&filtroFonte!=':sem'?filtroFonte:null),
                    colecaoId:widget.colecaoId??(filtro.isNotEmpty&&filtro!=':sem'?filtro:null),
                    topicos:{if(grupoAberto&&chaveGrupo!=null) chaveGrupo!,
                      if(filtroTopico.isNotEmpty&&filtroTopico!=':sem') filtroTopico}.toList()),
                    icon:const Icon(Icons.add),label:const Text('Nova')),
                ]),
                const SizedBox(height:10),
                TextField(controller:buscaController,decoration:InputDecoration(hintText:'Buscar anotações',prefixIcon:const Icon(Icons.search),
                  suffixIcon:busca.isEmpty?null:IconButton(tooltip:'Limpar busca',icon:const Icon(Icons.close),
                    onPressed:(){buscaController.clear();setState(()=>busca='');})),
                  onChanged:(v)=>setState(()=>busca=normalizarBuscaBiblioteca(v))),
                Wrap(spacing:4,crossAxisAlignment:WrapCrossAlignment.center,children:[
                  ChoiceChip(label:const Text('Recentes'),selected:modo==ModoCaderno.lista,
                    onSelected:(_)=>setState((){modo=ModoCaderno.lista;grupoAberto=false;chaveGrupo=null;})),
                  ChoiceChip(label:const Text('Tópicos'),selected:modo==ModoCaderno.topico,
                    onSelected:(_)=>setState((){modo=ModoCaderno.topico;grupoAberto=false;chaveGrupo=null;})),
                  IconButton(tooltip:'Filtros de anotações',isSelected:mostrarFiltros||ativos>0,
                    onPressed:()=>setState(()=>mostrarFiltros=!mostrarFiltros),
                    icon:Badge(isLabelVisible:ativos>0,label:Text('$ativos'),child:const Icon(Icons.tune))),
                  if(colunas>1&&escala<=1.4) IconButton(tooltip:grade?'Ver em lista':'Ver em grade',
                    onPressed:()=>setState(()=>grade=!grade),icon:Icon(grade?Icons.view_list_outlined:Icons.grid_view_outlined)),
                ]),
                if(mostrarFiltros) ...[
                  if(widget.colecaoId==null) SeletorCaderno(rotulo:'Coleção',valor:filtro,
                    opcoes:[const OpcaoCaderno('','Todas'),const OpcaoCaderno(':sem','Sem coleção'),
                      for(final c in cs) OpcaoCaderno(c.id,c.nome)],onChanged:(v)=>setState(()=>colecao=v)),
                  if(widget.itemId==null) ...[const SizedBox(height:8),SeletorCaderno(rotulo:'Item de origem',valor:filtroFonte,
                    opcoes:[const OpcaoCaderno('','Todos'),const OpcaoCaderno(':sem','Sem item'),
                      for(final i in itens) OpcaoCaderno(i.id,i.titulo)],onChanged:(v)=>setState(()=>fonte=v))],
                  const SizedBox(height:8),
                  SeletorCaderno(rotulo:'Tópico',valor:filtroTopico,opcoes:[const OpcaoCaderno('','Todos'),
                    const OpcaoCaderno(':sem','Sem tópico'),for(final t in tags) OpcaoCaderno(t,t)],
                    onChanged:(v)=>setState(()=>topico=v)),
                  if(ativos>0) TextButton(onPressed:()=>setState((){colecao='';fonte='';topico='';}),child:const Text('Limpar filtros')),
                ],
                if(grupoAberto) Row(children:[
                  IconButton(tooltip:'Voltar aos grupos',onPressed:()=>setState(()=>grupoAberto=false),icon:const Icon(Icons.arrow_back)),
                  Expanded(child:Text(chaveGrupo??'Sem tópico',style:tema.textTheme.titleLarge)),
                ]),
                if(lista.isEmpty) EstadoVazio(icone:Icons.note_alt_outlined,
                  titulo:busca.isNotEmpty||ativos>0||grupoAberto?'Nenhuma anotação encontrada':'Anotações livres',
                  mensagem:busca.isNotEmpty||ativos>0||grupoAberto?'Altere a busca ou os filtros.':'Use Nova para guardar ideias, reflexões e listas em Markdown.'),
              ]))),
            if(lista.isNotEmpty) SliverPadding(padding:const EdgeInsets.symmetric(horizontal:16),sliver:SliverMainAxisGroup(slivers:[
              if(fixadas.isNotEmpty) ...[
                SliverToBoxAdapter(child:cabecalho('Fixadas')),
                notasSliver(fixadas),
              ],
              if(!grupoAberto&&modo==ModoCaderno.topico) ...[
                SliverToBoxAdapter(child:cabecalho('Por tópico')),
                SliverList(delegate:SliverChildBuilderDelegate((_,i){
                  final g=grupos[i];
                  return Card(child:GrupoCadernoLinha(titulo:g.titulo,
                    contagem:'${g.registros.length} ${g.registros.length==1?'anotação':'anotações'}',
                    onTap:()=>setState((){grupoAberto=true;chaveGrupo=g.chave;})));
                },childCount:grupos.length)),
              ]else if(recentes.isNotEmpty) ...[
                SliverToBoxAdapter(child:cabecalho('Últimas anotações')),
                notasSliver(recentes),
              ],
            ])),
            const SliverToBoxAdapter(child:SizedBox(height:24)),
          ]);
        });
      });
  }
}


class EditorAnotacao extends ConsumerStatefulWidget{
  const EditorAnotacao({super.key,this.nota,this.itemId,this.colecaoId,this.tituloInicial='',this.textoInicial='',this.topicosIniciais=const []});
  final AnotacaoLocal? nota;
  final String? itemId,colecaoId;
  final String tituloInicial,textoInicial;
  final List<String> topicosIniciais;
  @override
  ConsumerState<EditorAnotacao> createState()=>_EditorAnotacaoState();
}
class _EditorAnotacaoState extends ConsumerState<EditorAnotacao> with WidgetsBindingObserver{
  late final titulo=TextEditingController(text:widget.nota?.titulo??widget.tituloInicial);
  late final texto=TextEditingController(text:widget.nota?.texto??widget.textoInicial);
  late final topicos=TextEditingController(text:(widget.nota==null?widget.topicosIniciais:topicosAnotacao(widget.nota!)).join(', '));
  late String? itemId=widget.nota?.itemId??widget.itemId,colecaoId=widget.nota?.colecaoId??widget.colecaoId;
  late bool fixada=widget.nota?.fixada??false;
  bool ocupado=false,previa=false;
  late bool lendo=widget.nota!=null;
  late String textoSalvo=widget.nota?.texto??widget.textoInicial;
  final focoTexto=FocusNode();
  late final RascunhosAnotacoes rascunhos=ref.read(rascunhosAnotacoesProvider);
  Timer? _espera;
  bool _pronto=false, _encerrado=false, _recuperando=false, _falhaRascunho=false;
  @override
  void initState(){
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    for(final c in [titulo,texto,topicos]){c.addListener(_agendarRascunho);}
    if(!lendo) {
      WidgetsBinding.instance.addPostFrameCallback((_){
        if(mounted) unawaited(_prepararRascunho());
      });
    }
  }
  @override
  void dispose(){
    WidgetsBinding.instance.removeObserver(this);
    _espera?.cancel();
    for(final c in [titulo,texto,topicos]){c.removeListener(_agendarRascunho);c.dispose();}
    focoTexto.dispose();super.dispose();
  }
  Future<void> _prepararRascunho()async{
    if(_pronto||_recuperando||_encerrado)return;
    _recuperando=true;
    try{
      final anterior=await rascunhos.ler(widget.nota?.id);
      if(!mounted||_encerrado)return;
      if(anterior!=null){
        final recuperar=await showDialog<bool>(context:context,barrierDismissible:false,builder:(ctx)=>PopScope(canPop:false,child:AlertDialog(
          title:const Text('Recuperar rascunho?'),
          content:const Text('Há alterações não salvas de uma edição anterior. Se recuperar, o conteúdo atual deste editor será substituído.'),
          actions:[
            TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Descartar rascunho anterior')),
            FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Recuperar')),
          ])));
        if(!mounted||_encerrado)return;
        if(recuperar==true){
          setState((){
            titulo.text=anterior['titulo'] as String;texto.text=anterior['texto'] as String;
            topicos.text=anterior['topicos'] as String;itemId=anterior['item'] as String?;
            colecaoId=anterior['colecao'] as String?;fixada=anterior['fixada'] as bool;
          });
        } else if(recuperar==false){
          await rascunhos.apagar(widget.nota?.id);
        } else {
          // Voltar pelo sistema não equivale a autorizar o descarte.
          return;
        }
      }
    }catch(_){
      if(mounted)setState(()=>_falhaRascunho=true);
    }finally{
      _recuperando=false;
    }
    if(!mounted||_encerrado)return;
    setState(()=>_pronto=true);
    if(temAlteracao()) unawaited(_gravarRascunho());
  }
  void _agendarRascunho(){
    if(!_pronto||_encerrado||lendo)return;
    _espera?.cancel();
    _espera=Timer(const Duration(milliseconds:350),()=>unawaited(_gravarRascunho()));
  }
  Future<void> _gravarRascunho()async{
    if(!_pronto||_encerrado||lendo)return;
    _espera?.cancel();
    try{
      if(temAlteracao()){
        await rascunhos.salvar(widget.nota?.id,{
          'titulo':titulo.text,'texto':texto.text,'topicos':topicos.text,
          'item':itemId,'colecao':colecaoId,'fixada':fixada,
        });
      }else{
        await rascunhos.apagar(widget.nota?.id);
      }
      if(mounted&&_falhaRascunho)setState(()=>_falhaRascunho=false);
    }catch(_){if(mounted&&!_falhaRascunho)setState(()=>_falhaRascunho=true);}
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state){
    if(state==AppLifecycleState.inactive||state==AppLifecycleState.paused){
      unawaited(_gravarRascunho());
    }
  }
  Future<void> _descartarEdicao()async{
    // Não apaga um rascunho anterior que ainda não foi consultado.
    if(_pronto){await _limparRascunho();}else{_encerrado=true;_espera?.cancel();}
  }
  Future<void> _limparRascunho()async{
    _encerrado=true;_espera?.cancel();
    // Uma falha ao limpar não deve invalidar uma anotação já salva no banco.
    try{await rascunhos.apagar(widget.nota?.id);}catch(_){}
  }
  bool temAlteracao(){
    final n=widget.nota;
    if(n==null) return titulo.text.trim().isNotEmpty||texto.text.trim().isNotEmpty;
    return titulo.text!=n.titulo||texto.text!=textoSalvo||
      topicos.text!=topicosAnotacao(n).join(', ')||itemId!=n.itemId||
      colecaoId!=n.colecaoId||fixada!=n.fixada;
  }
  Future<void> salvar()async{
    final repo=ref.read(anotacoesRepositoryProvider);
    setState(()=>ocupado=true);
    try{
      await repo.salvar(id:widget.nota?.id,titulo:titulo.text,texto:texto.text,itemId:itemId,
        colecaoId:colecaoId,topicos:topicos.text.split(','),fixada:fixada);
      await _limparRascunho();
      if(mounted) Navigator.pop(context);
    }catch(e){if(mounted) _erroNota(context,e);}
    finally{if(mounted)setState(()=>ocupado=false);}
  }
  Future<void> remover()async{
    final repo=ref.read(anotacoesRepositoryProvider);
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Excluir anotação?'),content:const Text('Os cartões e materiais associados permanecerão na biblioteca.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancelar')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Excluir'))]));
    if(ok!=true||!mounted) return;
    setState(()=>ocupado=true);
    try{await repo.remover(widget.nota!.id);await _limparRascunho();if(mounted) Navigator.pop(context);}
    catch(e){if(mounted) _erroNota(context,e);}
    finally{if(mounted)setState(()=>ocupado=false);}
  }
  void criarCartao(String trecho){
    if(trecho.trim().isEmpty) return;
    if(trecho.length>5000){
      _erroNota(context,const FormatException('Selecione um trecho de até 5.000 caracteres.'));
      return;
    }
    final refTexto=titulo.text.trim();
    abrirCartao(context,itemId:itemId,colecaoId:colecaoId,verso:trecho,topicos:topicos.text.split(','),
      referencia:refTexto.length<=100?refTexto:refTexto.substring(0,100));
  }

  Widget _menuSelecao(BuildContext context,EditableTextState estado)=>AdaptiveTextSelectionToolbar.buttonItems(
    anchors:estado.contextMenuAnchors,buttonItems:[
      ...estado.contextMenuButtonItems,
      if(!estado.textEditingValue.selection.isCollapsed) ContextMenuButtonItem(label:'Criar cartão',onPressed:(){
        final v=estado.textEditingValue;
        final trecho=v.selection.textInside(v.text);
        ContextMenuController.removeAny();
        criarCartao(trecho);
      }),
    ]);

  Future<void> marcarTarefa(int indice, bool marcado) async {
    if (!lendo || ocupado || widget.nota == null) return;
    setState(() => ocupado = true);
    try {
      final anterior = texto.text;
      final novo = alternarTarefaMarkdown(anterior, indice, marcado);
      if (novo == anterior) return;
      if (await rascunhos.ler(widget.nota!.id) != null) {
        throw const FormatException('Existe um rascunho anterior. Abra Editar para recuperá-lo ou descartá-lo antes de marcar tarefas.');
      }
      if (!mounted) return;
      await ref.read(anotacoesRepositoryProvider).atualizarChecklist(widget.nota!.id, anterior, novo);
      if (!mounted) return;
      setState(() { texto.text = novo; textoSalvo = novo; });
    } catch (e) {
      if (mounted) _erroNota(context,e);
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  Widget visualizar()=>MarkdownAnotacao(fonte:texto.text,contextMenuBuilder:_menuSelecao,
    onTarefa:lendo?marcarTarefa:null,tarefasOcupadas:ocupado);

  void formatar(String antes,String depois,{String exemplo='texto'}){
    final selecao=texto.selection;
    final inicio=selecao.isValid?selecao.start:texto.text.length;
    final fim=selecao.isValid?selecao.end:inicio;
    final escolhido=inicio==fim?exemplo:texto.text.substring(inicio,fim);
    final insercao='$antes$escolhido$depois';
    final novo=texto.text.replaceRange(inicio,fim,insercao);
    if(novo.length>50000){
      _erroNota(context,const FormatException('O texto excede 50.000 caracteres.'));
      return;
    }
    texto.value=TextEditingValue(text:novo,selection:TextSelection(
      baseOffset:inicio+antes.length,extentOffset:inicio+antes.length+escolhido.length));
    focoTexto.requestFocus();
  }

  Widget _barraMarkdown()=>SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
    IconButton(tooltip:'Título',icon:const Icon(Icons.title),onPressed:()=>formatar('\n## ','',exemplo:'Título')),
    IconButton(tooltip:'Negrito',icon:const Icon(Icons.format_bold),onPressed:()=>formatar('**','**')),
    IconButton(tooltip:'Itálico',icon:const Icon(Icons.format_italic),onPressed:()=>formatar('*','*')),
    IconButton(tooltip:'Lista',icon:const Icon(Icons.format_list_bulleted),onPressed:()=>formatar('\n- ','',exemplo:'Item')),
    IconButton(tooltip:'Lista numerada',icon:const Icon(Icons.format_list_numbered),onPressed:()=>formatar('\n1. ','',exemplo:'Item')),
    IconButton(tooltip:'Checklist',icon:const Icon(Icons.check_box_outlined),onPressed:()=>formatar('\n- [ ] ','',exemplo:'Tarefa')),
    IconButton(tooltip:'Citação',icon:const Icon(Icons.format_quote),onPressed:()=>formatar('\n> ','',exemplo:'Citação')),
    IconButton(tooltip:'Código',icon:const Icon(Icons.code),onPressed:()=>formatar('\u0060','\u0060',exemplo:'código')),
    IconButton(tooltip:'Link',icon:const Icon(Icons.link),onPressed:()=>formatar('[','](https://)',exemplo:'Link')),
  ]));

  Widget _menuExcluir()=>PopupMenuButton<String>(tooltip:'Mais opções',
    enabled:!ocupado,itemBuilder:(_)=>[PopupMenuItem(value:'excluir',child:Text('Excluir anotação',
      style:TextStyle(color:Theme.of(context).colorScheme.error)))],onSelected:(_)=>remover());

  @override
  Widget build(BuildContext context){
    final itens=[...ref.watch(itensProvider(false)).value??<ItemLocal>[],...ref.watch(itensProvider(true)).value??<ItemLocal>[]];
    final cs=ref.watch(colecoesProvider).value??[];
    if(lendo){
      final tema=Theme.of(context);
      final detalhes=[
        if(fixada) 'Fixada',
        for(final c in cs.where((c)=>c.id==colecaoId)) c.nome,
        for(final i in itens.where((i)=>i.id==itemId)) i.titulo,
        ...topicos.text.split(',').map((s)=>s.trim()).where((s)=>s.isNotEmpty),
      ];
      return Scaffold(appBar:AppBar(title:const Text('Anotação'),actions:[
        TextButton.icon(onPressed:ocupado?null:(){setState(()=>lendo=false);unawaited(_prepararRascunho());},icon:const Icon(Icons.edit_outlined),label:const Text('Editar')),
        _menuExcluir(),
      ]),body:SafeArea(top:false,child:ListView(padding: margemEditorAdaptativa(context),children:[
        if(titulo.text.trim().isNotEmpty) Text(titulo.text,style:tema.textTheme.headlineMedium),
        if(detalhes.isNotEmpty) Padding(padding:const EdgeInsets.only(top:8),
          child:Text(detalhes.join(' · '),style:tema.textTheme.bodySmall)),
        const SizedBox(height:20),
        if(texto.text.trim().isEmpty) Text('Sem conteúdo',style:tema.textTheme.bodyMedium)
        else visualizar(),
        const SizedBox(height:24),
        Align(alignment:Alignment.centerLeft,child:OutlinedButton.icon(
          onPressed:texto.text.trim().isEmpty?null:()=>criarCartao(texto.text),
          icon:const Icon(Icons.add_card),label:const Text('Criar cartão'))),
      ])));
    }
    return ProtegerRascunho(campos:[titulo,texto,topicos],temAlteracao:temAlteracao,
      ocupado:ocupado,onDescartar:_descartarEdicao,child:Scaffold(appBar:AppBar(title:Text(widget.nota==null?'Nova anotação':'Editar anotação'),
      actions:[if(widget.nota!=null) _menuExcluir()]),
      bottomNavigationBar:BarraSalvarEditor(rotulo:'Salvar anotação',onPressed:ocupado||!_pronto?null:salvar),
      body:SafeArea(top:false,child:ListView(padding: margemEditorAdaptativa(context),children:[
        if(_falhaRascunho) const Padding(padding:EdgeInsets.only(bottom:8),child:Text('Rascunho automático indisponível. Use Salvar para guardar seu conteúdo.')),
        TextField(controller:titulo,maxLength:200,decoration:const InputDecoration(labelText:'Título (opcional)')),
        Row(children:[
          Expanded(child:Text('Markdown',style:Theme.of(context).textTheme.titleMedium)),
          TextButton(onPressed:()=>setState(()=>previa=!previa),child:Text(previa?'Escrever':'Visualizar')),
        ]),
        if(previa) Card(child:Padding(padding:const EdgeInsets.all(12),child:visualizar()))
        else ...[
          _barraMarkdown(),
          TextField(controller:texto,focusNode:focoTexto,minLines:8,maxLines:18,maxLength:50000,
            decoration:const InputDecoration(hintText:'Escreva ideias, reflexões ou listas...',alignLabelWithHint:true),
            contextMenuBuilder:_menuSelecao),
        ],
        Align(alignment:Alignment.centerLeft,child:TextButton.icon(
          onPressed:()=>criarCartao(texto.text),icon:const Icon(Icons.add_card),label:const Text('Criar cartão'))),
        const SizedBox(height:10),
        SeletorCaderno(rotulo:'Item de origem (opcional)',valor:itemId??'',
          opcoes:[const OpcaoCaderno('','Sem item'),
            for(final i in itens) OpcaoCaderno(i.id,i.titulo,termos:[i.doi??'',i.isbn??''].join(' '))],
          onChanged:ocupado?null:(v){setState(()=>itemId=v.isEmpty?null:v);_agendarRascunho();}),
        const SizedBox(height:10),
        SeletorCaderno(rotulo:'Coleção (opcional)',valor:colecaoId??'',
          opcoes:[const OpcaoCaderno('','Sem coleção'),for(final c in cs) OpcaoCaderno(c.id,c.nome)],
          onChanged:ocupado?null:(v){setState(()=>colecaoId=v.isEmpty?null:v);_agendarRascunho();}),
        const SizedBox(height:10),
        CampoTopicos(controller:topicos),
        SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Fixar anotação'),value:fixada,onChanged:(v){setState(()=>fixada=v);_agendarRascunho();}),
      ]))));
  }
}
