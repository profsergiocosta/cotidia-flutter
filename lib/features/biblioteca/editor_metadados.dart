// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'dart:convert';
import '../../core/ui/editor_layout.dart';
import 'metadados_bibliograficos.dart';
import 'regras_item.dart';
import 'cadastro_tipo.dart';

class EditorMetadados extends StatefulWidget {
  const EditorMetadados({super.key, required this.tipo, required this.dados});
  final TipoItem tipo;
  final Map<String,dynamic> dados;
  @override
  State<EditorMetadados> createState() => _EditorMetadadosState();
}

class _EditorMetadadosState extends State<EditorMetadados> {
  final form = GlobalKey<FormState>();
  final campos = <String,TextEditingController>{};
  late final List<Map<String,dynamic>> autores;
  late String categoria, grau;
  late final Map<String,String> rotulos;
  @override
  void initState() {
    super.initState();
    final t = widget.tipo;
    final d = widget.dados;
    autores = autoresMeta(d['autores']);
    categoria = textoMeta(objetoMeta(d['onde'])['categoria']);
    if (!categoriasPublicacao.containsKey(categoria)) categoria = categoriaSugerida(t);
    grau = textoMeta(d['grau']);
    rotulos = {
      if (t != TipoItem.pratica || d['ano'] != null) 'ano':'Ano',
      if (t != TipoItem.livro && t != TipoItem.capitulo || nomeVeiculo(d['onde']).isNotEmpty)
        'onde': switch(t) {
          TipoItem.artigo => 'Periódico ou evento',
          TipoItem.tese => 'Instituição',
          TipoItem.documentacao => 'Organização',
          TipoItem.palestra => 'Evento ou plataforma',
          _ => 'Onde está disponível',
        },
      if ([TipoItem.livro,TipoItem.capitulo,TipoItem.artigo].contains(t) || nomeVeiculo(d['editora']).isNotEmpty) 'editora':'Editora',
      if (t == TipoItem.capitulo || textoMeta(d['titulo_obra']).isNotEmpty) 'titulo_obra':'Título da obra',
      if ([TipoItem.artigo,TipoItem.capitulo].contains(t) || textoMeta(d['volume']).isNotEmpty) 'volume':'Volume',
      if (t == TipoItem.artigo || textoMeta(d['numero']).isNotEmpty) 'numero':'Número',
      if ([TipoItem.artigo,TipoItem.capitulo].contains(t) || textoMeta(d['paginas']).isNotEmpty) 'paginas':'Intervalo de páginas',
      if ([TipoItem.livro,TipoItem.capitulo].contains(t) || textoMeta(d['edicao']).isNotEmpty) 'edicao':'Edição',
      if ([TipoItem.livro,TipoItem.artigo,TipoItem.capitulo,TipoItem.tese].contains(t) || d['paginas_total'] != null)
        'paginas_total':'Número de páginas da obra',
    };
    for (final k in rotulos.keys) {
      campos[k] = TextEditingController(text: valorOriginal(k));
    }
  }
  String valorOriginal(String k) => k == 'onde' || k == 'editora'
    ? nomeVeiculo(widget.dados[k]) : textoMeta(widget.dados[k]);
  bool get mostrarAutores => widget.tipo != TipoItem.pratica || autores.isNotEmpty || autoresMeta(widget.dados['autores']).isNotEmpty;
  String get rotuloAutores => switch(widget.tipo) {
    TipoItem.curso => 'Instrutores',
    TipoItem.palestra => 'Palestrantes',
    TipoItem.podcast => 'Apresentadores',
    TipoItem.repositorio => 'Mantenedores',
    _ => 'Autores',
  };
  Map<String,dynamic> mudancas() {
    final d = widget.dados;
    final resultado = <String,dynamic>{};
    for (final e in campos.entries) {
      final k = e.key, v = e.value.text.trim();
      final mudouCategoria = k == 'onde' && v.isNotEmpty &&
        categoria != (textoMeta(objetoMeta(d[k])['categoria']).isEmpty ? categoriaSugerida(widget.tipo) : objetoMeta(d[k])['categoria']);
      if (v == valorOriginal(k) && !mudouCategoria) continue;
      resultado[k] = v.isEmpty ? null : switch(k) {
        'ano' || 'paginas_total' => int.tryParse(v),
        'onde' || 'editora' => {
          ...objetoMeta(d[k]),'nome':v,'categoria':k == 'editora' ? 'editora' : categoria,
        },
        _ => v,
      };
    }
    if (grau != textoMeta(d['grau'])) resultado['grau'] = grau;
    if (jsonEncode(autores) != jsonEncode(autoresMeta(d['autores']))) resultado['autores'] = autores;
    return resultado;
  }
  @override
  void dispose() {
    for (final c in campos.values) { c.dispose(); }
    super.dispose();
  }
  Future<void> autor([int? indice]) async {
    final inicial = indice == null ? <String,dynamic>{} : autores[indice];
    var nome = textoMeta(inicial['nome']), sobrenome = textoMeta(inicial['sobrenome']),
      orcid = textoMeta(inicial['orcid']);
    final chave = GlobalKey<FormState>();
    final novo = await showDialog<Map<String,dynamic>>(context:context,builder:(ctx) => AlertDialog(
      title:Text(indice == null ? 'Adicionar autor' : 'Editar autor'),
      content:Form(key:chave,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        TextFormField(initialValue:nome,decoration:const InputDecoration(labelText:'Nome'),maxLength:200,onChanged:(v)=>nome=v),
        TextFormField(initialValue:sobrenome,decoration:const InputDecoration(labelText:'Sobrenome ou instituição'),maxLength:200,
          onChanged:(v)=>sobrenome=v,validator:(v)=>(v??'').trim().isEmpty?'Informe o sobrenome ou instituição':null),
        TextFormField(initialValue:orcid,decoration:const InputDecoration(labelText:'ORCID (opcional)'),maxLength:19,
          onChanged:(v)=>orcid=v,validator:(v)=>(v??'').trim().isNotEmpty &&
            !RegExp(r'^\d{4}-\d{4}-\d{4}-\d{3}[\dXx]$').hasMatch(v!.trim())?'Formato inválido':null),
      ]))),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),
        FilledButton(onPressed:(){
          if(chave.currentState!.validate()) { Navigator.pop(ctx,{
            ...inicial,'nome':nome.trim(),'sobrenome':sobrenome.trim(),
            'orcid':orcid.trim().isEmpty?null:orcid.trim().toUpperCase(),
          }); }
        },child:const Text('Aplicar')),
      ],
    ));
    if (!mounted || novo == null) return;
    setState(() { if(indice == null) { autores.add(novo); } else { autores[indice]=novo; } });
  }

  void aplicar() {
    if (!form.currentState!.validate()) return;
    final patch = mudancas();
    try {
      validarEdicaoMeta(patch);
      Navigator.pop(context,patch);
    } on FormatException catch(e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) => ProtegerRascunho(
    campos:campos.values.toList(),temAlteracao:()=>mudancas().isNotEmpty,
    child:Scaffold(
      appBar:AppBar(title:Text(rotuloDetalhesItem(widget.tipo))),
      bottomNavigationBar:BarraSalvarEditor(rotulo:'Aplicar dados',onPressed:aplicar),
      body:SafeArea(top:false,child:Form(key:form,child:ListView(padding:margemEditor,children:[
        const Text('Campos opcionais. As mudanças serão salvas junto com o item.'),
        const SizedBox(height:16),
        if(mostrarAutores) ...[
          Text(rotuloAutores,style:Theme.of(context).textTheme.titleMedium),
          for(var i=0;i<autores.length;i++)
            ListTile(contentPadding:EdgeInsets.zero,title:Text(nomeAutor(autores[i])),
              subtitle:textoMeta(autores[i]['orcid']).isEmpty?null:Text(textoMeta(autores[i]['orcid'])),
              onTap:()=>autor(i),
              trailing:Row(mainAxisSize:MainAxisSize.min,children:[
                IconButton(tooltip:'Mover autor para cima',onPressed:i==0?null:()=>setState((){
                  final a=autores.removeAt(i);autores.insert(i-1,a);
                }),icon:const Icon(Icons.arrow_upward)),
                IconButton(tooltip:'Remover autor',onPressed:()=>setState(()=>autores.removeAt(i)),icon:const Icon(Icons.close)),
              ])),
          OutlinedButton.icon(onPressed:autores.length>=200?null:()=>autor(),icon:const Icon(Icons.person_add_alt),label:const Text('Adicionar autor')),
          const SizedBox(height:16),
        ],
        for(final e in rotulos.entries) ...[
          TextFormField(controller:campos[e.key],decoration:InputDecoration(labelText:e.value),
            keyboardType:e.key=='ano'||e.key=='paginas_total'?TextInputType.number:TextInputType.text,
            validator:(v){
              final s=(v??'').trim();
              if(s.isEmpty || s==valorOriginal(e.key))return null;
              if(e.key=='ano'||e.key=='paginas_total'){
                final n=int.tryParse(s);
                if(n==null||n<1||n>(e.key=='ano'?3000:100000))return 'Informe um inteiro válido';
              }else{
                final max=e.key=='titulo_obra'?500:e.key=='onde'||e.key=='editora'?300:30;
                if(s.length>max)return 'Até $max caracteres';
              }
              return null;
            }),
          const SizedBox(height:12),
          if(e.key=='onde') ...[
            DropdownButtonFormField<String>(initialValue:categoria,
              decoration:const InputDecoration(labelText:'Categoria da publicação'),
              items:[for(final c in categoriasPublicacao.entries) DropdownMenuItem(value:c.key,child:Text(c.value))],
              onChanged:(v)=>setState(()=>categoria=v??categoria)),
            const SizedBox(height:12),
          ],
        ],
        if(widget.tipo==TipoItem.tese || grau.isNotEmpty) DropdownButtonFormField<String>(
          initialValue:grau,decoration:const InputDecoration(labelText:'Grau acadêmico'),
          items:[const DropdownMenuItem(value:'',child:Text('Não informado')),
            const DropdownMenuItem(value:'mestrado',child:Text('Mestrado (dissertação)')),
            const DropdownMenuItem(value:'doutorado',child:Text('Doutorado (tese)')),
            if(!['','mestrado','doutorado'].contains(grau)) DropdownMenuItem(value:grau,child:Text(grau))],
          onChanged:(v)=>setState(()=>grau=v??grau)),
      ]))),
    ),
  );
}
