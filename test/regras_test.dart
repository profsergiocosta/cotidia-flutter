import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/features/biblioteca/regras_item.dart';
import 'package:cotidia/features/cartoes/leitner.dart';
import 'package:cotidia/features/progresso/ofensiva.dart';

void main() {
  test('ISBN-10 vira ISBN-13 e valida checksum', () {
    expect(normalizarIsbn('0-306-40615-2'), '9780306406157');
    expect(() => normalizarIsbn('9780306406158'), throwsFormatException);
    expect(normalizarIsbn(''), isNull);
  });
  test('DOI normalizado e validado', () {
    expect(normalizarDoi('https://doi.org/10.1000/ABC'), '10.1000/abc');
    expect(() => normalizarDoi('abc'), throwsFormatException);
  });
  test('concluir preenche datas e posição, reabrir limpa conclusão', () {
    final data = DateTime(2026, 12, 27);
    final p = aplicarStatus(anterior: StatusItem.queroEstudar,
      novo: StatusItem.concluido, progresso: const ProgressoItem(total: 120, posicao: 30), hoje: data);
    expect(p.posicao, 120);
    expect(p.iniciadoEm, '2026-12-27');
    expect(p.concluidoEm, '2026-12-27');
    final r = aplicarStatus(anterior: StatusItem.concluido, novo: StatusItem.estudando,
      progresso: p, hoje: data);
    expect(r.concluidoEm, isNull);
  });
  test('percentual tem total 100 e posição inválida é rejeitada', () {
    final p = aplicarStatus(anterior: StatusItem.estudando, novo: StatusItem.estudando,
      progresso: const ProgressoItem(posicao: 40), hoje: DateTime(2026), percentual: true);
    expect(p.total, 100);
    expect(p.fracao, .4);
    expect(() => aplicarStatus(anterior: StatusItem.estudando, novo: StatusItem.estudando,
      progresso: const ProgressoItem(posicao: 101), hoje: DateTime(2026), percentual: true),
      throwsFormatException);
  });
  test('Leitner satura na caixa 6 e falha vence hoje', () {
    final hoje = DateTime(2026, 12, 27);
    expect(responderCartao(0, true, hoje).proximaRevisao, '2026-12-28');
    expect(responderCartao(6, true, hoje).caixa, 6);
    expect(responderCartao(6, false, hoje).proximaRevisao, '2026-12-27');
    expect(responderCartao(6, false, hoje).caixa, 0);
  });
  test('semana atual incompleta não zera ofensiva', () {
    final dias = {'2026-12-14': 20, '2026-12-15': 25,
      '2026-12-16': 30, '2026-12-17': 10, '2026-12-21': 5};
    expect(ofensiva(minutosPorDia: dias, hoje: DateTime(2026, 12, 22)), 1);
    expect(ofensiva(minutosPorDia: dias, hoje: DateTime(2026, 12, 28)), 0);
  });
}
