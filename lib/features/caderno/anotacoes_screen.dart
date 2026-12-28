import 'dart:io';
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
import '../biblioteca/regras_item.dart';
import 'anotacoes_repository.dart';
import 'caderno_screen.dart';

void _erroNota(BuildContext context,Object e)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(
  content:Text(e is FormatException?e.message:'Não foi possível concluir a operação.')));

Future<void> _exportarNotas(BuildContext context,Iterable<AnotacaoLocal> notas)async{
  try{
    final texto=notas.map((n)=>'# ${n.titulo}\n\n${n.texto}\n').join('\n---\n\n');
    final caminho=await FilePicker.platform.saveFile(dialogTitle:'Exportar anotações Markdown',
      fileName:'cotidia-anotacoes-${dataCivil(DateTime.now())}.md',bytes:Uint8List.fromList(utf8.encode(texto)));
    if(caminho!=null&&context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Markdown exportado.')));
  }catch(e){if(context.mounted) _erroNota(context,e);}
}

void abrirAnotacao(BuildContext context,{AnotacaoLocal? nota,String? itemId,String? colecaoId,String titulo='',String texto=''})=>
  Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>EditorAnotacao(nota:nota,itemId:itemId,colecaoId:colecaoId,tituloInicial:titulo,textoInicial:texto)));

class AnotacoesScreen extends ConsumerStatefulWidget {
  const AnotacoesScreen({super.key,this.itemId,this.colecaoId});
  final String? itemId,colecaoId;
  @override
  ConsumerState<AnotacoesScreen> createState()=>_AnotacoesScreenState();
}
class _AnotacoesScreenState extends ConsumerState<AnotacoesScreen> {
  String busca='',colecao='';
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
          (filtro.isEmpty||(filtro==':sem'?n.colecaoId==null:n.colecaoId==filtro))&&
          [n.titulo,n.texto,...topicosAnotacao(n)].any((v)=>v.toLowerCase().contains(busca))).toList();
        return ListView(padding:const EdgeInsets.all(16),children:[
          Row(children:[
            Expanded(child:Text('${lista.length} anotações',style:Theme.of(context).textTheme.titleMedium)),
            IconButton(tooltip:'Exportar anotações filtradas',icon:const Icon(Icons.download_outlined),
              onPressed:lista.isEmpty?null:()=>_exportarNotas(context,lista)),
            FilledButton.icon(onPressed:()=>abrirAnotacao(context,itemId:widget.itemId,colecaoId:widget.colecaoId),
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
          if(lista.isEmpty) const EstadoVazio(icone:Icons.note_alt_outlined,titulo:'Anotações livres',
            mensagem:'Guarde ideias, reflexões e listas, com ou sem vínculo a uma coleção ou item.'),
          for(final n in lista) Card(child:ListTile(
            leading:Icon(n.fixada?Icons.push_pin:Icons.description_outlined),
            title:Text(n.titulo,maxLines:2,overflow:TextOverflow.ellipsis),
            subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              if(n.texto.isNotEmpty) Text(n.texto,maxLines:3,overflow:TextOverflow.ellipsis),
              Text([if(nomes[n.colecaoId]!=null) nomes[n.colecaoId]!,if(titulos[n.itemId]!=null) titulos[n.itemId]!,
                ...topicosAnotacao(n)].join(' · '),maxLines:2,overflow:TextOverflow.ellipsis),
            ]),
            trailing:const Icon(Icons.chevron_right),onTap:()=>abrirAnotacao(context,nota:n))),
        ]);
      });
  }
}

