// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotidia/app/providers.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/core/ui/identidade.dart';
import 'package:cotidia/features/biblioteca/biblioteca_screen.dart';
import 'package:cotidia/features/biblioteca/visualizacoes.dart';
import 'package:cotidia/features/producoes/producoes_repository.dart';

ItemLocal itemFiltro(String id, String titulo, String tipo, String estado,
    {bool arquivado = false, String? doi, String? isbn}) => ItemLocal(
  id: id, titulo: titulo, tipo: tipo, status: estado, grau: '', doi: doi,
  isbn: isbn, url: '', ano: null, notas: '', avaliacao: null, posicao: null,
  total: null, medida: '', iniciadoEm: null, concluidoEm: null,
  metaSemanal: null, terminarAte: null, arquivado: arquivado, producao: false,
  criadoEm: DateTime(2026, 1, 1), atualizadoEm: DateTime(2026, 1, 1),
);

Future<void> montarFiltros(WidgetTester tester, {bool arquivados = false,
    Brightness brilho = Brightness.light, bool vazia = false,
    Size tamanho = const Size(600, 1000)}) async {
  await tester.binding.setSurfaceSize(tamanho);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final itens = vazia ? <ItemLocal>[] : [
    itemFiltro('1', 'Livro de redes', 'livro', 'estudando', arquivado: arquivados, isbn:'9780306406157'),
    itemFiltro('2', 'Artigo de redes', 'artigo', 'concluido', arquivado: arquivados, doi:'10.1234/redes'),
    itemFiltro('3', 'Livro de dados', 'livro', 'pausado', arquivado: arquivados),
    itemFiltro('4', 'Curso de redes', 'curso', 'estudando', arquivado: arquivados),
  ];
  await tester.pumpWidget(ProviderScope(overrides: [
    itensProvider(arquivados).overrideWith((ref) => Stream.value(itens)),
    itemProvider('1').overrideWith((ref) => Stream.value(null)),
    colecoesProvider.overrideWith((ref) => Stream.value([])),
    dadosProducaoProvider.overrideWith((ref) => Stream.value(DadosProducao({'itens': {
      '1': {'autores': [{'nome':'João','sobrenome':'Gonçalves'}]},
      '2': {'autores': [{'nome':'Ana','sobrenome':'Silva'}]},
    }}))),
    todasSessoesProvider.overrideWith((ref) => Stream.value([
      SessaoLocal(id:'s1',itemId:'1',data:'2026-12-20',minutos:5,nota:'',posicao:null,inicioUtc:null,criadaEm:DateTime(2026,12,20)),
      SessaoLocal(id:'s2',itemId:'3',data:'2026-12-24',minutos:10,nota:'',posicao:null,inicioUtc:null,criadaEm:DateTime(2026,12,24)),
    ])),
    topicosItensProvider.overrideWith((ref) => Stream.value({'1':['redes'], '2':['redes','pesquisa'], '3':['dados']})),
  ], child: MaterialApp(theme: temaCotidia(brilho), home: Scaffold(
    body: BibliotecaScreen(arquivados: arquivados),
  ))));
  await tester.pumpAndSettle();
}

Finder opcaoFiltro(String texto) => find.widgetWithText(FilterChip, texto);

