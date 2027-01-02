// Entrada exclusiva para capturas de demonstração. Não é usada no APK normal.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:cotidia/app/app.dart';
import 'package:cotidia/app/providers.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/biblioteca/biblioteca_repository.dart';
import 'package:cotidia/features/biblioteca/regras_item.dart';
import 'package:cotidia/features/biblioteca/referencias_repository.dart';
import 'package:cotidia/features/estudo/estudo_repository.dart';
import 'package:cotidia/features/cartoes/cartoes_repository.dart';
import 'package:cotidia/features/caderno/anotacoes_repository.dart';
import 'package:cotidia/features/colecoes/colecoes_repository.dart';
import 'package:cotidia/features/producoes/producoes_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Nunca abre o arquivo de banco de dados do usuário.
  final db = AppDatabase(NativeDatabase.memory());
  final biblioteca = BibliotecaRepository(db);
  final estudo = EstudoRepository(db);
  final colecoes = ColecoesRepository(db);
  final producoes = ProducoesRepository(db);
  final cartoes = CartoesRepository(db);
  final notas = AnotacoesRepository(db);
  final hoje = DateTime.now();
  final livro = await biblioteca.salvar(titulo: 'Introdução à programação',
    tipo: TipoItem.livro, status: StatusItem.estudando, posicao: 84,
    total: 240, medida: 'paginas');
  final artigo = await biblioteca.salvar(titulo: 'Aprendizagem ativa',
    tipo: TipoItem.artigo, status: StatusItem.estudando, posicao: 8,
    total: 12, medida: 'paginas', doi: '10.5555/cotidia-demo-artigo',
    referenciasCrossref: [
      {'titulo': 'Práticas de aprendizagem (exemplo fictício)',
        'texto': 'Práticas de aprendizagem — referência fictícia de demonstração.',
        'doi': '10.5555/cotidia-demo-referencia'},
    ]);
  // Dados sintéticos para demonstrar referência vinculada e não cadastrada.
  await ReferenciasRepository(db).ligar(artigo, livro);
  final curso = await biblioteca.salvar(titulo: 'Programação funcional',
    tipo: TipoItem.curso, status: StatusItem.estudando, posicao: 4,
    total: 12, medida: 'aulas');
  final pratica = await biblioteca.salvar(titulo: 'Inglês — prática diária',
    tipo: TipoItem.pratica, status: StatusItem.estudando);
  final tutorial = await biblioteca.salvar(titulo: 'Tutorial de funções puras',
    tipo: TipoItem.documentacao, status: StatusItem.estudando, producao: true);
  await producoes.marcar(tutorial, EtapaProducao.produzindo);
  final manuscrito = await biblioteca.salvar(titulo: 'Aprender com projetos',
    tipo: TipoItem.artigo, status: StatusItem.queroEstudar, producao: true);
  await producoes.marcar(manuscrito, EtapaProducao.planejada);
  await biblioteca.definirMetaSemanal(livro, 3);
  await biblioteca.definirMetaSemanal(pratica, 5);
  await biblioteca.definirMetaSemanal(curso, 3);
  await biblioteca.definirPrazo(artigo, hoje.add(const Duration(days: 3)));
  await biblioteca.definirPrazo(tutorial, hoje.add(const Duration(days: 6)));
  final trilha = await colecoes.salvar(nome: 'Fundamentos de computação',
    descricao: 'Minha trilha de aprendizagem');
  await colecoes.adicionar(trilha, [livro, curso, artigo]);
  await colecoes.salvarSecao(trilha, nome: 'Fundamentos');
  await colecoes.editarEntrada(trilha, livro, secao: 'Fundamentos',
    nota: 'Revisar conceitos e fazer exercícios.');
  await colecoes.editarEntrada(trilha, curso, secao: 'Fundamentos',
    nota: 'Acompanhar as aulas e registrar dúvidas.');
  for (var i = 42; i >= 0; i--) {
    if (i % 3 != 1) {
      final dia = hoje.subtract(Duration(days: i));
      await estudo.registrar(i.isEven ? livro : curso, minutos: 25 + i % 4 * 10,
        data: dia, nota: i == 0 ? 'Revisei os conceitos de funções e composição.' : '');
    }
  }
  await estudo.registrar(tutorial, minutos: 50, data: hoje.subtract(const Duration(days: 1)),
    nota: 'Escrevi os exemplos do tutorial.');
  await notas.salvar(titulo: 'Funções puras', texto: '## Ideia central\n'
    'Uma função pura não altera o estado externo.\n\n'
    '- [x] Ler os exemplos\n- [ ] Escrever um exercício\n\n'
    '**Próximo passo:** composição de funções.', itemId: curso,
    colecaoId: trilha, topicos: ['programação', 'funções'], fixada: true);
  await notas.salvar(titulo: 'Como estudar melhor', texto: 'Revisar em intervalos e explicar com minhas palavras.',
    itemId: artigo, topicos: ['aprendizagem']);
  await notas.salvar(titulo: 'Planejamento da semana', texto: '- [ ] Ler artigo\n- [x] Revisar exercícios', topicos: ['planejamento']);
  await notas.salvar(titulo: 'Ideias para o tutorial', texto: 'Incluir um exemplo curto sobre composição de funções.', itemId: tutorial, topicos: ['projetos']);
  await cartoes.salvar(frente: 'O que é uma função pura?',
    verso: 'Seu resultado depende somente dos argumentos, sem efeitos colaterais.',
    itemId: curso, topicos: ['programação', 'funções'], colecaoId: trilha);
  await cartoes.salvar(frente: 'O que é composição de funções?',
    verso: 'Usar o resultado de uma função como entrada de outra.',
    itemId: curso, topicos: ['programação']);
  await cartoes.salvar(frente: 'Por que revisar em intervalos?',
    verso: 'Para fortalecer a lembrança ao recuperar ativamente o conhecimento.',
    itemId: artigo, topicos: ['aprendizagem']);
  runApp(ProviderScope(overrides: [databaseProvider.overrideWithValue(db)],
    child: const CotidiaApp()));
}
