import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../core/database/app_database.dart';
import 'regras_item.dart';
import 'referencias_repository.dart';
import 'topicos_itens.dart';
import 'metadados_bibliograficos.dart';

class BibliotecaRepository {
  BibliotecaRepository(this.db, {DateTime Function()? clock})
      : clock = clock ?? DateTime.now;
  final AppDatabase db;
  final DateTime Function() clock;

  Stream<List<ItemLocal>> observar({bool arquivados = false}) {
    return (db.select(db.itens)
      ..where((t) => t.arquivado.equals(arquivados))
      ..orderBy([(t) => OrderingTerm.desc(t.atualizadoEm)])).watch();
  }

  Stream<ItemLocal?> observarItem(String id) => (db.select(db.itens)
      ..where((t) => t.id.equals(id))).watchSingleOrNull();

  Stream<Map<String, List<String>>> observarTopicos() => db.select(db.dadosWeb).watchSingleOrNull()
    .map((r) => lerTopicosItens(r?.json));

  Future<List<String>> topicosDoItem(String id) async =>
    lerTopicosItens((await db.select(db.dadosWeb).getSingleOrNull())?.json)[id] ?? [];

  Map<String,dynamic> _metadadosItem(String? json, String id) {
    final extras = json == null ? <String,dynamic>{} : objetoMeta(jsonDecode(json));
    return Map<String,dynamic>.of(objetoMeta(objetoMeta(extras['itens'])[id]));
  }

  Future<Map<String,dynamic>> metadadosDoItem(String id) async =>
    _metadadosItem((await db.select(db.dadosWeb).getSingleOrNull())?.json,id);

  Stream<Map<String,dynamic>> observarMetadados(String id) => db.select(db.dadosWeb)
    .watchSingleOrNull().map((r) => _metadadosItem(r?.json,id));

