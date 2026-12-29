// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/core/ui/mensagem_cotidia.dart';
import 'package:cotidia/features/ajuda/sobre_cotidia.dart';

void main() {
  testWidgets('Sobre apresenta identidade, versão e política offline', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SobreCotidiaScreen()));
    expect(find.text(mensagemCotidia), findsOneWidget);
    expect(find.text('Versão $versaoCotidia'), findsOneWidget);
    final politica = find.text('Política de privacidade');
    await tester.scrollUntilVisible(politica, 120, scrollable: find.byType(Scrollable).first);
    await tester.tap(politica);
    await tester.pumpAndSettle();
    expect(find.byType(PrivacidadeCotidiaScreen), findsOneWidget);
    expect(find.text('1. Dados e funcionamento offline'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('7. Contato e alterações'), 250,
      scrollable: find.byType(Scrollable).first);
    expect(find.text('7. Contato e alterações'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
