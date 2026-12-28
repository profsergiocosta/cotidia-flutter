// Mantém a API Material do SDK durante a migração para material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/database/app_database.dart';
import '../biblioteca/regras_item.dart';
import '../colecoes/colecoes_repository.dart';
import 'metas_repository.dart';

Future<void> _executar(BuildContext context, Future<void> Function() f) async {
  try { await f(); } catch(e) {
    if(context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(
        e is FormatException?e.message:'Não foi possível salvar a meta.')));
    }
  }
}

Future<MetaSemanal?> _dialogMeta(BuildContext context,MetaSemanal atual,String titulo) async {
  var porMinutos=atual.porMinutos, valor=atual.valor.toString();
  final form=GlobalKey<FormState>();
  return showDialog<MetaSemanal>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,set)=>
    AlertDialog(title:Text(titulo),scrollable:true,content:Form(key:form,child:Column(mainAxisSize:MainAxisSize.min,children:[
      DropdownButtonFormField<bool>(initialValue:porMinutos,decoration:const InputDecoration(labelText:'Unidade'),
        items:const [DropdownMenuItem(value:false,child:Text('Dias por semana')),DropdownMenuItem(value:true,child:Text('Minutos por semana'))],
        onChanged:(v)=>set(()=>porMinutos=v??false)),
      const SizedBox(height:12),
      TextFormField(initialValue:valor,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Meta'),
        onChanged:(v)=>valor=v,validator:(v){
          final n=int.tryParse(v??'');
          return n==null||!MetaSemanal(porMinutos:porMinutos,valor:n).valida?'Informe de 1 a ${porMinutos?10080:7}.':null;
        }),
    ])),actions:[
      TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),
      FilledButton(onPressed:(){if(form.currentState!.validate()) Navigator.pop(ctx,MetaSemanal(porMinutos:porMinutos,valor:int.parse(valor)));},
        child:const Text('Salvar')),
    ])));
}

Future<void> editarMetaGeral(BuildContext context,WidgetRef ref,MetaSemanal atual) async {
  final repo=ref.read(metasRepositoryProvider);
  final m=await _dialogMeta(context,atual,'Meta semanal geral');
  if(m!=null&&context.mounted) await _executar(context,()=>repo.definirGeral(m));
}

String _tipo(String tipo)=>tipo.isEmpty?'Todos os tipos':TipoItem.values.firstWhere((t)=>t.name==tipo,orElse:()=>TipoItem.outro).rotulo;
String _recorte(String chave)=>chave.startsWith('t:')?_tipo(chave.substring(2)):chave.substring(2);

Future<void> _novoRecorte(BuildContext context,MetasRepository repo,List<ColecaoLocal> cs,MetasLocais metas) async {
  final opcoes=<String,String>{for(final t in TipoItem.values) 't:${t.name}':t.rotulo,
    for(final c in cs) 'c:${c.nome}':'Coleção: ${c.nome}'};
  opcoes.removeWhere((k,_)=>metas.recortes.any((m)=>m.chave==k));
  if(opcoes.isEmpty) return;
  var chave=opcoes.keys.first;
  final escolhido=await showDialog<String>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,set)=>AlertDialog(
    title:const Text('Meta por tipo ou coleção'),content:DropdownButtonFormField<String>(
      isExpanded:true,initialValue:chave,items:opcoes.entries.map((e)=>DropdownMenuItem(value:e.key,child:Text(e.value,overflow:TextOverflow.ellipsis))).toList(),
      onChanged:(v)=>set(()=>chave=v??chave)),
    actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),
      FilledButton(onPressed:()=>Navigator.pop(ctx,chave),child:const Text('Continuar'))])));
  if(escolhido==null||!context.mounted) return;
  final m=await _dialogMeta(context,const MetaSemanal(),_recorte(escolhido));
  if(m!=null&&context.mounted) await _executar(context,()=>repo.definirRecorte(escolhido,m));
}