  Future<String> salvar({
    String? id,
    required String titulo,
    required TipoItem tipo,
    required StatusItem status,
    String notas = '',
    String? doi,
    String? isbn,
    String url = '',
    int? posicao,
    int? total,
    String medida = '',
    bool? producao,
    int? anoBibliografico,
    Map<String, dynamic>? metadadosBibliograficos,
    Map<String, dynamic> metadadosManuais = const {},
    List<Map<String, dynamic>>? referenciasCrossref,
    List<String>? topicos,
    int? metaSemanal,
    bool alterarMetaSemanal = false,
  }) async {
    validarEdicaoMeta(metadadosManuais);
    titulo = titulo.trim();
    if (titulo.isEmpty || titulo.length > 500) {
      throw const FormatException('Informe um título de até 500 caracteres.');
    }
    url = url.trim();
    if (url.length > 16384) throw const FormatException('URL: limite de 16.384 caracteres.');
    if (url.isNotEmpty) {
      final uri = Uri.tryParse(url);
      if (uri == null || !['http', 'https'].contains(uri.scheme) || uri.host.isEmpty) {
        throw const FormatException('Informe um endereço HTTP ou HTTPS válido.');
      }
    }
    if (metaSemanal != null && (metaSemanal < 1 || metaSemanal > 7)) {
      throw const FormatException('Escolha de 1 a 7 dias por semana.');
    }
    final tags = topicos == null ? null : normalizarTopicosItens(topicos);
    final doiLimpo = normalizarDoi(doi);
    final isbnLimpo = normalizarIsbn(isbn);
    return db.transaction(() async {
      final existing = id == null ? null : await (db.select(db.itens)
        ..where((t) => t.id.equals(id))).getSingleOrNull();
      if (id != null && existing == null) throw StateError('Item não encontrado.');
      final agora = clock();
      final progresso = aplicarStatus(
        anterior: existing == null ? StatusItem.queroEstudar : StatusItem.fromCode(existing.status),
        novo: status,
        progresso: ProgressoItem(posicao: posicao, total: total,
            iniciadoEm: existing?.iniciadoEm, concluidoEm: existing?.concluidoEm),
        hoje: agora, percentual: medida == 'percentual',
      );
      final itemId = id ?? const Uuid().v4();
      final dados = ItensCompanion(
        id: Value(itemId), titulo: Value(titulo), tipo: Value(tipo.name),
        status: Value(status.codigo), notas: Value(notas), doi: Value(doiLimpo),
        isbn: Value(isbnLimpo), url: Value(url), posicao: Value(progresso.posicao),
        total: Value(progresso.total), medida: Value(medida),
        ano: metadadosManuais.containsKey('ano') ? Value(metadadosManuais['ano'] as int?) :
          (anoBibliografico != null && existing?.ano == null ? Value(anoBibliografico) : const Value.absent()),
        grau: metadadosManuais.containsKey('grau') ? Value(metadadosManuais['grau'] as String? ?? '') : const Value.absent(),
        iniciadoEm: Value(progresso.iniciadoEm), concluidoEm: Value(progresso.concluidoEm),
        producao: producao == null ? const Value.absent() : Value(producao),
        metaSemanal: alterarMetaSemanal || metaSemanal != null ? Value(metaSemanal) : const Value.absent(),
        criadoEm: existing == null ? Value(agora.toUtc()) : const Value.absent(),
        atualizadoEm: Value(agora.toUtc()),
      );
      final conflitos = await (db.select(db.itens)..where((t) {
        Expression<bool> chave = const Constant(false);
        if (doiLimpo != null) chave = chave | t.doi.equals(doiLimpo);
        if (isbnLimpo != null) chave = chave | t.isbn.equals(isbnLimpo);
        return t.id.equals(itemId).not() & chave;
      })).get();
      if (conflitos.isNotEmpty) throw const FormatException('Já existe um item com este DOI ou ISBN.');
      if (existing == null) {
        await db.into(db.itens).insert(dados);
      } else {
        await (db.update(db.itens)..where((t) => t.id.equals(itemId))).write(dados);
      }
      if (tags != null || metadadosBibliograficos != null || metadadosManuais.keys.any(camposMeta.contains) || referenciasCrossref != null ||
          (existing != null && existing.doi != doiLimpo)) {
        final r = await db.select(db.dadosWeb).getSingleOrNull();
        final extras = r == null ? <String, dynamic>{} : jsonDecode(r.json) as Map<String, dynamic>;
        final itens = extras['itens'] is Map<String, dynamic> ? extras['itens'] as Map<String, dynamic> : <String, dynamic>{};
        final meta = itens[itemId] is Map<String, dynamic> ? itens[itemId] as Map<String, dynamic> : <String, dynamic>{};
        itens[itemId] = aplicarEdicaoMeta(preencherMetadados(meta, metadadosBibliograficos ?? const {}),
          {for (final e in metadadosManuais.entries) if (camposMeta.contains(e.key)) e.key:e.value});
        extras['itens'] = itens;
        if (tags != null) {
          final registros = extras['registros'] is Map<String, dynamic>
            ? extras['registros'] as Map<String, dynamic> : <String, dynamic>{};
          final registro = registros[itemId] is Map<String, dynamic>
            ? registros[itemId] as Map<String, dynamic> : <String, dynamic>{};
          registro['topicos'] = tags;
          registros[itemId] = registro;
          extras['registros'] = registros;
        }
        if (referenciasCrossref != null || (existing != null && existing.doi != doiLimpo)) {
          substituirReferenciasCrossref(extras, itemId, referenciasCrossref ?? [], doiLimpo);
        }
        await db.into(db.dadosWeb).insertOnConflictUpdate(DadosWebCompanion.insert(
          id: const Value(1), json: jsonEncode(extras)));
      }
      return itemId;
    });
  }

