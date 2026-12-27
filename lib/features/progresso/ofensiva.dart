import '../biblioteca/regras_item.dart';

DateTime segunda(DateTime d) => DateTime(d.year, d.month, d.day - d.weekday + 1);

int ofensiva({required Map<String, int> minutosPorDia, required DateTime hoje,
    int meta = 4, bool porMinutos = false}) {
  if (meta < 1 || meta > (porMinutos ? 10080 : 7)) throw ArgumentError.value(meta);
  final inicioAtual = segunda(hoje);
  bool cumpriu(DateTime inicio) {
    var valor = 0;
    for (var i = 0; i < 7; i++) {
      final dia = DateTime(inicio.year, inicio.month, inicio.day + i);
      if (dataCivil(dia).compareTo(dataCivil(hoje)) > 0) break;
      final minutos = minutosPorDia[dataCivil(dia)] ?? 0;
      valor += porMinutos ? minutos : (minutos > 0 ? 1 : 0);
    }
    return valor >= meta;
  }

  var n = cumpriu(inicioAtual) ? 1 : 0;
  for (var i = 1; i < 104; i++) {
    final inicio = DateTime(inicioAtual.year, inicioAtual.month, inicioAtual.day - i * 7);
    if (!cumpriu(inicio)) break;
    n++;
  }
  return n;
}
