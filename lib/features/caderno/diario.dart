// Adaptado de tracker/diario.py (LambdaGeo/cotidia, AGPL-3.0).
enum TipoNota {
  resumo('Resumo'), destaque('Destaque'), ideia('Ideia'), duvida('Dúvida'), texto('Nota');
  const TipoNota(this.rotulo);
  final String rotulo;
}

class BlocoNota {
  const BlocoNota(this.tipo, this.texto);
  final TipoNota tipo;
  final String texto;
}

List<BlocoNota> blocosNota(String nota) {
  final resultado = <BlocoNota>[];
  final buffer = <String>[];
  var tipo = TipoNota.texto;
  void fechar() {
    final texto = buffer.join('\n').trim();
    if (texto.isNotEmpty) resultado.add(BlocoNota(tipo, texto));
    buffer.clear();
  }
  final marcas = <String, TipoNota>{
    'resumo': TipoNota.resumo, 'summary': TipoNota.resumo, '📌': TipoNota.resumo,
    'destaque': TipoNota.destaque, 'ideia': TipoNota.ideia, 'idea': TipoNota.ideia,
    '💡': TipoNota.ideia, 'dúvida': TipoNota.duvida, 'duvida': TipoNota.duvida,
    'question': TipoNota.duvida, '❓': TipoNota.duvida,
  };
  for (final original in nota.split(RegExp(r'\r?\n'))) {
    final linha = original.trim();
    if (linha.startsWith('>')) {
      if (tipo != TipoNota.destaque) fechar();
      tipo = TipoNota.destaque;
      buffer.add(linha.substring(1).trimLeft());
      continue;
    }
    final m = RegExp(r'^(resumo|summary|destaque|ideia|idea|dúvida|duvida|question)\s*:\s*|^(📌|💡|❓)\s*',
      caseSensitive: false).firstMatch(linha);
    if (m != null) {
      fechar();
      final marca = (m.group(1) ?? m.group(2)!).toLowerCase();
      resultado.add(BlocoNota(marcas[marca]!, linha.substring(m.end).trim()));
      tipo = TipoNota.texto;
    } else {
      if (tipo != TipoNota.texto) fechar();
      tipo = TipoNota.texto;
      buffer.add(original);
    }
  }
  fechar();
  return resultado.where((b) => b.texto.isNotEmpty).toList();
}
