import 'dart:io';
import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../core/database/app_database.dart';
import '../../core/ui/identidade.dart';
import 'regras_item.dart';

/// Busca local tolerante à acentuação, sem alterar os valores armazenados.
String normalizarBuscaBiblioteca(String texto) {
  var s = texto.toLowerCase().replaceAll(RegExp(r'[\u0300-\u036f]'), '');
  const grupos = {'a':'[áàâãäå]', 'e':'[éèêë]', 'i':'[íìîï]',
    'o':'[óòôõö]', 'u':'[úùûü]', 'c':'ç', 'n':'ñ', 'y':'[ýÿ]'};
  for (final e in grupos.entries) {
    s = s.replaceAll(RegExp(e.value), e.key);
  }
  return s.trim().replaceAll(RegExp(r'\s+'), ' ');
}

bool correspondeBuscaBiblioteca(ItemLocal item, String consulta, {
  List<String> autores = const [], List<String> topicos = const [],
}) {
  final termo = normalizarBuscaBiblioteca(consulta);
  if (termo.isEmpty) return true;
  final isbnTermo = termo.replaceAll(RegExp(r'[\s-]'), '');
  if (RegExp(r'^\d{3,}[x]?$').hasMatch(isbnTermo) && item.isbn != null) {
    final isbn = item.isbn!.toLowerCase().replaceAll(RegExp(r'[\s-]'), '');
    if (isbn.contains(isbnTermo)) return true;
    try {
      if (normalizarIsbn(isbnTermo) == normalizarIsbn(isbn)) return true;
    } on FormatException { /* A busca também aceita fragmentos. */ }
  }
  final doiTermo = termo.replaceFirst(RegExp(r'^(https?://(?:dx\.)?doi\.org/|doi:\s*)'), '');
  if (doiTermo.isNotEmpty && doiTermo != termo &&
      normalizarBuscaBiblioteca(item.doi ?? '').contains(doiTermo)) {
    return true;
  }
  final campos = normalizarBuscaBiblioteca([
    item.titulo, ...autores, item.doi ?? '', item.isbn ?? '', ...topicos, item.url,
  ].join(' '));
  return termo.split(' ').every(campos.contains);
}

enum OrdenacaoBiblioteca {
  atualizados('Atualizados recentemente'),
  titulo('Título (A–Z)'),
  autor('Autor (A–Z)'),
  cadastro('Cadastro mais recente'),
  sessao('Última sessão');
  const OrdenacaoBiblioteca(this.rotulo);
  final String rotulo;
}

void ordenarBiblioteca(List<ItemLocal> itens, OrdenacaoBiblioteca ordem, {
  Map<String,List<String>> autores = const {}, Map<String,String> ultimasSessoes = const {},
}) {
  int compararTitulo(ItemLocal a, ItemLocal b) {
    final c = normalizarBuscaBiblioteca(a.titulo).compareTo(normalizarBuscaBiblioteca(b.titulo));
    return c != 0 ? c : a.id.compareTo(b.id);
  }
  String primeiroAutor(ItemLocal i) {
    final nomes = autores[i.id] ?? const <String>[];
    return nomes.isEmpty ? '' : normalizarBuscaBiblioteca(nomes.first);
  }
  itens.sort((a,b) {
    var c = 0;
    switch (ordem) {
      case OrdenacaoBiblioteca.atualizados:
        c = b.atualizadoEm.compareTo(a.atualizadoEm);
      case OrdenacaoBiblioteca.titulo:
        return compararTitulo(a,b);
      case OrdenacaoBiblioteca.autor:
        final x = primeiroAutor(a), y = primeiroAutor(b);
        c = x.isEmpty != y.isEmpty ? (x.isEmpty ? 1 : -1) : x.compareTo(y);
      case OrdenacaoBiblioteca.cadastro:
        c = b.criadoEm.compareTo(a.criadoEm);
      case OrdenacaoBiblioteca.sessao:
        c = (ultimasSessoes[b.id] ?? '').compareTo(ultimasSessoes[a.id] ?? '');
    }
    return c != 0 ? c : compararTitulo(a,b);
  });
}

