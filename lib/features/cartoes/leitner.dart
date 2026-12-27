import '../biblioteca/regras_item.dart';

const intervalosLeitner = [1, 3, 7, 16, 35, 60];

class AgendaCartao {
  const AgendaCartao({required this.caixa, required this.proximaRevisao});
  final int caixa;
  final String proximaRevisao;
}

AgendaCartao responderCartao(int caixa, bool sabia, DateTime quando) {
  if (caixa < 0 || caixa > 6) throw ArgumentError.value(caixa);
  final proximaCaixa = sabia ? (caixa + 1).clamp(1, 6).toInt() : 0;
  final dias = sabia ? intervalosLeitner[proximaCaixa - 1] : 0;
  // Data civil (não 24 horas em um instante).
  final proxima = DateTime(quando.year, quando.month, quando.day + dias);
  return AgendaCartao(caixa: proximaCaixa, proximaRevisao: dataCivil(proxima));
}