Future<void> _anual(BuildContext context,MetasRepository repo,DateTime hoje,[MetaAnualLocal? original]) async {
  var ano=(original?.ano??hoje.year).toString(), quantidade=(original?.quantidade??12).toString(), tipo=original?.tipo??'';
  final form=GlobalKey<FormState>();
  final m=await showDialog<MetaAnualLocal>(context:context,builder:(ctx)=>AlertDialog(
    title:const Text('Meta anual'),scrollable:true,content:Form(key:form,child:Column(mainAxisSize:MainAxisSize.min,children:[
      TextFormField(initialValue:ano,enabled:original==null,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Ano'),
        onChanged:(v)=>ano=v,validator:(v){final n=int.tryParse(v??'');return n==null||n<2000||n>2100?'Ano de 2000 a 2100':null;}),
      const SizedBox(height:10),
      DropdownButtonFormField<String>(initialValue:tipo,isExpanded:true,decoration:const InputDecoration(labelText:'Tipo de item'),
        items:[const DropdownMenuItem(value:'',child:Text('Todos os tipos')),for(final t in TipoItem.values.where((t)=>t!=TipoItem.pratica)) DropdownMenuItem(value:t.name,child:Text(t.rotulo))],
        onChanged:original!=null?null:(v)=>tipo=v??''),
      const SizedBox(height:10),
      TextFormField(initialValue:quantidade,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Itens a concluir'),
        onChanged:(v)=>quantidade=v,validator:(v){final n=int.tryParse(v??'');return n==null||n<1||n>1000?'Informe de 1 a 1000':null;}),
    ])),actions:[
      TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),
      FilledButton(onPressed:(){if(form.currentState!.validate()) Navigator.pop(ctx,MetaAnualLocal(ano:int.parse(ano),tipo:tipo,quantidade:int.parse(quantidade)));},child:const Text('Salvar')),
    ]));
  if(m!=null&&context.mounted) await _executar(context,()=>repo.definirAnual(m));
}

class MetasPainel extends ConsumerWidget {
  const MetasPainel({super.key});
  @override
  Widget build(BuildContext context,WidgetRef ref){
    final metas=ref.watch(metasProvider).value;
    final ativos=ref.watch(itensProvider(false)).value;
    final arquivados=ref.watch(itensProvider(true)).value;
    final sessoes=ref.watch(todasSessoesProvider).value;
    final cs=ref.watch(colecoesProvider).value;
    final hoje=ref.watch(diaAtualProvider).value??DateTime.now();
    if(metas==null||ativos==null||arquivados==null||sessoes==null||cs==null) return const SizedBox.shrink();
    final itens=[...ativos,...arquivados];
    final repo=ref.watch(metasRepositoryProvider);
    Iterable<SessaoLocal> filtrar(String chave){
      final ids=chave.startsWith('t:')?itens.where((i)=>i.tipo==chave.substring(2)).map((i)=>i.id).toSet():
        cs.where((c)=>c.nome==chave.substring(2)).expand((c)=>c.entradas.map((e)=>e.itemId)).toSet();
      return sessoes.where((s)=>ids.contains(s.itemId));
    }
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[Expanded(child:Text('Metas por tipo e coleção',style:Theme.of(context).textTheme.titleMedium)),
        IconButton(tooltip:'Adicionar meta',onPressed:metas.recortes.length>=5?null:()=>_novoRecorte(context,repo,cs,metas),icon:const Icon(Icons.add))]),
      if(metas.recortes.isEmpty) const Text('Crie uma meta específica para seus estudos.'),
      for(final m in metas.recortes) Card(child:ListTile(
        title:Text(_recorte(m.chave)),subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('${m.meta.realizado(filtrar(m.chave),hoje)} de ${m.meta.valor} ${m.meta.porMinutos?'min':'dias'}'),
          const SizedBox(height:6),LinearProgressIndicator(value:(m.meta.realizado(filtrar(m.chave),hoje)/m.meta.valor).clamp(0.0,1.0).toDouble()),
        ]),
        onTap:()async{
          final nova=await _dialogMeta(context,m.meta,_recorte(m.chave));
          if(nova!=null&&context.mounted) await _executar(context,()=>repo.definirRecorte(m.chave,nova));
        },
        trailing:IconButton(tooltip:'Remover meta',icon:const Icon(Icons.close),onPressed:()=>_executar(context,()=>repo.definirRecorte(m.chave,null))))),
      const SizedBox(height:12),
      Row(children:[Expanded(child:Text('Metas anuais',style:Theme.of(context).textTheme.titleMedium)),
        IconButton(tooltip:'Nova meta anual',onPressed:()=>_anual(context,repo,hoje),icon:const Icon(Icons.add))]),
      if(metas.anuais.isEmpty) const Text('Defina quantos itens deseja concluir no ano.'),
      for(final a in metas.anuais) Card(child:ListTile(
        title:Text('${a.ano} · ${_tipo(a.tipo)}'),
        subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('${a.realizados(itens)} de ${a.quantidade} concluídos'),
          const SizedBox(height:6),LinearProgressIndicator(value:(a.realizados(itens)/a.quantidade).clamp(0.0,1.0).toDouble()),
        ]),
        onTap:()=>_anual(context,repo,hoje,a),
        trailing:IconButton(tooltip:'Remover meta anual',icon:const Icon(Icons.close),onPressed:()=>_executar(context,()=>repo.definirAnual(a,excluir:true))))),
    ]);
  }
}
