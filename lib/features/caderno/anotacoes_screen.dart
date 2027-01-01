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
  String busca='',colecao='';
  ModoCaderno modo=ModoCaderno.topico;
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
    return ref.watch(anotacoesProvider).when(
      loading:()=>const Center(child:CircularProgressIndicator()),
      error:(_,_)=>const Center(child:Text('Não foi possível carregar as anotações.')),
      data:(notas){
        final lista=notas.where((n)=>(widget.itemId==null||n.itemId==widget.itemId)&&
          (widget.colecaoId==null||n.colecaoId==widget.colecaoId)&&
          (!grupoAberto||pertenceAoGrupo(topicosAnotacao(n),chaveGrupo))&&
          (filtro.isEmpty||(filtro==':sem'?n.colecaoId==null:n.colecaoId==filtro))&&
          [n.titulo,n.texto,...topicosAnotacao(n)].any((v)=>v.toLowerCase().contains(busca))).toList();
        final grupos=agruparCaderno<AnotacaoLocal>(lista,topicosAnotacao,(chave)=>chave??'Sem tópico');
        return ListView(padding:const EdgeInsets.all(16),children:[
          Row(children:[
            Expanded(child:Text('${lista.length} ${lista.length==1?'anotação':'anotações'}',style:Theme.of(context).textTheme.titleMedium)),
            IconButton(tooltip:'Exportar anotações filtradas',icon:const Icon(Icons.download_outlined),
              onPressed:lista.isEmpty?null:()=>_exportarNotas(context,lista)),
            FilledButton.icon(onPressed:()=>abrirAnotacao(context,itemId:widget.itemId,colecaoId:widget.colecaoId,
              topicos:[if(grupoAberto&&chaveGrupo!=null) chaveGrupo!]),
              icon:const Icon(Icons.add),label:const Text('Nova')),
          ]),
          const SizedBox(height:10),
          TextField(decoration:const InputDecoration(hintText:'Buscar anotações',prefixIcon:Icon(Icons.search)),
            onChanged:(v)=>setState(()=>busca=v.trim().toLowerCase())),
          if(widget.colecaoId==null&&cs.isNotEmpty) ...[
            const SizedBox(height:8),
            DropdownButtonFormField<String>(key:ValueKey(cs.map((c)=>c.id).join('|')),initialValue:filtro,isExpanded:true,
              decoration:const InputDecoration(labelText:'Coleção'),
              items:[const DropdownMenuItem(value:'',child:Text('Todas')),const DropdownMenuItem(value:':sem',child:Text('Sem coleção')),
                for(final c in cs) DropdownMenuItem(value:c.id,child:Text(c.nome,overflow:TextOverflow.ellipsis))],
              onChanged:(v)=>setState(()=>colecao=v??'')),
          ],
          const SizedBox(height:10),
          SeletorModoCaderno(modo:modo,onChanged:(v)=>setState((){modo=v;grupoAberto=false;chaveGrupo=null;})),
          if(grupoAberto) Row(children:[
            IconButton(tooltip:'Voltar aos grupos',onPressed:()=>setState(()=>grupoAberto=false),icon:const Icon(Icons.arrow_back)),
            Expanded(child:Text(chaveGrupo??'Sem tópico',style:Theme.of(context).textTheme.titleLarge)),
          ]),
          const SizedBox(height:8),
          if(lista.isEmpty) const EstadoVazio(icone:Icons.note_alt_outlined,titulo:'Anotações livres',
            mensagem:'Use Nova para guardar ideias, reflexões e listas em Markdown, com ou sem vínculo a uma coleção ou item.'),
          if(!grupoAberto&&modo==ModoCaderno.topico&&grupos.isNotEmpty)
            Card(child:Column(children:[
              for(final (i,g) in grupos.indexed) ...[
                if(i>0) const Divider(height:1),
                GrupoCadernoLinha(titulo:g.titulo,contagem:'${g.registros.length} ${g.registros.length==1?'anotação':'anotações'}',
                  onTap:()=>setState((){grupoAberto=true;chaveGrupo=g.chave;})),
              ],
            ]))
          else for(final n in lista) Card(child:ListTile(
            leading:Icon(n.fixada?Icons.push_pin:Icons.description_outlined),
            title:Text(n.titulo.isNotEmpty?n.titulo:(resumoMarkdown(n.texto).isEmpty?'Sem título':resumoMarkdown(n.texto)),maxLines:2,overflow:TextOverflow.ellipsis),
            subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              if(n.titulo.isNotEmpty&&n.texto.isNotEmpty) Text(resumoMarkdown(n.texto),maxLines:3,overflow:TextOverflow.ellipsis),
              Text([if(nomes[n.colecaoId]!=null) nomes[n.colecaoId]!,if(titulos[n.itemId]!=null) titulos[n.itemId]!,
                ...topicosAnotacao(n)].join(' · '),maxLines:2,overflow:TextOverflow.ellipsis),
            ]),
            trailing:const Icon(Icons.chevron_right),onTap:()=>abrirAnotacao(context,nota:n))),
        ]);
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
      ]),body:SafeArea(top:false,child:ListView(padding:margemEditor,children:[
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
      body:SafeArea(top:false,child:ListView(padding:margemEditor,children:[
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
        DropdownButtonFormField<String>(key:ValueKey('${itens.map((i)=>i.id).join('|')}:$itemId'),initialValue:itens.any((i)=>i.id==itemId)?itemId:'',
          isExpanded:true,decoration:const InputDecoration(labelText:'Item de origem (opcional)'),
          items:[const DropdownMenuItem(value:'',child:Text('Sem item')),for(final i in itens) DropdownMenuItem(value:i.id,child:Text(i.titulo,overflow:TextOverflow.ellipsis))],
          onChanged:(v){setState(()=>itemId=v==''?null:v);_agendarRascunho();}),
        const SizedBox(height:10),
        DropdownButtonFormField<String>(key:ValueKey('${cs.map((c)=>c.id).join('|')}:$colecaoId'),initialValue:cs.any((c)=>c.id==colecaoId)?colecaoId:'',
          isExpanded:true,decoration:const InputDecoration(labelText:'Coleção (opcional)'),
          items:[const DropdownMenuItem(value:'',child:Text('Sem coleção')),for(final c in cs) DropdownMenuItem(value:c.id,child:Text(c.nome,overflow:TextOverflow.ellipsis))],
          onChanged:(v){setState(()=>colecaoId=v==''?null:v);_agendarRascunho();}),
        const SizedBox(height:10),
        CampoTopicos(controller:topicos),
        SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Fixar anotação'),value:fixada,onChanged:(v){setState(()=>fixada=v);_agendarRascunho();}),
      ]))));
  }
}
