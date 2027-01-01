// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../core/ui/editor_layout.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/database/app_database.dart';
import '../../core/ui/identidade.dart';
import '../biblioteca/regras_item.dart';
import '../biblioteca/visualizacoes.dart';
import '../estudo/cronometro_widget.dart';
import 'colecoes_repository.dart';
import '../caderno/caderno_screen.dart';

Future<void> _executar(BuildContext context, Future<void> Function() acao) async {
  try {
    await acao();
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
        e is FormatException ? e.message : 'Não foi possível atualizar a coleção.')));
    }
  }
}

Future<bool> _confirmar(BuildContext context, String titulo, String texto) async =>
  await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
    title: Text(titulo), content: Text(texto), actions: [
      TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('Cancelar')),
      FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('Remover')),
    ])) ?? false;

Future<void> _editarColecao(BuildContext context, ColecoesRepository repo, [ColecaoLocal? c]) async {
  var nome = c?.nome ?? '', descricao = c?.descricao ?? '';
  final form = GlobalKey<FormState>();
  final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
    title: Text(c == null ? 'Nova coleção' : 'Editar coleção'), scrollable: true,
    content: Form(key: form, child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextFormField(initialValue: nome, maxLength: 200, autofocus: c == null,
        decoration: const InputDecoration(labelText: 'Nome'),
        validator: (v) => (v ?? '').trim().isEmpty ? 'Informe o nome' : null, onChanged: (v) => nome = v),
      TextFormField(initialValue: descricao, minLines: 2, maxLines: 5,
        decoration: const InputDecoration(labelText: 'Descrição (opcional)'), onChanged: (v) => descricao = v),
    ])),
    actions: [
      TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('Cancelar')),
      FilledButton(onPressed: () { if (form.currentState!.validate()) Navigator.pop(ctx,true); },
        child: const Text('Salvar')),
    ]));
  if (ok == true && context.mounted) {
    await _executar(context, () async { await repo.salvar(id:c?.id,nome:nome,descricao:descricao); });
  }
}

Future<void> adicionarItemAColecao(BuildContext context, WidgetRef ref, String itemId) async {
  final repo = ref.read(colecoesRepositoryProvider);
  final cs = await repo.listar();
  if (!context.mounted) return;
  final disponiveis = cs.where((c) => !c.pertence(itemId)).toList();
  if (disponiveis.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(cs.isEmpty
      ? 'Crie uma coleção na Biblioteca.' : 'Este item já está em todas as coleções.')));
    return;
  }
  disponiveis.sort((a,b) => normalizarBuscaBiblioteca(a.nome).compareTo(normalizarBuscaBiblioteca(b.nome)));
  String busca = '';
  final id = await showDialog<String>(context: context, builder: (ctx) => StatefulBuilder(
    builder: (ctx, alterar) {
      final visiveis = disponiveis.where((c) => normalizarBuscaBiblioteca(c.nome).contains(busca)).toList();
      return AlertDialog(title: const Text('Adicionar à coleção'),
        content: SizedBox(width: double.maxFinite, height: 320, child: Column(children: [
          TextField(decoration: const InputDecoration(hintText: 'Buscar coleção', prefixIcon: Icon(Icons.search)),
            onChanged: (v) => alterar(() => busca = normalizarBuscaBiblioteca(v))),
          const SizedBox(height: 8),
          Expanded(child: visiveis.isEmpty ? const Center(child: Text('Nenhuma coleção encontrada.'))
            : ListView.builder(itemCount: visiveis.length, itemBuilder: (_,n) {
                final c = visiveis[n];
                return ListTile(title: Text(c.nome), onTap: () => Navigator.pop(ctx,c.id));
              })),
        ])),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar'))]);
    }));
  if (id != null && context.mounted) {
    await _executar(context, () async {
      await repo.adicionar(id,[itemId]);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Item adicionado à coleção.')));
      }
    });
  }
}

