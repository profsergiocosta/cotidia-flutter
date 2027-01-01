import 'dart:convert';
import 'package:markdown/markdown.dart' as md;

/// A versão de flutter_markdown_plus usada pelo app constrói a caixa ao
/// finalizar o elemento li (pós-ordem: tarefas filhas antes da tarefa pai).
List<({bool marcado, int ordemFonte, String rotulo})> _tarefas(String fonte) {
  final document = md.Document(extensionSet: md.ExtensionSet.gitHubFlavored);
  final nodes = document.parseLines(const LineSplitter().convert(fonte));
  final estados = <({bool marcado, int ordemFonte, String rotulo})>[];
  var proxima = 0;
  void visitar(md.Node node) {
    if (node is! md.Element) return;
    final filhos = node.children ?? <md.Node>[];
    final caixa = node.tag == 'li' && filhos.isNotEmpty ? filhos.first : null;
    final tarefa = caixa is md.Element && caixa.attributes['type'] == 'checkbox'
      ? (marcado: caixa.attributes.containsKey('checked'), ordemFonte: proxima++,
          rotulo: filhos.skip(1).where((f) => f is! md.Element || !{'ul', 'ol'}.contains(f.tag))
            .map((f) => f.textContent).join(' ').replaceAll(RegExp(r'\s+'), ' ').trim()) : null;
    for (final filho in filhos) {
      visitar(filho);
    }
    if (tarefa != null) estados.add(tarefa);
  }
  for (final node in nodes) {
    visitar(node);
  }
  return estados;
}

List<bool> estadosTarefasMarkdown(String fonte) => _tarefas(fonte).map((t) => t.marcado).toList();

List<({bool marcado, String rotulo})> descreverTarefasMarkdown(String fonte) =>
  _tarefas(fonte).map((t) => (marcado: t.marcado,
    rotulo: t.rotulo.isEmpty ? 'Tarefa ${t.ordemFonte + 1}' : 'Tarefa: ${t.rotulo}')).toList();

/// Modifica somente o caractere dentro da caixa. A árvore Markdown confirma
/// que o candidato representa uma tarefa real, não texto de exemplo/código.
/// Em caso de formato não reconhecido, não altera o documento.
String alternarTarefaMarkdown(String fonte, int indice, bool marcado) {
  final tarefas = _tarefas(fonte);
  final estados = tarefas.map((t) => t.marcado).toList();
  if (indice < 0 || indice >= estados.length) {
    throw const FormatException('Não foi possível localizar esta tarefa no Markdown.');
  }
  if (estados[indice] == marcado) return fonte;
  final candidatos = RegExp(
    r'^[ \t>]*(?:[-+*]|\d+[.)])[ \t]+\[([ xX])\](?=[ \t]|\r?$)',
    multiLine: true,
  ).allMatches(fonte).toList();
  // Normalmente a ordem da fonte localiza a tarefa em uma tentativa.
  final ordem = tarefas[indice].ordemFonte;
  final tentativas = [if (ordem < candidatos.length) candidatos[ordem],
    for (var i = 0; i < candidatos.length; i++) if (i != ordem) candidatos[i]];
  for (final m in tentativas) {
    final atual = m.group(1)!;
    if ((atual != ' ') == marcado) continue;
    final posicao = m.start + m.group(0)!.lastIndexOf('[') + 1;
    final novo = fonte.replaceRange(posicao, posicao + 1, marcado ? 'x' : ' ');
    final depois = estadosTarefasMarkdown(novo);
    if (depois.length != estados.length) continue;
    var valido = true;
    for (var i = 0; i < estados.length; i++) {
      if (depois[i] != (i == indice ? marcado : estados[i])) {
        valido = false;
        break;
      }
    }
    if (!valido) continue;
    return novo;
  }
  throw const FormatException('Não foi possível localizar esta tarefa. Use o editor Markdown.');
}