Future<void> tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('biblioteca larga abre e fecha detalhe sem navegar', (tester) async {
    await montarFiltros(tester, tamanho: const Size(1100, 800));
    expect(find.text('Selecione um item para ver os detalhes.'), findsOneWidget);
    await tocar(tester, find.text('Livro de redes'));
    expect(find.byType(DetalheItem), findsOneWidget);
    expect(find.text('Item não encontrado.'), findsOneWidget);
    expect(find.text('4 itens'), findsOneWidget);
    await tocar(tester, find.byTooltip('Fechar detalhes'));
    expect(find.byType(DetalheItem), findsNothing);
    await tester.binding.setSurfaceSize(const Size(390, 800));
    await tester.pumpAndSettle();
    expect(find.text('Selecione um item para ver os detalhes.'), findsNothing);
    expect(find.text('4 itens'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final arquivados in [false, true]) {
    testWidgets('tipos e estados múltiplos combinados (arquivados: $arquivados)', (tester) async {
      await montarFiltros(tester, arquivados: arquivados);
      expect(find.text('4 itens'), findsOneWidget);
      await tocar(tester, find.byTooltip('Filtros'));
      await tocar(tester, opcaoFiltro('Livro'));
      await tocar(tester, opcaoFiltro('Artigo'));
      expect(tester.widget<FilterChip>(opcaoFiltro('Livro')).selected, isTrue);
      expect(tester.widget<FilterChip>(opcaoFiltro('Artigo')).selected, isTrue);
      expect(tester.widget<FilterChip>(opcaoFiltro('Tudo')).selected, isFalse);
      await tocar(tester, opcaoFiltro('Em andamento'));
      await tocar(tester, opcaoFiltro('Concluído'));
      await tocar(tester, find.text('Aplicar filtros'));
      expect(find.text('2 itens'), findsOneWidget);
      expect(find.text('Livro de redes'), findsOneWidget);
      expect(find.text('Artigo de redes'), findsOneWidget);
      expect(find.text('Livro de dados'), findsNothing);
      expect(find.text('Curso de redes'), findsNothing);
      expect(find.byTooltip('4 filtros ativos'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'artigo');
      await tester.pumpAndSettle();
      expect(find.text('1 item'), findsOneWidget);
      await tocar(tester, find.byTooltip('Limpar busca'));
      await tocar(tester, find.byTooltip('Remover filtro Artigo'));
      expect(find.text('1 item'), findsOneWidget);
      expect(find.text('Livro de redes'), findsOneWidget);
      expect(find.byTooltip('3 filtros ativos'), findsOneWidget);
      await tocar(tester, find.byTooltip('3 filtros ativos'));
      await tocar(tester, find.text('Limpar filtros'));
      expect(find.text('4 itens'), findsOneWidget);
      expect(find.byTooltip('Filtros'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('filtros por tópicos combinam com tipos', (tester) async {
    await montarFiltros(tester);
    await tocar(tester, find.byTooltip('Filtros'));
    await tocar(tester, opcaoFiltro('redes'));
    await tocar(tester, opcaoFiltro('Livro'));
    await tocar(tester, find.text('Aplicar filtros'));
    expect(find.text('1 item'), findsOneWidget);
    expect(find.text('Livro de redes'), findsOneWidget);
    expect(find.text('Livro de dados'), findsNothing);
    await tocar(tester, find.byTooltip('Remover tópico redes'));
    expect(find.text('2 itens'), findsOneWidget);
  });

  testWidgets('desmarcar, Tudo e cancelar não altera filtros aplicados', (tester) async {
    await montarFiltros(tester);
    await tocar(tester, find.byTooltip('Filtros'));
    await tocar(tester, opcaoFiltro('Livro'));
    await tocar(tester, opcaoFiltro('Livro'));
    expect(tester.widget<FilterChip>(opcaoFiltro('Tudo')).selected, isTrue);
    await tocar(tester, opcaoFiltro('Livro'));
    await tocar(tester, opcaoFiltro('Artigo'));
    await tocar(tester, opcaoFiltro('Tudo'));
    expect(tester.widget<FilterChip>(opcaoFiltro('Artigo')).selected, isFalse);
    await tocar(tester, opcaoFiltro('Livro'));
    await tocar(tester, find.text('Aplicar filtros'));
    expect(find.text('2 itens'), findsOneWidget);
    await tocar(tester, find.byTooltip('1 filtro ativo'));
    await tocar(tester, opcaoFiltro('Artigo'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('2 itens'), findsOneWidget);
    expect(find.byTooltip('1 filtro ativo'), findsOneWidget);
    await tocar(tester, find.byTooltip('Remover filtro Livro'));
    expect(find.text('4 itens'), findsOneWidget);
  });

  for (final brilho in Brightness.values) {
    testWidgets('seleção com cor contrastante e marca em $brilho', (tester) async {
      await montarFiltros(tester, brilho: brilho);
      await tocar(tester, find.byTooltip('Filtros'));
      await tocar(tester, opcaoFiltro('Artigo'));
      final chip = tester.widget<FilterChip>(opcaoFiltro('Artigo'));
      final cores = Theme.of(tester.element(opcaoFiltro('Artigo'))).colorScheme;
      expect(chip.selected, isTrue);
      expect(chip.showCheckmark, isTrue);
      expect(chip.selectedColor, cores.primary);
      expect(chip.checkmarkColor, cores.onPrimary);
      expect(chip.labelStyle?.color, cores.onPrimary);
      expect(tester.widget<FilterChip>(opcaoFiltro('Livro')).selected, isFalse);
    });
  }

  test('busca normaliza acentos, autor, identificadores e tópicos', () {
    final i = itemFiltro('1','Introdução à ciência','livro','estudando',
      isbn:'9780306406157',doi:'10.1234/ciencia');
    expect(correspondeBuscaBiblioteca(i,'INTRODUCAO ciencia'),isTrue);
    expect(correspondeBuscaBiblioteca(i,'joao ciencia',autores:['João Costa']),isTrue);
    expect(correspondeBuscaBiblioteca(i,'https://doi.org/10.1234/ciencia'),isTrue);
    expect(correspondeBuscaBiblioteca(i,'978-0-306-40615-7'),isTrue);
    expect(correspondeBuscaBiblioteca(i,'0-306-40615-2'),isTrue);
    expect(correspondeBuscaBiblioteca(i,'geoinformacao',topicos:['geoinformação']),isTrue);
    expect(correspondeBuscaBiblioteca(i,'termo inexistente'),isFalse);
  });

  testWidgets('busca por autor, DOI, ISBN e recuperação sem resultados', (tester) async {
    await montarFiltros(tester);
    for (final (termo,titulo) in [
      ('joao goncalves','Livro de redes'),
      ('https://doi.org/10.1234/redes','Artigo de redes'),
      ('978-0-306-40615-7','Livro de redes'),
      ('pesquisa','Artigo de redes'),
    ]) {
      await tester.enterText(find.byType(TextField),termo);
      await tester.pumpAndSettle();
      expect(find.text('1 item'),findsOneWidget);
      expect(find.text(titulo),findsOneWidget);
    }
    await tester.enterText(find.byType(TextField),'não existe');
    await tester.pumpAndSettle();
    expect(find.text('Nenhum item encontrado'),findsOneWidget);
    await tocar(tester,find.text('Limpar busca e filtros'));
    expect(find.text('4 itens'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

  testWidgets('ordenação por autor e última sessão funciona na biblioteca', (tester) async {
    await montarFiltros(tester);
    await tocar(tester,find.byTooltip('Ordenar biblioteca'));
    await tocar(tester,find.text('Autor (A–Z)'));
    expect(tester.widget<ListaBiblioteca>(find.byType(ListaBiblioteca)).itens.map((i)=>i.id),
      ['2','1','4','3']);
    await tocar(tester,find.byTooltip('Ordenar biblioteca'));
    await tocar(tester,find.text('Última sessão'));
    expect(tester.widget<ListaBiblioteca>(find.byType(ListaBiblioteca)).itens.map((i)=>i.id),
      ['3','1','2','4']);
    await tocar(tester,find.byTooltip('Estante'));
    expect(tester.widget<EstanteBiblioteca>(find.byType(EstanteBiblioteca)).itens.map((i)=>i.id),
      ['3','1','2','4']);
    expect(tester.takeException(),isNull);
  });

  testWidgets('biblioteca vazia oferece acesso direto à importação bibliográfica', (tester) async {
    await montarFiltros(tester, vazia:true);
    await tocar(tester,find.text('Importar bibliografia'));
    expect(find.text('Importar BibTeX'),findsOneWidget);
    expect(find.text('Importar RIS'),findsOneWidget);
    expect(find.text('Backup completo'),findsNothing);
    expect(tester.takeException(),isNull);
  });

}