class ColecoesScreen extends ConsumerWidget {
  const ColecoesScreen({super.key, required this.onAbrirItem});
  final ValueChanged<String> onAbrirItem;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(colecoesRepositoryProvider);
    final itens = ref.watch(itensProvider(false)).value ?? [];
    final sessoes = ref.watch(todasSessoesProvider).value ?? [];
    final hoje = ref.watch(diaAtualProvider).value ?? DateTime.now();
    final inicio = dataCivil(DateTime(hoje.year,hoje.month,hoje.day-hoje.weekday+1));
    return ref.watch(colecoesProvider).when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_,_) => const Center(child: Text('Não foi possível carregar as coleções.')),
      data: (cs) => ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          Expanded(child: Text('${cs.length} ${cs.length == 1 ? 'coleção' : 'coleções'}',
            style: Theme.of(context).textTheme.titleMedium)),
          FilledButton.icon(onPressed: () => _editarColecao(context,repo),
            icon: const Icon(Icons.add), label: const Text('Nova coleção')),
        ]),
        const SizedBox(height: 12),
        if (cs.isEmpty) const EstadoVazio(icone: Icons.folder_outlined, titulo: 'Organize seus estudos',
          mensagem: 'Agrupe itens por assunto, projeto ou trilha de aprendizagem.'),
        for (final c in cs) Card(child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => ColecaoDetalhe(id:c.id,onAbrirItem:onAbrirItem))),
          child: Padding(padding: const EdgeInsets.all(14), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.folder_outlined,color:Theme.of(context).colorScheme.primary),
                const SizedBox(width: 9),
                Expanded(child: Text(c.nome,style:Theme.of(context).textTheme.titleLarge)),
                const Icon(Icons.chevron_right),
              ]),
              if(c.descricao.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(c.descricao,maxLines:2,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.bodySmall),
              ],
              const SizedBox(height: 10),
              Text('${itens.where((i)=>c.pertence(i.id)).length} itens · ${c.secoes.length} seções',style:Theme.of(context).textTheme.bodySmall),
              Text('${sessoes.where((s)=>c.pertence(s.itemId) && s.data.compareTo(inicio)>=0 && s.data.compareTo(dataCivil(hoje))<=0).fold<int>(0,(n,s)=>n+s.minutos)} min nesta semana',
                style:Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              _ProgressoColecao(c:c,itens:itens),
            ])))),
      ]),
    );
  }
}

class _ProgressoColecao extends StatelessWidget {
  const _ProgressoColecao({required this.c, required this.itens});
  final ColecaoLocal c;
  final List<ItemLocal> itens;
  @override
  Widget build(BuildContext context) {
    final p = c.progresso(itens);
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('${p.concluidos} de ${p.total} concluídos',style:Theme.of(context).textTheme.labelMedium),
      const SizedBox(height:5),
      LinearProgressIndicator(value:p.total==0?0:p.concluidos/p.total),
    ]);
  }
}

