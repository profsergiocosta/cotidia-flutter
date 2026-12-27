import 'dart:io';
import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../core/database/app_database.dart';
import '../../core/ui/identidade.dart';
import 'regras_item.dart';

enum VisaoBiblioteca {
  estante('Estante', Icons.grid_view_rounded),
  lista('Lista', Icons.view_list_outlined),
  tabela('Tabela', Icons.table_chart_outlined),
  kanban('Kanban', Icons.view_kanban_outlined);
  const VisaoBiblioteca(this.rotulo, this.icone);
  final String rotulo;
  final IconData icone;
  static VisaoBiblioteca deNome(String nome) {
    for(final v in values) {
      if(v.name == nome.trim()) return v;
    }
    return lista;
  }
}

/// Uma preferência por página, separada do banco e do backup de estudos.
class PreferenciaVisualizacao {
  const PreferenciaVisualizacao({this.diretorio});
  final Future<Directory> Function()? diretorio;
  Future<File> _arquivo(bool arquivados) async {
    final dir = await (diretorio ?? getApplicationSupportDirectory)();
    return File(p.join(dir.path, arquivados ? 'arquivados-visao.txt' : 'biblioteca-visao.txt'));
  }
  Future<VisaoBiblioteca> ler(bool arquivados) async {
    final f = await _arquivo(arquivados);
    return await f.exists() ? VisaoBiblioteca.deNome(await f.readAsString()) : VisaoBiblioteca.lista;
  }
  Future<void> salvar(bool arquivados, VisaoBiblioteca visao) async {
    final f = await _arquivo(arquivados);
    await f.parent.create(recursive: true);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(visao.name, flush:true);
    await tmp.rename(f.path);
  }
}

enum ColunaBiblioteca { titulo, tipo, estado, progresso }

double? _progresso(ItemLocal i) => ProgressoItem(posicao: i.posicao, total: i.total).fracao;
String _textoProgresso(ItemLocal i) {
  final f = _progresso(i);
  return f == null ? '—' : '${(f * 100).round()}%';
}

List<ItemLocal> ordenarBiblioteca(List<ItemLocal> itens, ColunaBiblioteca coluna,
    {bool crescente = true}) {
  final lista = [...itens];
  lista.sort((a,b) {
    final d = switch (coluna) {
      ColunaBiblioteca.titulo => a.titulo.toLowerCase().compareTo(b.titulo.toLowerCase()),
      ColunaBiblioteca.tipo => TipoItem.values.byName(a.tipo).rotulo.compareTo(TipoItem.values.byName(b.tipo).rotulo),
      ColunaBiblioteca.estado => StatusItem.fromCode(a.status).index.compareTo(StatusItem.fromCode(b.status).index),
      ColunaBiblioteca.progresso => (_progresso(a) ?? -1).compareTo(_progresso(b) ?? -1),
    };
    final desempate = d == 0 ? a.titulo.toLowerCase().compareTo(b.titulo.toLowerCase()) : d;
    return crescente ? desempate : -desempate;
  });
  return lista;
}

Map<StatusItem,List<ItemLocal>> agruparKanban(List<ItemLocal> itens) {
  final grupos = {for (final s in StatusItem.values) s:<ItemLocal>[]};
  for (final i in itens) {
    grupos[StatusItem.fromCode(i.status)]!.add(i);
  }
  return grupos;
}

class SeletorVisaoBiblioteca extends StatelessWidget {
  const SeletorVisaoBiblioteca({super.key, required this.visao, required this.onMudar});
  final VisaoBiblioteca visao;
  final ValueChanged<VisaoBiblioteca> onMudar;
  @override
  Widget build(BuildContext context) => PopupMenuButton<VisaoBiblioteca>(
    tooltip: 'Visualização da biblioteca',
    initialValue: visao, onSelected: onMudar,
    itemBuilder: (context) => [for(final v in VisaoBiblioteca.values)
      PopupMenuItem(value:v, child: Row(children:[
        Icon(v.icone), const SizedBox(width: 12), Expanded(child: Text(v.rotulo)),
        if(v == visao) Icon(Icons.check, color: Theme.of(context).colorScheme.primary),
      ]))],
    child: Container(padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 13),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(10),
        border: Border.all(color:Theme.of(context).colorScheme.outline)),
      child: Row(mainAxisSize:MainAxisSize.min,children:[
        Icon(visao.icone,size:20), const SizedBox(width:6),
        Text(visao.rotulo,style:Theme.of(context).textTheme.labelLarge),
        const Icon(Icons.arrow_drop_down,size:20),
      ])),
  );
}

