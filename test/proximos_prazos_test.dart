import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/biblioteca/proximos_prazos.dart';

ItemLocal item(String id, String? prazo, {String status = 'estudando', bool arquivado = false}) {
  final dia = DateTime(2027, 1, 1);
  return ItemLocal(id: id, titulo: id, tipo: 'livro', status: status,
    grau: '', doi: null, isbn: null, url: '', ano: null, notas: '', avaliacao: null,
    posicao: null, total: null, medida: '', iniciadoEm: null, concluidoEm: null,
    metaSemanal: null, terminarAte: prazo, arquivado: arquivado, producao: false,
    criadoEm: dia, atualizadoEm: dia);
}
void main() {
  test('prazos vencidos, hoje e futuros; exclui concluídos e arquivados', () {
    final ps = listarPrazos([
      item('futuro', '2027-01-03'), item('vencido', '2026-12-31'),
      item('hoje', '2027-01-01'), item('sem prazo', null),
      item('feito', '2027-01-01', status: 'concluido'),
      item('arquivado', '2027-01-01', arquivado: true),
    ], []);
    expect(ps.map((p) => p.itemId), ['vencido', 'hoje', 'futuro']);
    expect(ps.map((p) => p.dias(DateTime(2027, 1, 1))), [-1, 0, 2]);
  });
}