Future<void> _adicionarItens(BuildContext context, ColecoesRepository repo, ColecaoLocal c, List<ItemLocal> itens,
    {Map<String,List<String>> autores = const {}}) async {
  final disponiveis = itens.where((i) => !c.pertence(i.id)).toList();
  ordenarBiblioteca(disponiveis, OrdenacaoBiblioteca.titulo);
  final escolhidos = <String>{};
  var busca = '';
  final ids = await mostrarPainelInferior<List<String>>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,alterar){
    final visiveis = disponiveis.where((i) => correspondeBuscaBiblioteca(i,busca,autores:autores[i.id] ?? [])).toList();
    return Padding(
      padding:EdgeInsets.fromLTRB(16,0,16,16+MediaQuery.viewInsetsOf(ctx).bottom),
      child:SizedBox(height:MediaQuery.sizeOf(ctx).height*.65,child:Column(children:[
        Text('Adicionar itens',style:Theme.of(ctx).textTheme.headlineSmall),
        const SizedBox(height:8),
        TextField(decoration:const InputDecoration(hintText:'Título, autor, DOI ou ISBN',prefixIcon:Icon(Icons.search)),
          onChanged:(v)=>alterar(()=>busca=normalizarBuscaBiblioteca(v))),
        Expanded(child:visiveis.isEmpty
          ? Center(child:Text(disponiveis.isEmpty ? 'Todos os itens disponíveis já estão nesta coleção.' : 'Nenhum item encontrado.'))
          : ListView.builder(itemCount:visiveis.length,itemBuilder:(_,n){
              final i=visiveis[n];
              return CheckboxListTile(value:escolhidos.contains(i.id),title:Text(i.titulo,maxLines:2,overflow:TextOverflow.ellipsis),
                subtitle:(autores[i.id] ?? []).isEmpty?null:Text(autores[i.id]!.join(', '),maxLines:1,overflow:TextOverflow.ellipsis),
                onChanged:(v)=>alterar(()=>v==true?escolhidos.add(i.id):escolhidos.remove(i.id)));
            })),
        SizedBox(width:double.infinity,child:FilledButton(onPressed:escolhidos.isEmpty?null:()=>Navigator.pop(ctx,escolhidos.toList()),
          child:Text('Adicionar (${escolhidos.length})'))),
      ])));
    }));
  if(ids!=null && context.mounted) {
    await _executar(context,()=>repo.adicionar(c.id,ids));
  }
}

String _data(String? iso) => iso == null ? '' : iso.split('-').reversed.join('/');

Future<void> _editarSecao(BuildContext context,ColecoesRepository repo,ColecaoLocal c,[SecaoColecao? s]) async {
  var nome=s?.nome??'', ate=s?.ate;
  final hoje=DateTime.now();
  final minimo=DateTime(hoje.year,hoje.month,hoje.day);
  final form=GlobalKey<FormState>();
  final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,alterar)=>AlertDialog(
    title:Text(s==null?'Nova seção':'Editar seção'),scrollable:true,
    content:Form(key:form,child:Column(mainAxisSize:MainAxisSize.min,children:[
      TextFormField(initialValue:nome,maxLength:200,decoration:const InputDecoration(labelText:'Nome'),
        validator:(v)=>(v??'').trim().isEmpty?'Informe o nome':null,onChanged:(v)=>nome=v),
      ListTile(contentPadding:EdgeInsets.zero,title:Text(ate==null?'Concluir até (opcional)':_data(ate)),
        leading:const Icon(Icons.event_outlined),onTap:() async {
          final atual=DateTime.tryParse(ate??'');
          final maximo=DateTime(2100);
          final d=await showDatePicker(context:ctx,firstDate:minimo,lastDate:maximo,
            initialDate:atual!=null&&!atual.isBefore(minimo)&&!atual.isAfter(maximo)?atual:minimo);
          if(d!=null&&ctx.mounted) {
            alterar(()=>ate=dataCivil(d));
          }
        },trailing:ate==null?null:IconButton(tooltip:'Remover data',icon:const Icon(Icons.close),onPressed:()=>alterar(()=>ate=null))),
    ])),
    actions:[
      TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancelar')),
      FilledButton(onPressed:(){if(form.currentState!.validate()) Navigator.pop(ctx,true);},child:const Text('Salvar')),
    ])));
  if(ok==true&&context.mounted) {
    await _executar(context,()=>repo.salvarSecao(c.id,anterior:s?.nome,nome:nome,ate:ate));
  }
}

