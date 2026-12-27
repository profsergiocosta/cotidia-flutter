// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/core/ui/identidade.dart';
import 'package:cotidia/features/progresso/constancia_widget.dart';
import 'package:cotidia/features/biblioteca/regras_item.dart';

double contraste(Color a, Color b) {
  final x = a.computeLuminance() + .05, y = b.computeLuminance() + .05;
  return x > y ? x/y : y/x;
}

void main() {
  test('intensidade igual ao Web', () {
    expect([0,1,30,31,60,61,120,121].map(nivelConstancia), [0,1,1,2,2,3,3,4]);
  });
  test('calendário tem 365 datas civis, alinhamento semanal e exclui datas futuras', () {
    final hoje = DateTime(2026,12,27);
    final semanas = semanasConstancia(hoje, {'2026-12-27':60,'2026-12-28':900});
    final dias = semanas.expand((s)=>s).whereType<DiaConstancia>().toList();
    expect(dias.length,365);
    expect(dias.last.data,hoje);
    expect(dias.last.minutos,60);
    expect(dias.where((d)=>d.minutos>0).length,1);
    expect(semanas.every((s)=>s.length==7),isTrue);
    expect(semanas.last.first?.data.weekday,DateTime.monday);
    expect(dias.map((d)=>dataCivil(d.data)).toSet().length,365);
  });
  test('contraste AA dos números em estados da semana e texto geral', () {
    for(final brilho in Brightness.values) {
      final esquema = temaCotidia(brilho).colorScheme;
      expect(contraste(esquema.onSurfaceVariant,esquema.surface),greaterThanOrEqualTo(4.5));
      for(final estado in [(true,true,false),(true,false,false),(false,false,false),(false,false,true)]) {
        final c = coresSemana(brilho,feito:estado.$1,cumprida:estado.$2,futuro:estado.$3);
        expect(contraste(c.texto,c.fundo),greaterThanOrEqualTo(4.5));
      }
    }
  });
  testWidgets('semana e calendário cabem em tela estreita e tema escuro', (tester) async {
    tester.view.physicalSize = const Size(320,640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final hoje = DateTime(2026,12,27);
    await tester.pumpWidget(MaterialApp(theme:temaCotidia(Brightness.dark),
      home:Scaffold(body:ListView(padding:const EdgeInsets.all(16),children:[
        SemanaQuadrinhos(hoje:hoje, feitos:const {'2026-12-27'}, cumprida:false),
        CalendarioMapa(hoje:hoje,minutos:const {'2026-12-27':100}),
        Builder(builder:(context) {
          final style=estiloInicioRapido(context);
          final c=Theme.of(context).colorScheme;
          expect(style.foregroundColor?.resolve({}),c.onPrimary);
          expect(style.backgroundColor?.resolve({}),c.primary);
          return const SizedBox.shrink();
        }),
      ]))));
    expect(find.text('Últimos 12 meses'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
}