class EditorAnotacao extends ConsumerStatefulWidget{
  const EditorAnotacao({super.key,this.nota,this.itemId,this.colecaoId,this.tituloInicial='',this.textoInicial=''});
  final AnotacaoLocal? nota;
  final String? itemId,colecaoId;
  final String tituloInicial,textoInicial;
  @override
  ConsumerState<EditorAnotacao> createState()=>_EditorAnotacaoState();
}
class _EditorAnotacaoState extends ConsumerState<EditorAnotacao>{
  late final titulo=TextEditingController(text:widget.nota?.titulo??widget.tituloInicial);
  late final texto=TextEditingController(text:widget.nota?.texto??widget.textoInicial);
  late final topicos=TextEditingController(text:widget.nota==null?'':topicosAnotacao(widget.nota!).join(', '));
  late String? itemId=widget.nota?.itemId??widget.itemId,colecaoId=widget.nota?.colecaoId??widget.colecaoId;
  late bool fixada=widget.nota?.fixada??false;
  bool ocupado=false,previa=false;
  @override
  void dispose(){titulo.dispose();texto.dispose();topicos.dispose();super.dispose();}
  Future<void> salvar()async{
    final repo=ref.read(anotacoesRepositoryProvider);
    setState(()=>ocupado=true);
    try{
      await repo.salvar(id:widget.nota?.id,titulo:titulo.text,texto:texto.text,itemId:itemId,
        colecaoId:colecaoId,topicos:topicos.text.split(','),fixada:fixada);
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
    try{await repo.remover(widget.nota!.id);if(mounted) Navigator.pop(context);}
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
    abrirCartao(context,itemId:itemId,colecaoId:colecaoId,verso:trecho,
      referencia:refTexto.length<=100?refTexto:refTexto.substring(0,100));
  }

  // Prévia local e segura: títulos, listas e checklists. O Markdown original fica intacto.
  Widget visualizar(){
    final estilo=Theme.of(context).textTheme;
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      for(final linha in texto.text.split('\n'))
        if(linha.startsWith('# '))
          Padding(padding:const EdgeInsets.symmetric(vertical:5),child:SelectableText(linha.substring(2),style:estilo.titleLarge))
        else if(linha.startsWith('## ')||linha.startsWith('### '))
          Padding(padding:const EdgeInsets.symmetric(vertical:4),child:SelectableText(linha.replaceFirst(RegExp(r'^#+ '),''),style:estilo.titleMedium))
        else if(linha.startsWith('- [ ] ')||linha.toLowerCase().startsWith('- [x] '))
          SelectableText('${linha.toLowerCase().startsWith('- [x] ')?'☑':'☐'} ${linha.substring(6)}')
        else if(linha.startsWith('- '))
          SelectableText('• ${linha.substring(2)}')
        else if(linha.isEmpty) const SizedBox(height:8)
        else SelectableText(linha),
    ]);
  }
  @override
  Widget build(BuildContext context){
    final itens=[...ref.watch(itensProvider(false)).value??<ItemLocal>[],...ref.watch(itensProvider(true)).value??<ItemLocal>[]];
    final cs=ref.watch(colecoesProvider).value??[];
    return Scaffold(appBar:AppBar(title:Text(widget.nota==null?'Nova anotação':'Editar anotação')),
      body:ListView(padding:const EdgeInsets.all(20),children:[
        TextField(controller:titulo,maxLength:200,decoration:const InputDecoration(labelText:'Título')),
        Row(children:[
          Expanded(child:Text('Markdown',style:Theme.of(context).textTheme.titleMedium)),
          TextButton(onPressed:()=>setState(()=>previa=!previa),child:Text(previa?'Escrever':'Visualizar')),
        ]),
        if(previa) Card(child:Padding(padding:const EdgeInsets.all(12),child:visualizar()))
        else TextField(controller:texto,minLines:8,maxLines:18,maxLength:50000,
          decoration:const InputDecoration(hintText:'Escreva ideias, reflexões ou listas...',alignLabelWithHint:true),
          contextMenuBuilder:(ctx,estado)=>AdaptiveTextSelectionToolbar.buttonItems(
            anchors:estado.contextMenuAnchors,buttonItems:[
              ...estado.contextMenuButtonItems,
              if(!estado.textEditingValue.selection.isCollapsed) ContextMenuButtonItem(label:'Criar cartão',onPressed:(){
                final v=estado.textEditingValue;
                final trecho=v.selection.textInside(v.text);
                ContextMenuController.removeAny();
                criarCartao(trecho);
              }),
            ])),
        Wrap(spacing:6,children:[
          if(!previa) TextButton.icon(onPressed:(){
            final selecao=texto.selection;
            final n=selecao.isValid?selecao.end:texto.text.length;
            final novo=texto.text.replaceRange(n,n,'\n- [ ] ');
            if(novo.length<=50000) texto.value=TextEditingValue(text:novo,selection:TextSelection.collapsed(offset:n+7));
          },icon:const Icon(Icons.check_box_outlined),label:const Text('Checklist')),
          TextButton.icon(onPressed:()=>criarCartao(texto.text),icon:const Icon(Icons.add_card),label:const Text('Criar cartão')),
        ]),
        const SizedBox(height:10),
        DropdownButtonFormField<String>(key:ValueKey(itens.map((i)=>i.id).join('|')),initialValue:itens.any((i)=>i.id==itemId)?itemId:'',
          isExpanded:true,decoration:const InputDecoration(labelText:'Item de origem (opcional)'),
          items:[const DropdownMenuItem(value:'',child:Text('Sem item')),for(final i in itens) DropdownMenuItem(value:i.id,child:Text(i.titulo,overflow:TextOverflow.ellipsis))],
          onChanged:(v)=>setState(()=>itemId=v==''?null:v)),
        const SizedBox(height:10),
        DropdownButtonFormField<String>(key:ValueKey(cs.map((c)=>c.id).join('|')),initialValue:cs.any((c)=>c.id==colecaoId)?colecaoId:'',
          isExpanded:true,decoration:const InputDecoration(labelText:'Coleção (opcional)'),
          items:[const DropdownMenuItem(value:'',child:Text('Sem coleção')),for(final c in cs) DropdownMenuItem(value:c.id,child:Text(c.nome,overflow:TextOverflow.ellipsis))],
          onChanged:(v)=>setState(()=>colecaoId=v==''?null:v)),
        const SizedBox(height:10),
        TextField(controller:topicos,decoration:const InputDecoration(labelText:'Tópicos',helperText:'Separe por vírgulas')),
        SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Fixar anotação'),value:fixada,onChanged:(v)=>setState(()=>fixada=v)),
        FilledButton(onPressed:ocupado?null:salvar,child:const Text('Salvar anotação')),
        if(widget.nota!=null) TextButton(onPressed:ocupado?null:remover,child:const Text('Excluir anotação')),
      ]));
  }
}