  /// Altera apenas o estado e os campos de progresso derivados, sem sobrescrever
  /// notas, URL, metadados bibliográficos ou outros dados do item.
  Future<void> alterarStatus(String id, StatusItem novo) => db.transaction(() async {
    final atual = await (db.select(db.itens)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (atual == null) throw StateError('Item não encontrado.');
    final anterior = StatusItem.fromCode(atual.status);
    if (anterior == novo) return;
    final agora = clock();
    final progresso = aplicarStatus(anterior: anterior, novo: novo,
      progresso: ProgressoItem(posicao: atual.posicao, total: atual.total,
        iniciadoEm: atual.iniciadoEm, concluidoEm: atual.concluidoEm),
      hoje: agora, percentual: atual.medida == 'percentual');
    await (db.update(db.itens)..where((t) => t.id.equals(id))).write(ItensCompanion(
      status: Value(novo.codigo), posicao: Value(progresso.posicao), total: Value(progresso.total),
      iniciadoEm: Value(progresso.iniciadoEm), concluidoEm: Value(progresso.concluidoEm),
      atualizadoEm: Value(agora.toUtc())));
  });

  Future<void> definirMetaSemanal(String id, int? dias) async {
    if (dias != null && (dias < 1 || dias > 7)) {
      throw const FormatException('Escolha de 1 a 7 dias por semana.');
    }
    final alterados = await (db.update(db.itens)..where((t) => t.id.equals(id))).write(
      ItensCompanion(metaSemanal: Value(dias), atualizadoEm: Value(clock().toUtc())));
    if (alterados != 1) {
      throw StateError('Item não encontrado.');
    }
  }

  Future<void> arquivar(String id, bool value) async {
    await (db.update(db.itens)..where((t) => t.id.equals(id))).write(
      ItensCompanion(arquivado: Value(value), atualizadoEm: Value(clock().toUtc())));
  }

  Future<void> definirPrazo(String id,DateTime? data)async{
    final n=await (db.update(db.itens)..where((t)=>t.id.equals(id))).write(ItensCompanion(
      terminarAte:Value(data==null?null:dataCivil(data)),atualizadoEm:Value(clock().toUtc())));
    if(n!=1) throw const FormatException('Item não encontrado.');
  }

  /// Exclui o item, suas sessões e vínculos. Cartões ficam soltos (FK SET NULL).
  Future<void> excluir(String id)=>db.transaction(()async{
    if(id=='cotidia:revisao-cartoes') throw const FormatException('A prática automática de revisão não pode ser excluída.');
    final timer=await db.select(db.cronometros).getSingleOrNull();
    if(timer?.itemId==id) throw const FormatException('Encerre o cronômetro antes de excluir.');
    final r=await db.select(db.dadosWeb).getSingleOrNull();
    if(r!=null){
      final extras=jsonDecode(r.json) as Map<String,dynamic>;
      for(final chave in ['itens','registros','producao_estados']){
        final m=extras[chave];
        if(m is Map<String,dynamic>) m.remove(id);
      }
      final cs=extras['colecoes'];
      if(cs is List){
        for(final c in cs.whereType<Map<String,dynamic>>()){
          final es=c['entradas'];
          if(es is List) c['entradas']=es.where((e)=>e is Map&&e['item']!=id).toList();
        }
      }
      extras['referencias'] = referenciasLocais(extras).where((r) => r.item != id)
        .map((r) => {...r.toJson(), if (r.alvo == id) 'alvo': null}).toList();
      final consultas=extras['consultas'];
      if(consultas is List) extras['consultas']=consultas.where((c)=>c is Map&&c['de']!=id&&c['para']!=id).toList();
      await (db.update(db.dadosWeb)..where((t)=>t.id.equals(r.id))).write(DadosWebCompanion(json:Value(jsonEncode(extras))));
    }
    final n=await (db.delete(db.itens)..where((t)=>t.id.equals(id))).go();
    if(n!=1) throw const FormatException('Item não encontrado.');
  });
}