Future<void> _editarEntrada(BuildContext context,ColecoesRepository repo,ColecaoLocal c,EntradaColecao e) async {
  String? secao=c.secoes.any((s)=>s.nome==e.secao)?e.secao:null;
  var nota=e.nota;
  final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
    title:const Text('Organizar item'),scrollable:true,
    content:Column(mainAxisSize:MainAxisSize.min,children:[
      DropdownButtonFormField<String>(isExpanded:true,initialValue:secao??'',decoration:const InputDecoration(labelText:'Seção'),
        items:[const DropdownMenuItem(value:'',child:Text('Sem seção')),
          for(final s in c.secoes) DropdownMenuItem(value:s.nome,child:Text(s.nome,overflow:TextOverflow.ellipsis))],
        onChanged:(v)=>secao=v==null||v.isEmpty?null:v),
      const SizedBox(height:12),
      TextFormField(initialValue:nota,minLines:3,maxLines:6,decoration:const InputDecoration(labelText:'Nota na coleção'),onChanged:(v)=>nota=v),
    ]),actions:[
      TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancelar')),
      FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Salvar')),
    ]));
  if(ok==true&&context.mounted) {
    await _executar(context,()=>repo.editarEntrada(c.id,e.itemId,secao:secao,nota:nota));
  }
}

