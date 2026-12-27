// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/features/biblioteca/link_item.dart';

void main() {
  test('aceita links web e rejeita esquemas ou credenciais indevidos', () {
    expect(urlDeEstudo(' https://pt.duolingo.com/ ')?.host, 'pt.duolingo.com');
    expect(urlDeEstudo('http://example.org/a?q=1#b')?.toString(), 'http://example.org/a?q=1#b');
    for (final ruim in [null,'','exemplo.com','https://','javascript:alert(1)',
      'intent://duolingo','file:///etc/passwd','https://u:p@example.org']) {
      expect(urlDeEstudo(ruim),isNull);
    }
  });
  testWidgets('botão envia URL ao Android exclusivamente após toque', (tester) async {
    final chamadas = <MethodCall>[];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(canalLinksCotidia,(call) async {
      chamadas.add(call);
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(canalLinksCotidia,null));
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Column(children:[
      AbrirLinkItem(url:'https://pt.duolingo.com/'),
      AbrirLinkItem(url:'https://example.org/',compacto:true),
      AbrirLinkItem(url:''),
    ]))));
    expect(chamadas,isEmpty);
    await tester.tap(find.text('Abrir pt.duolingo.com'));
    await tester.pump();
    expect(chamadas.single.method,'open');
    expect(chamadas.single.arguments,'https://pt.duolingo.com/');
    await tester.tap(find.byTooltip('Abrir example.org'));
    await tester.pump();
    expect(chamadas.last.arguments,'https://example.org/');
  });
}
