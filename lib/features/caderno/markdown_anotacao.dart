// Mantém a API Material do SDK durante a migração para material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown/markdown.dart' as md;
import '../biblioteca/link_item.dart';
import 'tarefas_markdown.dart';

/// Resumo de leitura: extrai texto da árvore Markdown, sem alterar o original.
String resumoMarkdown(String fonte){
  var fim=fonte.length>2048?2048:fonte.length;
  if(fim>0&&fonte.codeUnitAt(fim-1)>=0xd800&&fonte.codeUnitAt(fim-1)<=0xdbff) fim--;
  final document=md.Document(extensionSet:md.ExtensionSet.gitHubFlavored);
  final nodes=document.parseLines(fonte.substring(0,fim).split('\n'));
  final b=StringBuffer();
  void visitar(md.Node node){
    if(node is md.Element){
      const blocos={'p','h1','h2','h3','h4','h5','h6','li','blockquote','pre','tr','td','th','br','hr'};
      if(blocos.contains(node.tag)) b.write(' ');
      if(node.tag=='img'){
        b.write(node.attributes['alt']??'Imagem');
      }else{
        for(final child in node.children??<md.Node>[]){
          visitar(child);
        }
      }
      if(blocos.contains(node.tag)) b.write(' ');
    }else{
      b.write(node.textContent);
    }
  }
  for(final node in nodes){
    visitar(node);
    b.write(' ');
  }
  final texto=b.toString().replaceAll(RegExp(r'\s+'),' ').trim();
  if(texto.length<=240) return texto;
  var limite=239;
  if(texto.codeUnitAt(limite-1)>=0xd800&&texto.codeUnitAt(limite-1)<=0xdbff) limite--;
  return '${texto.substring(0,limite).trimRight()}…';
}

class MarkdownAnotacao extends StatelessWidget {
  const MarkdownAnotacao({super.key,required this.fonte,this.contextMenuBuilder,this.selecionavel=true,this.estiloTexto,this.onTarefa,this.tarefasOcupadas=false});
  final String fonte;
  final bool selecionavel;
  final TextStyle? estiloTexto;
  final void Function(int indice, bool marcado)? onTarefa;
  final bool tarefasOcupadas;
  final EditableTextContextMenuBuilder? contextMenuBuilder;

  @override
  Widget build(BuildContext context){
    final tema=Theme.of(context);
    final esquema=tema.colorScheme;
    final estados = onTarefa == null ? <({bool marcado, String rotulo})>[] : descreverTarefasMarkdown(fonte);
    var proxima = 0;
    return MarkdownBody(
      key: onTarefa == null ? null : ValueKey((fonte, tarefasOcupadas)),
      data:fonte,
      checkboxBuilder: onTarefa == null || estados.isEmpty ? null : (marcado) {
        final indice = proxima++ % estados.length;
        return SizedBox(width:48,height:48,child:Checkbox(
          value:marcado,
          semanticLabel: estados[indice].rotulo,
          onChanged:tarefasOcupadas || estados[indice].marcado != marcado ? null :
            (valor) { if (valor != null) onTarefa!(indice,valor); },
        ));
      },
      selectable:selecionavel,
      contextMenuBuilder:contextMenuBuilder??((ctx,estado)=>AdaptiveTextSelectionToolbar.editableText(editableTextState:estado)),
      extensionSet:md.ExtensionSet.gitHubFlavored,
      styleSheet:MarkdownStyleSheet.fromTheme(tema).copyWith(
        p:estiloTexto??tema.textTheme.bodyLarge?.copyWith(height:1.55,color:esquema.onSurface),
        listIndent:onTarefa == null || estados.isEmpty ? null : 48,
        h1:tema.textTheme.headlineSmall,
        h2:tema.textTheme.titleLarge,
        h3:tema.textTheme.titleMedium,
        a:TextStyle(color:esquema.primary,decoration:TextDecoration.underline),
      ),
      onTapLink:(text,href,title){
        final uri=urlDeEstudo(href);
        if(uri!=null){
          abrirLinkItem(context,uri);
        }else{
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Link local preservado no Markdown. Somente links HTTP e HTTPS podem ser abertos.')));
        }
      },
      // Nenhuma imagem externa, caminho do dispositivo ou anexo é carregado.
      imageBuilder:(uri,title,alt)=>Container(
        padding:const EdgeInsets.all(8),margin:const EdgeInsets.symmetric(vertical:4),
        decoration:BoxDecoration(color:esquema.surfaceContainerHighest,borderRadius:BorderRadius.circular(8)),
        child:Row(mainAxisSize:MainAxisSize.min,children:[
          const Icon(Icons.image_outlined,size:18),const SizedBox(width:8),
          Flexible(child:Text((alt??'').trim().isEmpty?'Imagem não carregada':alt!,
            style:tema.textTheme.bodySmall)),
        ])),
    );
  }
}