enum VisaoBiblioteca {
  estante('Estante', Icons.grid_view_rounded),
  lista('Lista', Icons.view_list_outlined);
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

double? _progresso(ItemLocal i) => ProgressoItem(posicao: i.posicao, total: i.total).fracao;
String _textoProgresso(ItemLocal i) {
  final f = _progresso(i);
  return f == null ? '—' : '${(f * 100).round()}%';
}

class SeletorVisaoBiblioteca extends StatelessWidget {
  const SeletorVisaoBiblioteca({super.key, required this.visao, required this.onMudar});
  final VisaoBiblioteca visao;
  final ValueChanged<VisaoBiblioteca> onMudar;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    for (final v in [VisaoBiblioteca.lista, VisaoBiblioteca.estante])
      IconButton(
        tooltip: v.rotulo, isSelected: v == visao,
        style: IconButton.styleFrom(
          backgroundColor: v == visao ? Theme.of(context).colorScheme.primaryContainer : Colors.transparent,
          foregroundColor: v == visao ? Theme.of(context).colorScheme.onPrimaryContainer : Theme.of(context).colorScheme.onSurfaceVariant),
        onPressed: () => onMudar(v), icon: Icon(v.icone, size: 22)),
  ]);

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
  const ListaBiblioteca({super.key,required this.itens,required this.onAbrir,this.autores = const {},this.selecionado});
  final List<ItemLocal> itens;
  final Map<String,List<String>> autores;
  final String? selecionado;
  final ValueChanged<String> onAbrir;
  @override
  Widget build(BuildContext context) => ListView.separated(
    padding: const EdgeInsets.fromLTRB(16,12,16,24), itemCount:itens.length,
    separatorBuilder:(_,_)=>const Divider(height:1, indent:64),
    itemBuilder:(context,n){
      final i=itens[n];
      return Padding(padding:const EdgeInsets.symmetric(vertical:3),
        child:ListTile(selected: i.id == selecionado,
          selectedTileColor: Theme.of(context).colorScheme.secondaryContainer,
          leading:CapaItem(tipo:i.tipo,id:i.id,titulo:i.titulo,largura:36),
          title:Text(i.titulo,maxLines:2,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.titleMedium),
          subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            if ((autores[i.id] ?? const <String>[]).isNotEmpty)
              Text(autores[i.id]!.join(', '),maxLines:1,overflow:TextOverflow.ellipsis,
                style:Theme.of(context).textTheme.bodySmall),
            Text('${TipoItem.values.byName(i.tipo).rotulo} · ${StatusItem.fromCode(i.status).rotulo}',
              style:Theme.of(context).textTheme.bodySmall),
            if(_progresso(i)!=null) ...[const SizedBox(height:8),_BarraProgresso(item:i)],
          ]),
          trailing:const Icon(Icons.chevron_right),onTap:()=>onAbrir(i.id)));
    });
}

class EstanteBiblioteca extends StatelessWidget {
  const EstanteBiblioteca({super.key,required this.itens,required this.onAbrir,this.selecionado});
  final String? selecionado;
  final List<ItemLocal> itens;
  final ValueChanged<String> onAbrir;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder:(context,limites){
    final escala=MediaQuery.textScalerOf(context).scale(14)/14;
    final larguraMin=108*math.max(1.0,escala);
    final colunas=((limites.maxWidth-32+10)/(larguraMin+10)).floor().clamp(1,6).toInt();
    return GridView.builder(padding:const EdgeInsets.fromLTRB(16,12,16,24),
      gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:colunas,
        crossAxisSpacing:10,mainAxisSpacing:10,mainAxisExtent: (220+math.max(0.0,escala-1)*130).toDouble()),
      itemCount:itens.length,itemBuilder:(context,n){
        final i=itens[n], tema=Theme.of(context);
        return Card(color: i.id == selecionado ? tema.colorScheme.secondaryContainer : null,
          clipBehavior:Clip.antiAlias,child:InkWell(onTap:()=>onAbrir(i.id),
          child:Padding(padding:const EdgeInsets.all(10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,
            children:[
              Align(alignment:Alignment.center,child:CapaItem(tipo:i.tipo,id:i.id,titulo:i.titulo,largura:76)),
              const SizedBox(height:8),
              Expanded(child:Text(i.titulo,maxLines:3,overflow:TextOverflow.ellipsis,style:tema.textTheme.titleSmall)),
              Text(TipoItem.values.byName(i.tipo).rotulo,maxLines:1,overflow:TextOverflow.ellipsis,style:tema.textTheme.bodySmall),
              Text(StatusItem.fromCode(i.status).rotulo,maxLines:1,overflow:TextOverflow.ellipsis,
                style:tema.textTheme.labelSmall?.copyWith(color:corEstadoCotidia(context,StatusItem.fromCode(i.status)))),
              if(_progresso(i)!=null) ...[const SizedBox(height:6),_BarraProgresso(item:i)],
            ]))));
      });
  });
}

