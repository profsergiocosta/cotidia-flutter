import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../core/database/app_database.dart';

typedef _Obj = Map<String, dynamic>;
List<_Obj> _lista(dynamic v) => v is List ? v.whereType<_Obj>().toList() : [];
String _texto(dynamic v) => v is String ? v : '';
int _ordem(dynamic v) => v is int && v >= 0 ? v : 0;
String _chave(_Obj c) => c['_id_colecao'] is String ? c['_id_colecao'] as String : 'nome:${c['nome']}';
String _normal(String nome) => nome.trim().toLowerCase();
List<_Obj> _ordenadas(List<_Obj> dados) {
  final indexados = dados.asMap().entries.toList()..sort((a,b) {
    final n = _ordem(a.value['ordem']).compareTo(_ordem(b.value['ordem']));
    return n == 0 ? a.key.compareTo(b.key) : n;
  });
  return indexados.map((e) => e.value).toList();
}

class SecaoColecao {
  const SecaoColecao(this.nome, this.ate);
  final String nome;
  final String? ate;
}

class EntradaColecao {
  const EntradaColecao(this.itemId, this.secao, this.nota);
  final String itemId;
  final String? secao;
  final String nota;
}

class ColecaoLocal {
  ColecaoLocal._(_Obj c)
    : id = _chave(c), nome = _texto(c['nome']), descricao = _texto(c['descricao']),
      secoes = List.unmodifiable(_ordenadas(_lista(c['secoes']))
        .where((s) => _texto(s['nome']).isNotEmpty)
        .map((s) => SecaoColecao(_texto(s['nome']), s['ate'] is String ? s['ate'] as String : null))),
      entradas = List.unmodifiable(_ordenadas(_lista(c['entradas']))
        .where((e) => _texto(e['item']).isNotEmpty)
        .map((e) => EntradaColecao(_texto(e['item']), e['secao'] is String ? e['secao'] as String : null,
          _texto(e['nota']))));
  final String id, nome, descricao;
  final List<SecaoColecao> secoes;
  final List<EntradaColecao> entradas;

  bool pertence(String itemId) => entradas.any((e) => e.itemId == itemId);

  /// Igual à Web: práticas e arquivados não contam no percentual de conclusão.
  ({int concluidos, int total}) progresso(Iterable<ItemLocal> itens) {
    final ids = entradas.map((e) => e.itemId).toSet();
    final ativos = itens.where((i) => ids.contains(i.id) && !i.arquivado && i.tipo != 'pratica').toList();
    return (concluidos: ativos.where((i) => i.status == 'concluido').length, total: ativos.length);
  }
}

/// Usa a tabela Drift DadosWeb, já populada pelas importações anteriores.
/// Todas as alterações leem e atualizam a mesma linha em uma transação,
/// preservando consultas, metadados e demais campos do formato Web.
class ColecoesRepository {
  ColecoesRepository(this.db);
  final AppDatabase db;

  _Obj _decodificar(DadosWebLocal? r) => r == null ? <String,dynamic>{} : jsonDecode(r.json) as _Obj;
  Stream<List<ColecaoLocal>> observar() => db.select(db.dadosWeb).watchSingleOrNull()
    .map((r) => _lista(_decodificar(r)['colecoes']).map(ColecaoLocal._).toList());
  Future<List<ColecaoLocal>> listar() async => _lista(_decodificar(await db.select(db.dadosWeb).getSingleOrNull())['colecoes'])
    .map(ColecaoLocal._).toList();

  Future<T> _editar<T>(T Function(_Obj extras, List<_Obj> cs) operacao) => db.transaction(() async {
    final extras = _decodificar(await db.select(db.dadosWeb).getSingleOrNull());
    final cs = _lista(extras['colecoes']);
    final r = operacao(extras, cs);
    extras['colecoes'] = cs;
    await db.into(db.dadosWeb).insertOnConflictUpdate(
      DadosWebCompanion.insert(id: const Value(1), json: jsonEncode(extras)));
    return r;
  });

  _Obj _encontrar(List<_Obj> cs, String id) =>
    cs.firstWhere((c) => _chave(c) == id, orElse: () => throw const FormatException('Coleção não encontrada.'));

  Future<String> salvar({String? id, required String nome, String descricao = ''}) => _editar((extras, cs) {
    nome = nome.trim();
    if (nome.isEmpty || nome.length > 200 || descricao.length > 20000) {
      throw const FormatException('Informe um nome de até 200 caracteres e uma descrição de até 20.000.');
    }
    if (cs.any((c) => _chave(c) != id && _normal(_texto(c['nome'])) == _normal(nome))) {
      throw const FormatException('Já existe uma coleção com este nome.');
    }
    final novoId = id ?? 'id:${const Uuid().v4()}';
    if (id == null) {
      cs.add({'_id_colecao':novoId, 'nome':nome, 'descricao':descricao.trim(), 'secoes':[], 'entradas':[]});
    } else {
      final c = _encontrar(cs,id);
      final antigo = _texto(c['nome']);
      c['_id_colecao'] = id;
      c['nome'] = nome;
      c['descricao'] = descricao.trim();
      for (final meta in _lista(extras['metas_recorte'])) {
        if (meta['colecao'] == antigo) {
          meta['colecao'] = nome;
        }
      }
    }
    return novoId;
  });