class _BarraProgresso extends StatelessWidget {
  const _BarraProgresso({required this.item});
  final ItemLocal item;
  @override
  Widget build(BuildContext context) {
    final f = _progresso(item);
    if(f == null) return const SizedBox.shrink();
    return Row(children:[
      Expanded(child: LinearProgressIndicator(value:f)),
      const SizedBox(width:8),
      Text(_textoProgresso(item),style:Theme.of(context).textTheme.labelSmall),
    ]);
  }
}

class ListaBiblioteca extends StatelessWidget {
  const ListaBiblioteca({super.key,required this.itens,required this.onAbrir});
  final List<ItemLocal> itens;
  final ValueChanged<String> onAbrir;
  @override
  Widget build(BuildContext context) => ListView.separated(
    padding: const EdgeInsets.fromLTRB(16,12,16,24), itemCount:itens.length,
    separatorBuilder:(_,_)=>const SizedBox(height:8),
    itemBuilder:(context,n){
      final i=itens[n];
      return Card(child:Padding(padding:const EdgeInsets.symmetric(vertical:5),
        child:ListTile(leading:CapaItem(tipo:i.tipo),
          title:Text(i.titulo,maxLines:2,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.titleMedium),
          subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('${TipoItem.values.byName(i.tipo).rotulo} · ${StatusItem.fromCode(i.status).rotulo}',
              style:Theme.of(context).textTheme.bodySmall),
            if(_progresso(i)!=null) ...[const SizedBox(height:8),_BarraProgresso(item:i)],
          ]),
          trailing:const Icon(Icons.chevron_right),onTap:()=>onAbrir(i.id))));
    });
}

class EstanteBiblioteca extends StatelessWidget {
  const EstanteBiblioteca({super.key,required this.itens,required this.onAbrir});
  final List<ItemLocal> itens;
  final ValueChanged<String> onAbrir;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder:(context,limites){
    final escala=MediaQuery.textScalerOf(context).scale(14)/14;
    final larguraMin=140*math.max(1.0,escala);
    final colunas=((limites.maxWidth-32+10)/(larguraMin+10)).floor().clamp(1,6).toInt();
    return GridView.builder(padding:const EdgeInsets.fromLTRB(16,12,16,24),
      gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:colunas,
        crossAxisSpacing:10,mainAxisSpacing:10,mainAxisExtent: (226+math.max(0.0,escala-1)*130).toDouble()),
      itemCount:itens.length,itemBuilder:(context,n){
        final i=itens[n], tema=Theme.of(context);
        return Card(clipBehavior:Clip.antiAlias,child:InkWell(onTap:()=>onAbrir(i.id),
          child:Padding(padding:const EdgeInsets.all(10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,
            children:[
              Align(alignment:Alignment.center,child:CapaItem(tipo:i.tipo,largura:64)),
              const SizedBox(height:8),
              Expanded(child:Text(i.titulo,maxLines:3,overflow:TextOverflow.ellipsis,style:tema.textTheme.titleMedium)),
              Text(TipoItem.values.byName(i.tipo).rotulo,maxLines:1,overflow:TextOverflow.ellipsis,style:tema.textTheme.bodySmall),
              Text(StatusItem.fromCode(i.status).rotulo,maxLines:1,overflow:TextOverflow.ellipsis,
                style:tema.textTheme.labelSmall?.copyWith(color:tema.colorScheme.onSurfaceVariant)),
              if(_progresso(i)!=null) ...[const SizedBox(height:6),_BarraProgresso(item:i)],
            ]))));
      });
  });
}

