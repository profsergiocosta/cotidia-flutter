// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../core/ui/editor_layout.dart';
import '../biblioteca/metadados_bibliograficos.dart';
import '../biblioteca/regras_item.dart';
import '../biblioteca/visualizacoes.dart';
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
  final controladorBusca = TextEditingController();
  @override
  void dispose() {
    controladorBusca.dispose();
    super.dispose();
  }
  String busca = '';
  bool apenasNovos = false;
  bool _corresponde(EntradaBibliografia e) {
    if (apenasNovos && !e.nova) return false;
    final d = e.item;
    final autores = autoresMeta(d['autores']).map(nomeAutor).join(' ');
    final texto = normalizarBuscaBiblioteca([d['titulo'], autores, d['doi'] ?? '', d['isbn'] ?? '', d['ano'] ?? ''].join(' '));
    return normalizarBuscaBiblioteca(busca).split(' ').every(texto.contains);
  }
  @override
  Widget build(BuildContext context){
    final novas=widget.entradas.where((e)=>e.nova).length;
    final visiveis = widget.entradas.where(_corresponde).toList();
    final novosVisiveis = visiveis.where((e) => e.nova).map((e) => e.item['ref'] as String).toSet();
    return Scaffold(appBar:AppBar(title:const Text('Prévia da bibliografia')),
      bottomNavigationBar:BarraSalvarEditor(rotulo:selecionados.length == 1 ? 'Importar 1 item' : 'Importar ${selecionados.length} itens',
        onPressed:selecionados.isEmpty?null:()=>Navigator.pop(context,
          widget.entradas.where((e)=>selecionados.contains(e.item['ref'])).map((e)=>e.item).toList())),
      body:SafeArea(top:false,child:ListView.builder(
        itemCount: visiveis.isEmpty ? 2 : visiveis.length + 1,
        itemBuilder: (ctx, i) {
        if (i == 0) {
          return Padding(padding:const EdgeInsets.fromLTRB(16,12,16,4),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(widget.arquivo,style:Theme.of(context).textTheme.titleMedium),
          Text('$novas disponíveis · ${widget.entradas.length-novas} repetidos ou já existentes'),
          const Text('Os dados existentes não serão sobrescritos. Nada será enviado à internet.'),
          if(widget.avisos.isNotEmpty) TextButton.icon(icon:const Icon(Icons.info_outline),
            label:Text('Ver avisos (${widget.avisos.length})'),onPressed:()=>showDialog<void>(context:context,
              builder:(ctx)=>AlertDialog(title:const Text('Avisos da leitura'),
                content:SingleChildScrollView(child:Text(widget.avisos.join('\n\n'))),
                actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Fechar'))]))),
          TextField(controller: controladorBusca, decoration: const InputDecoration(hintText: 'Buscar título, autor ou identificador', prefixIcon: Icon(Icons.search)),
            onChanged: (v) => setState(() => busca = v)),
          Wrap(spacing:8, crossAxisAlignment: WrapCrossAlignment.center, children:[
            FilterChip(label: const Text('Somente novos'), selected: apenasNovos,
              onSelected: (v) => setState(() => apenasNovos = v)),
            TextButton(onPressed:novosVisiveis.difference(selecionados).isEmpty?null:()=>setState(()=>selecionados.addAll(novosVisiveis)),
              child:const Text('Selecionar visíveis')),
            TextButton(onPressed:novosVisiveis.intersection(selecionados).isEmpty?null:()=>setState(()=>selecionados.removeAll(novosVisiveis)),
              child:const Text('Desmarcar visíveis')),
          ]),
          Text('${visiveis.length} visíveis · ${selecionados.length} selecionados no total'),
        ]));
        }
        if (visiveis.isEmpty) {
          return const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Nenhum resultado para os filtros.')));
        }
          final e=visiveis[i-1],d=e.item;
          final autores=autoresMeta(d['autores']).map(nomeAutor).join(', ');
          final detalhes=[TipoItem.values.byName(d['tipo'] as String).rotulo,
            if(d['ano']!=null)d['ano'].toString(),if(autores.isNotEmpty)autores,
            if(d['doi']!=null)'DOI: ${d['doi']}',if(d['isbn']!=null)'ISBN: ${d['isbn']}',
            if(e.motivo!=null)e.motivo!,
          ].join(' · ');
          final id=d['ref'] as String;
          return CheckboxListTile(key: ValueKey(id), value:selecionados.contains(id),title:Text(d['titulo'] as String),
            subtitle:Text(detalhes),onChanged:e.nova?(v)=>setState((){
              if(v==true){selecionados.add(id);}else{selecionados.remove(id);}
            }):null);
        })),
    );
  }
}
