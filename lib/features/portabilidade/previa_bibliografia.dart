// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../core/ui/editor_layout.dart';
import '../biblioteca/metadados_bibliograficos.dart';
import '../biblioteca/regras_item.dart';
import 'importador_bibliografia.dart';

class PreviaBibliografia extends StatefulWidget{
  const PreviaBibliografia({super.key,required this.entradas,required this.avisos,required this.arquivo});
  final List<EntradaBibliografia> entradas;
  final List<String> avisos;
  final String arquivo;
  @override
  State<PreviaBibliografia> createState()=>_PreviaBibliografiaState();
}
class _PreviaBibliografiaState extends State<PreviaBibliografia>{
  late final selecionados=widget.entradas.where((e)=>e.nova).map((e)=>e.item['ref'] as String).toSet();
  @override
  Widget build(BuildContext context){
    final novas=widget.entradas.where((e)=>e.nova).length;
    return Scaffold(appBar:AppBar(title:const Text('Prévia da bibliografia')),
      bottomNavigationBar:BarraSalvarEditor(rotulo:'Importar ${selecionados.length} itens',
        onPressed:selecionados.isEmpty?null:()=>Navigator.pop(context,
          widget.entradas.where((e)=>selecionados.contains(e.item['ref'])).map((e)=>e.item).toList())),
      body:SafeArea(top:false,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Padding(padding:const EdgeInsets.fromLTRB(16,12,16,4),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(widget.arquivo,style:Theme.of(context).textTheme.titleMedium),
          Text('$novas disponíveis · ${widget.entradas.length-novas} repetidos ou já existentes'),
          const Text('Os dados existentes não serão sobrescritos. Nada será enviado à internet.'),
          if(widget.avisos.isNotEmpty) TextButton.icon(icon:const Icon(Icons.info_outline),
            label:Text('Ver avisos (${widget.avisos.length})'),onPressed:()=>showDialog<void>(context:context,
              builder:(ctx)=>AlertDialog(title:const Text('Avisos da leitura'),
                content:SingleChildScrollView(child:Text(widget.avisos.join('\n\n'))),
                actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Fechar'))]))),
          Wrap(spacing:8,children:[
            TextButton(onPressed:novas==0?null:()=>setState(()=>selecionados.addAll(
              widget.entradas.where((e)=>e.nova).map((e)=>e.item['ref'] as String))),child:const Text('Selecionar todos')),
            TextButton(onPressed:selecionados.isEmpty?null:()=>setState(selecionados.clear),child:const Text('Desmarcar todos')),
          ]),
        ])),
        Expanded(child:ListView.builder(itemCount:widget.entradas.length,itemBuilder:(ctx,i){
          final e=widget.entradas[i],d=e.item;
          final autores=autoresMeta(d['autores']).map(nomeAutor).join(', ');
          final detalhes=[TipoItem.values.byName(d['tipo'] as String).rotulo,
            if(d['ano']!=null)d['ano'].toString(),if(autores.isNotEmpty)autores,
            if(d['doi']!=null)'DOI: ${d['doi']}',if(d['isbn']!=null)'ISBN: ${d['isbn']}',
            if(e.motivo!=null)e.motivo!,
          ].join(' · ');
          final id=d['ref'] as String;
          return CheckboxListTile(value:selecionados.contains(id),title:Text(d['titulo'] as String),
            subtitle:Text(detalhes),onChanged:e.nova?(v)=>setState((){
              if(v==true){selecionados.add(id);}else{selecionados.remove(id);}
            }):null);
        })),
      ])),
    );
  }
}