class TabelaBiblioteca extends StatefulWidget {
  const TabelaBiblioteca({super.key,required this.itens,required this.onAbrir});
  final List<ItemLocal> itens;
  final ValueChanged<String> onAbrir;
  @override
  State<TabelaBiblioteca> createState()=>_TabelaBibliotecaState();
}
class _TabelaBibliotecaState extends State<TabelaBiblioteca> {
  ColunaBiblioteca coluna=ColunaBiblioteca.titulo;
  bool crescente=true;
  static const nomes=['Título','Tipo','Estado','Progresso'];
  static const larguras=[4,2,2,2];
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder:(context,limites){
    final tema=Theme.of(context);
    final itens=ordenarBiblioteca(widget.itens,coluna,crescente:crescente);
    final escala=MediaQuery.textScalerOf(context).scale(14)/14;
    return Padding(padding:const EdgeInsets.fromLTRB(16,8,16,16),
      child:SingleChildScrollView(scrollDirection:Axis.horizontal,
        child:SizedBox(width:math.max(limites.maxWidth-32,660*math.max(1.0,escala)),
          height:math.max(0.0,limites.maxHeight-24),child:Column(children:[
            Material(color:tema.colorScheme.secondaryContainer,borderRadius:BorderRadius.circular(8),
              child:Row(children:[
                for(final (i,c) in ColunaBiblioteca.values.indexed)
                  Expanded(flex:larguras[i],child:TextButton(onPressed:()=>setState((){
                    if(coluna==c) { crescente=!crescente; } else { coluna=c; crescente=true; }
                  }),child:Row(children:[
                    Expanded(child:Text(nomes[i],style:TextStyle(color:tema.colorScheme.onSecondaryContainer))),
                    if(coluna==c) Icon(crescente?Icons.arrow_upward:Icons.arrow_downward,size:16,
                      color:tema.colorScheme.onSecondaryContainer),
                  ]))),
              ])),
            Expanded(child:ListView.separated(primary:false,itemCount:itens.length,
              separatorBuilder:(_,_)=>const Divider(height:1),
              itemBuilder:(context,n){
                final i=itens[n];
                final textos=[i.titulo,TipoItem.values.byName(i.tipo).rotulo,
                  StatusItem.fromCode(i.status).rotulo,_textoProgresso(i)];
                return Material(color:tema.colorScheme.surface,child:InkWell(onTap:()=>widget.onAbrir(i.id),
                  child:Row(children:[
                    for(final (j,txt) in textos.indexed) Expanded(flex:larguras[j],
                      child:Padding(padding:const EdgeInsets.symmetric(horizontal:12,vertical:14),
                        child:Text(txt,maxLines:3,overflow:TextOverflow.ellipsis,
                          style:j==0?tema.textTheme.titleSmall:tema.textTheme.bodySmall))),
                  ])));
              })),
          ]))));
  });
}

class KanbanBiblioteca extends StatelessWidget {
  const KanbanBiblioteca({super.key,required this.itens,required this.onAbrir,required this.onMover});
  final List<ItemLocal> itens;
  final ValueChanged<String> onAbrir;
  final void Function(ItemLocal,StatusItem) onMover;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder:(context,limites){
    final grupos=agruparKanban(itens);
    final tema=Theme.of(context);
    final largura=math.min(300.0,math.max(180.0,limites.maxWidth-48));
    return ListView.separated(scrollDirection:Axis.horizontal,
      padding:const EdgeInsets.fromLTRB(16,12,16,24),itemCount:StatusItem.values.length,
      separatorBuilder:(_,_)=>const SizedBox(width:12),
      itemBuilder:(context,n){
        final estado=StatusItem.values[n], lista=grupos[estado]!;
        return Container(width:largura,
          decoration:BoxDecoration(color:tema.colorScheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(12)),
          padding:const EdgeInsets.all(10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Padding(padding:const EdgeInsets.fromLTRB(4,4,4,12),child:Row(children:[
              Expanded(child:Text(estado.rotulo,style:tema.textTheme.titleMedium)),
              Text('${lista.length}',style:tema.textTheme.labelLarge),
            ])),
            Expanded(child:lista.isEmpty?Center(child:Text('Nenhum item',style:tema.textTheme.bodySmall))
              :ListView.builder(primary:false,itemCount:lista.length,itemBuilder:(context,i){
                final item=lista[i];
                return Card(child:InkWell(borderRadius:BorderRadius.circular(12),onTap:()=>onAbrir(item.id),
                  child:Padding(padding:const EdgeInsets.fromLTRB(10,10,2,10),child:Row(
                    crossAxisAlignment:CrossAxisAlignment.start,children:[
                      CapaItem(tipo:item.tipo,largura:30),const SizedBox(width:10),
                      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                        Text(item.titulo,maxLines:4,overflow:TextOverflow.ellipsis,style:tema.textTheme.titleMedium),
                        const SizedBox(height:4),Text(TipoItem.values.byName(item.tipo).rotulo,style:tema.textTheme.bodySmall),
                        if(_progresso(item)!=null) ...[const SizedBox(height:8),_BarraProgresso(item:item)],
                      ])),
                      PopupMenuButton<StatusItem>(tooltip:'Mover para…',icon:const Icon(Icons.more_horiz),
                        onSelected:(s)=>onMover(item,s),itemBuilder:(_)=>[
                          for(final s in StatusItem.values) if(s!=estado)
                            PopupMenuItem(value:s,child:Text('Mover para: ${s.rotulo}')),
                        ]),
                    ]))));
              })),
          ]));
      });
  });
}