class ColecaoDetalhe extends ConsumerWidget {
  const ColecaoDetalhe({super.key,required this.id,required this.onAbrirItem});
  final String id;
  final ValueChanged<String> onAbrirItem;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo=ref.watch(colecoesRepositoryProvider);
    final itens=ref.watch(itensProvider(false)).value??[];
    final porId={for(final i in itens)i.id:i};
    final cs=ref.watch(colecoesProvider);
    return cs.when(
      loading:()=>Scaffold(appBar:AppBar(),body:const Center(child:CircularProgressIndicator())),
      error:(_,_)=>Scaffold(appBar:AppBar(),body:const Center(child:Text('Não foi possível abrir a coleção.'))),
      data:(lista){
        final achou=lista.where((c)=>c.id==id).toList();
        if(achou.isEmpty) return Scaffold(appBar:AppBar(),body:const Center(child:Text('Coleção não encontrada.')));
        final c=achou.single;
        final nNotas=(ref.watch(anotacoesProvider).value??[]).where((n)=>n.colecaoId==c.id).length;
        final nCartoes=(ref.watch(cartoesProvider).value??[]).where((n)=>n.cartao.colecaoId==c.id).length;
        void caderno(int aba)=>Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>Scaffold(
          appBar:AppBar(title:Text(c.nome)),body:Column(children:[const FaixaCronometro(),Expanded(child:CadernoScreen(colecaoId:c.id,abaInicial:aba))]))));
        final visiveis=c.entradas.where((e)=>porId.containsKey(e.itemId)).toList();
        final nomes=c.secoes.map((s)=>s.nome.toLowerCase()).toSet();
        return Scaffold(appBar:AppBar(title:Text(c.nome),actions:[
          IconButton(tooltip:'Editar coleção',icon:const Icon(Icons.edit_outlined),onPressed:()=>_editarColecao(context,repo,c)),
          PopupMenuButton<String>(tooltip:'Mais opções da coleção',onSelected:(_)async{
            if(await _confirmar(context,'Excluir coleção?','Itens, sessões, cartões e anotações permanecerão no aplicativo. Os vínculos com esta coleção serão removidos.')&&context.mounted){
              await _executar(context,()async{
                await repo.excluir(c.id);
                if(context.mounted) Navigator.pop(context);
              });
            }
          },itemBuilder:(_)=>const[PopupMenuItem(value:'excluir',child:Text('Excluir coleção'))]),
        ]),body:SafeArea(top:false,child:Column(children:[const FaixaCronometro(),Expanded(child:ListView(
          padding:const EdgeInsets.all(16),children:[
            if(c.descricao.isNotEmpty) Text(c.descricao),
            Card(child:Padding(padding:const EdgeInsets.all(14),child:_ProgressoColecao(c:c,itens:itens))),
            Card(child:Column(children:[
              ListTile(leading:const Icon(Icons.note_alt_outlined),title:Text('Anotações ($nNotas)'),trailing:const Icon(Icons.chevron_right),onTap:()=>caderno(1)),
              const Divider(height:1),
              ListTile(leading:const Icon(Icons.style_outlined),title:Text('Cartões ($nCartoes)'),trailing:const Icon(Icons.chevron_right),onTap:()=>caderno(2)),
            ])),
            const SizedBox(height:8),
            Wrap(spacing:8,runSpacing:6,children:[
              FilledButton.icon(onPressed:(){
                final dados = ref.read(dadosProducaoProvider).value;
                _adicionarItens(context,repo,c,itens, autores: {for(final i in itens) i.id: dados?.autores(i.id) ?? const <String>[]});
              },icon:const Icon(Icons.add),label:const Text('Adicionar itens')),
              OutlinedButton.icon(onPressed:()=>_editarSecao(context,repo,c),icon:const Icon(Icons.create_new_folder_outlined),label:const Text('Nova seção')),
            ]),
            const SizedBox(height:12),
            for(final secao in <SecaoColecao?>[null,...c.secoes]) ...[
              if(secao!=null || visiveis.any((e)=>!nomes.contains(e.secao?.toLowerCase()))) Row(children:[
                Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Text(secao?.nome??'Sem seção',style:Theme.of(context).textTheme.titleMedium),
                  if(secao?.ate!=null) Text('Até ${_data(secao!.ate)}',style:Theme.of(context).textTheme.bodySmall),
                ])),
                if(secao!=null) PopupMenuButton<String>(tooltip:'Opções da seção',onSelected:(acao)async{
                  if(acao=='editar'){
                    await _editarSecao(context,repo,c,secao);
                  }else if(await _confirmar(context,'Remover seção?','Os itens ficam na coleção, sem seção.')&&context.mounted){
                    await _executar(context,()=>repo.excluirSecao(c.id,secao.nome));
                  }
                },itemBuilder:(_)=>const[
                  PopupMenuItem(value:'editar',child:Text('Editar seção')),
                  PopupMenuItem(value:'excluir',child:Text('Remover seção')),
                ]),
              ]),
              for(final e in visiveis.where((e)=>secao==null?!nomes.contains(e.secao?.toLowerCase()):e.secao?.toLowerCase()==secao.nome.toLowerCase()))
                Card(child:ListTile(
                  leading:CapaItem(tipo:porId[e.itemId]!.tipo,titulo:porId[e.itemId]!.titulo,id:e.itemId,largura:32),
                  title:Text(porId[e.itemId]!.titulo,maxLines:2,overflow:TextOverflow.ellipsis),
                  subtitle:Text([StatusItem.fromCode(porId[e.itemId]!.status).rotulo,if(e.nota.isNotEmpty)e.nota].join(' · '),
                    maxLines:3,overflow:TextOverflow.ellipsis),
                  onTap:()=>onAbrirItem(e.itemId),
                  trailing:PopupMenuButton<String>(tooltip:'Opções do item',onSelected:(acao)async{
                    if(acao=='editar'){
                      await _editarEntrada(context,repo,c,e);
                    }else if(acao=='subir'||acao=='descer'){
                      await _executar(context,()=>repo.mover(c.id,e.itemId,acao=='subir'?-1:1));
                    }else if(await _confirmar(context,'Remover item da coleção?','O item permanece na biblioteca.')&&context.mounted){
                      await _executar(context,()=>repo.remover(c.id,e.itemId));
                    }
                  },itemBuilder:(_)=>const[
                    PopupMenuItem(value:'editar',child:Text('Seção e nota')),
                    PopupMenuItem(value:'subir',child:Text('Mover para cima')),
                    PopupMenuItem(value:'descer',child:Text('Mover para baixo')),
                    PopupMenuItem(value:'remover',child:Text('Remover da coleção')),
                  ]))),
            ],
            if(visiveis.isEmpty) const Padding(padding:EdgeInsets.all(16),child:Text('Adicione materiais da biblioteca. Itens arquivados ficam ocultos.')),
          ]))])));
      });
  }
}
