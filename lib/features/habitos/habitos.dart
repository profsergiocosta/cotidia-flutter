import 'dart:math' as math;
import '../biblioteca/regras_item.dart';
import '../progresso/ofensiva.dart';

// Regras adaptadas de LambdaGeo/cotidia, tracker/estudo.py (AGPL-3.0).
class DiaHabito {
  const DiaHabito(this.data, this.feito);
  final DateTime data;
  final bool feito;
}

class SemanaHabito {
  SemanaHabito({required Set<String> datas, required this.meta, required this.hoje})
      : dias = List.generate(7, (i) {
          final seg = segunda(hoje);
          final d = DateTime(seg.year, seg.month, seg.day + i);
          return DiaHabito(d, dataCivil(d).compareTo(dataCivil(hoje)) <= 0 &&
              datas.contains(dataCivil(d)));
        });
  final int meta;
  final DateTime hoje;
  final List<DiaHabito> dias;
  int get feitos => dias.where((d) => d.feito).length;
  bool get cumprida => feitos >= meta;
  bool get feitoHoje => dias[hoje.weekday - 1].feito;
  int get faltam => math.max(0,meta-feitos);
  int get diasDisponiveis => dias.where((d) => !d.feito &&
      dataCivil(d.data).compareTo(dataCivil(hoje)) >= 0).length;
  bool get noRitmo => faltam <= diasDisponiveis;
  String get situacao => cumprida?'Meta atingida':noRitmo?'Ainda possível de cumprir':'Não atingível nesta semana';
}

class ForcaHabito {
  const ForcaHabito(this.percentual, this.semanas);
  final int percentual;
  final int semanas;
  String get rotulo => percentual >= 70 ? 'firme' :
      percentual >= 40 ? 'em formação' : 'começando';
}

// Python round() usa arredondamento para o par em empates.
int _arredondar(double x) {
  final baixo = x.floor();
  return x - baixo == 0.5 ? (baixo.isEven ? baixo : baixo + 1) : x.round();
}

ForcaHabito forcaDoHabito({required Set<String> datas, required int meta,
    required DateTime hoje, int maxSemanas = 26}) {
  if (meta < 1 || meta > 7) {
    throw ArgumentError.value(meta);
  }
  final validas = datas.where((d) => d.compareTo(dataCivil(hoje)) <= 0).toList()..sort();
  if (validas.isEmpty) {
    return const ForcaHabito(0, 0);
  }
  final atual = segunda(hoje);
  final limite = DateTime(atual.year, atual.month, atual.day - maxSemanas * 7);
  final primeira = segunda(DateTime.parse(validas.first));
  var semana = primeira.isAfter(limite) ? primeira : limite;
  var forca = 0.0;
  var n = 0;
  final conjunto = validas.toSet();
  while (!semana.isAfter(atual)) {
    final feitos = List.generate(7, (i) =>
        dataCivil(DateTime(semana.year, semana.month, semana.day + i)))
        .where(conjunto.contains).length;
    final razao = math.min(feitos / meta, 1.0);
    if (semana.isBefore(atual) || razao >= 1) {
      forca = forca * 0.75 + razao * 0.25;
      n++;
    }
    semana = DateTime(semana.year, semana.month, semana.day + 7);
  }
  return ForcaHabito(_arredondar(forca * 100), n);
}
