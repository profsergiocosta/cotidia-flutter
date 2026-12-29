// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../features/caderno/anotacoes_repository.dart';

List<String> sugestoesTopicos(String texto, Iterable<String> existentes) {
  final partes=texto.split(',');
  final selecionados=partes.map((t)=>t.trim().toLowerCase()).where((t)=>t.isNotEmpty).toSet();
  final busca=partes.last.trim().toLowerCase();
  if(busca.isNotEmpty) selecionados.remove(busca);
  final lista=existentes.map((t)=>t.trim().toLowerCase()).where((t)=>
    t.isNotEmpty&&!selecionados.contains(t)&&t.contains(busca)&&t!=busca).toSet().toList()..sort();
  return lista.take(6).toList();
}

class CampoTopicos extends ConsumerStatefulWidget {
  const CampoTopicos({super.key,required this.controller});
  final TextEditingController controller;
  @override
  ConsumerState<CampoTopicos> createState()=>_CampoTopicosState();
}

class _CampoTopicosState extends ConsumerState<CampoTopicos> {
  final foco=FocusNode();
  @override
  void initState(){super.initState();foco.addListener(_mudou);widget.controller.addListener(_mudou);}
  void _mudou(){if(mounted)setState((){});}
  @override
  void dispose(){widget.controller.removeListener(_mudou);foco.removeListener(_mudou);foco.dispose();super.dispose();}
  void _adicionar(String nome){
    final partes=widget.controller.text.split(',')..removeLast();
    final novos=[...partes.map((p)=>p.trim()).where((p)=>p.isNotEmpty),nome];
    final texto='${novos.join(', ')}, ';
    widget.controller.value=TextEditingValue(text:texto,selection:TextSelection.collapsed(offset:texto.length));
  }
  @override
  Widget build(BuildContext context){
    final sugestoes=foco.hasFocus?sugestoesTopicos(widget.controller.text,[
      for(final c in ref.watch(cartoesProvider).value??[]) ...c.topicos,
      for(final n in ref.watch(anotacoesProvider).value??[]) ...topicosAnotacao(n),
    ]):<String>[];
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      TextField(controller:widget.controller,focusNode:foco,decoration:const InputDecoration(
        labelText:'Tópicos',helperText:'Separe por vírgulas')),
      if(sugestoes.isNotEmpty) Wrap(spacing:6,runSpacing:4,children:[
        for(final nome in sugestoes) ActionChip(label:Text(nome),onPressed:()=>_adicionar(nome)),
      ]),
    ]);
  }
}
