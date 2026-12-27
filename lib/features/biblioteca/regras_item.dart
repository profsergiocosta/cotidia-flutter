enum TipoItem {
  artigo('Artigo'), livro('Livro'), capitulo('Capítulo'), tese('Tese ou dissertação'),
  curso('Curso'), video('Vídeo'), palestra('Palestra'), podcast('Podcast'),
  documentacao('Documentação'), repositorio('Repositório/código'),
  pratica('Prática'), outro('Outro');
  const TipoItem(this.rotulo);
  final String rotulo;
}

enum StatusItem {
  queroEstudar('quero_estudar', 'Quero fazer'),
  estudando('estudando', 'Em andamento'),
  pausado('pausado', 'Em espera'),
  concluido('concluido', 'Concluído');
  const StatusItem(this.codigo, this.rotulo);
  final String codigo;
  final String rotulo;
  static StatusItem fromCode(String value) =>
      values.firstWhere((s) => s.codigo == value);
}

String dataCivil(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String? normalizarDoi(String? valor) {
  var doi = (valor ?? '').trim().toLowerCase();
  doi = doi.replaceFirst(RegExp(r'^(https?://(?:dx\.)?doi\.org/|doi:\s*)'), '');
  if (doi.isEmpty) return null;
  if (!RegExp(r'^10\.\d{4,9}/\S+$').hasMatch(doi)) {
    throw const FormatException('DOI inválido.');
  }
  return doi;
}

String? normalizarIsbn(String? valor) {
  var isbn = (valor ?? '').replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
  if (isbn.isEmpty) return null;
  int digito13(String base) {
    var soma = 0;
    for (var i = 0; i < 12; i++) {
      soma += int.parse(base[i]) * (i.isEven ? 1 : 3);
    }
    return (10 - soma % 10) % 10;
  }
  if (RegExp(r'^\d{9}[\dX]$').hasMatch(isbn)) {
    var soma = 0;
    for (var i = 0; i < 10; i++) {
      soma += (isbn[i] == 'X' ? 10 : int.parse(isbn[i])) * (10 - i);
    }
    if (soma % 11 != 0) throw const FormatException('ISBN inválido.');
    final base = '978${isbn.substring(0, 9)}';
    isbn = '$base${digito13(base)}';
  }
  if (!RegExp(r'^\d{13}$').hasMatch(isbn) ||
      int.parse(isbn[12]) != digito13(isbn.substring(0, 12))) {
    throw const FormatException('ISBN inválido.');
  }
  return isbn;
}

class ProgressoItem {
  const ProgressoItem({this.posicao, this.total, this.iniciadoEm, this.concluidoEm});
  final int? posicao;
  final int? total;
  final String? iniciadoEm;
  final String? concluidoEm;

  double? get fracao => total == null || total! <= 0
      ? null : ((posicao ?? 0) / total!).clamp(0.0, 1.0).toDouble();
}

ProgressoItem aplicarStatus({
  required StatusItem anterior,
  required StatusItem novo,
  required ProgressoItem progresso,
  required DateTime hoje,
  bool percentual = false,
}) {
  final total = percentual ? 100 : progresso.total;
  var posicao = progresso.posicao;
  if (total != null && total < 1) throw const FormatException('Total deve ser positivo.');
  if (posicao != null && (posicao < 0 || (total != null && posicao > total))) {
    throw const FormatException('Posição fora dos limites.');
  }
  final dia = dataCivil(hoje);
  final inicio = novo != StatusItem.queroEstudar
      ? progresso.iniciadoEm ?? dia : progresso.iniciadoEm;
  String? conclusao;
  if (novo == StatusItem.concluido) {
    conclusao = progresso.concluidoEm ?? dia;
    if (anterior != novo && total != null) posicao = total;
  }
  return ProgressoItem(posicao: posicao, total: total,
      iniciadoEm: inicio, concluidoEm: conclusao);
}
