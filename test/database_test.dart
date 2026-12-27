import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:cotidia/core/database/app_database.dart';
import 'package:cotidia/features/biblioteca/biblioteca_repository.dart';
import 'package:cotidia/features/biblioteca/regras_item.dart';
import 'package:cotidia/features/estudo/estudo_repository.dart';

void main() {
  late AppDatabase db;
  late BibliotecaRepository biblioteca;
  late EstudoRepository estudo;
  final hoje = DateTime(2026, 12, 27);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    biblioteca = BibliotecaRepository(db, clock: () => hoje);
    estudo = EstudoRepository(db, clock: () => hoje);
  });
  tearDown(() async => db.close());

  test('item, sessão, progresso e arquivamento', () async {
    final id = await biblioteca.salvar(titulo: 'RDF', tipo: TipoItem.livro,
        status: StatusItem.queroEstudar, total: 120);
    await estudo.registrar(id, minutos: 25, data: hoje, posicao: 30, nota: 'Teste');
    final i = await biblioteca.observarItem(id).first;
    expect(i!.status, 'estudando');
    expect(i.posicao, 30);
    expect((await estudo.observar(id).first).single.minutos, 25);
    await biblioteca.arquivar(id, true);
    expect(await biblioteca.observar().first, isEmpty);
    expect((await biblioteca.observar(arquivados: true).first).single.id, id);
  });

  test('DOI duplicado não altera o banco', () async {
    await biblioteca.salvar(titulo: 'A', tipo: TipoItem.artigo,
        status: StatusItem.queroEstudar, doi: '10.1000/abc');
    await expectLater(biblioteca.salvar(titulo: 'B', tipo: TipoItem.artigo,
        status: StatusItem.queroEstudar, doi: 'https://doi.org/10.1000/ABC'),
        throwsFormatException);
    expect((await biblioteca.observar().first).length, 1);
  });

  test('sessão inválida não avança o item', () async {
    final id = await biblioteca.salvar(titulo: 'RDF', tipo: TipoItem.livro,
      status: StatusItem.queroEstudar, total: 120);
    await expectLater(estudo.registrar(id, minutos: 25, data: hoje, posicao: 130),
      throwsFormatException);
    expect((await estudo.observar(id).first), isEmpty);
    expect((await biblioteca.observarItem(id).first)!.status, 'quero_estudar');
  });
}
