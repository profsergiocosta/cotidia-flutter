// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/database/app_database.dart';

class PrazoItem extends ConsumerWidget {
  const PrazoItem({super.key,required this.item});
  final ItemLocal item;
  @override
  Widget build(BuildContext context,WidgetRef ref){
    final hoje=ref.watch(diaAtualProvider).value??DateTime.now();
    final dia=DateTime.tryParse(item.terminarAte??'');
    final restante=item.total==null?null:(item.total!-(item.posicao??0)).clamp(0,item.total!);
    final dias=dia==null?null:DateTime.utc(dia.year,dia.month,dia.day)
      .difference(DateTime.utc(hoje.year,hoje.month,hoje.day)).inDays;
    final repo=ref.watch(bibliotecaProvider);
    String? ritmo;
    if(dias!=null&&item.status!='concluido'){
      if(dias<0){
        ritmo='Prazo vencido';
      }else if(restante!=null&&restante>0){
        final unidade=item.medida=='percentual'?'pontos percentuais':item.medida.isEmpty?'unidades':item.medida;
        ritmo='Faltam $restante $unidade. Ritmo: ${(restante/(dias+1)).ceil()} por dia.';
      }else{
        ritmo=dias==0?'Terminar hoje':'Faltam $dias dias';
      }
    }
    Future<void> salvar(DateTime? d)async{
      try{await repo.definirPrazo(item.id,d);}catch(_){
        if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Não foi possível salvar o prazo.')));
      }
    }
    return Card(child:ListTile(
      leading:const Icon(Icons.event_outlined),title:Text(dia==null?'Definir prazo':'Prazo: ${item.terminarAte!.split('-').reversed.join('/')}'),
      subtitle:ritmo==null?null:Text(ritmo),
      trailing:dia==null?const Icon(Icons.chevron_right):IconButton(tooltip:'Remover prazo',icon:const Icon(Icons.close),onPressed:()=>salvar(null)),
      onTap:()async{
        final inicio=DateTime(2000),fim=DateTime(2100,12,31);
        final inicial=dia!=null&&!dia.isBefore(inicio)&&!dia.isAfter(fim)?dia:hoje;
        final d=await showDatePicker(context:context,initialDate:inicial,firstDate:inicio,lastDate:fim);
        if(d!=null&&context.mounted) await salvar(d);
      }));
  }
}