  Future<void> excluir(String id) => db.transaction(() async {
    await _editar((extras, cs) {
    final c = _encontrar(cs,id);
    extras['metas_recorte'] = _lista(extras['metas_recorte']).where((m) => m['colecao'] != c['nome']).toList();
    cs.remove(c);
    });
    await (db.update(db.cartoes)..where((t)=>t.colecaoId.equals(id))).write(const CartoesCompanion(colecaoId:Value(null)));
    await (db.update(db.anotacoes)..where((t)=>t.colecaoId.equals(id))).write(const AnotacoesCompanion(colecaoId:Value(null)));
  });

  Future<void> adicionar(String id, Iterable<String> ids) => db.transaction(() async {
    final existentes = (await db.select(db.itens).get()).map((i) => i.id).toSet();
    final selecionados = ids.toSet();
    if (!existentes.containsAll(selecionados)) throw const FormatException('Um dos itens não existe.');
    await _editar((_, cs) {
      final c = _encontrar(cs,id);
      final es = _lista(c['entradas']);
      for (final item in selecionados) {
        if (es.any((e) => e['item'] == item)) continue;
        es.add({'item':item,'secao':null,'ordem':_proxima(es,null),'nota':''});
      }
      c['entradas'] = es;
    });
  });

  int _proxima(List<_Obj> es, String? secao) => es.where((e) => e['secao'] == secao)
    .fold<int>(0, (n,e) => _ordem(e['ordem']) >= n ? _ordem(e['ordem']) + 1 : n);

  Future<void> remover(String id, String item) => _editar((_,cs) {
    final c = _encontrar(cs,id);
    c['entradas'] = _lista(c['entradas']).where((e) => e['item'] != item).toList();
  });

  Future<void> salvarSecao(String id, {String? anterior, required String nome, String? ate}) => _editar((_,cs) {
    nome = nome.trim();
    if (nome.isEmpty || nome.length > 200) throw const FormatException('Informe um nome de até 200 caracteres.');
    final c = _encontrar(cs,id);
    final ss = _lista(c['secoes']);
    if (ss.any((s) => s['nome'] != anterior && _normal(_texto(s['nome'])) == _normal(nome))) {
      throw const FormatException('Já existe uma seção com este nome.');
    }
    if (anterior == null) {
      final ordem = ss.fold<int>(0, (n,s) => _ordem(s['ordem']) >= n ? _ordem(s['ordem'])+1 : n);
      ss.add({'nome':nome,'ate':ate,'ordem':ordem});
    } else {
      final s = ss.firstWhere((s) => s['nome'] == anterior,
        orElse: () => throw const FormatException('Seção não encontrada.'));
      s['nome'] = nome; s['ate'] = ate;
      for (final e in _lista(c['entradas'])) {
        if (_normal(_texto(e['secao'])) == _normal(anterior)) {
          e['secao'] = nome;
        }
      }
    }
    c['secoes'] = ss;
  });

  Future<void> excluirSecao(String id, String nome) => _editar((_,cs) {
    final c = _encontrar(cs,id);
    final es = _lista(c['entradas']);
    final movidos = _ordenadas(es).where((e) => _normal(_texto(e['secao'])) == _normal(nome)).toList();
    var ordem = _proxima(es,null);
    for (final e in movidos) {
      e['secao'] = null; e['ordem'] = ordem++;
    }
    c['secoes'] = _lista(c['secoes']).where((s) => s['nome'] != nome).toList();
  });

  Future<void> editarEntrada(String id, String item, {required String? secao, required String nota}) => _editar((_,cs) {
    if (nota.length > 20000) throw const FormatException('Nota muito longa.');
    final c = _encontrar(cs,id);
    if (secao != null && !_lista(c['secoes']).any((s) => s['nome'] == secao)) {
      throw const FormatException('Seção não encontrada.');
    }
    final es = _lista(c['entradas']);
    final e = es.firstWhere((e) => e['item'] == item,
      orElse: () => throw const FormatException('Item não encontrado na coleção.'));
    if (e['secao'] != secao) {
      e['ordem'] = _proxima(es,secao);
      e['secao'] = secao;
    }
    e['nota'] = nota.trim();
  });

  Future<void> mover(String id, String item, int passo) => _editar((_,cs) {
    final c = _encontrar(cs,id);
    final es = _lista(c['entradas']);
    final e = es.firstWhere((e) => e['item'] == item,
      orElse: () => throw const FormatException('Item não encontrado na coleção.'));
    final grupo = _ordenadas(es.where((x) => x['secao'] == e['secao']).toList());
    final i = grupo.indexOf(e), j = i + passo;
    if (j < 0 || j >= grupo.length) return;
    grupo[i] = grupo[j]; grupo[j] = e;
    for (var k = 0; k < grupo.length; k++) {
      grupo[k]['ordem'] = k;
    }
  });
}
