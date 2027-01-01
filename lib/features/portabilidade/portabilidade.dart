import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../core/database/app_database.dart';
import '../biblioteca/regras_item.dart';
import '../biblioteca/referencias_repository.dart';
import '../biblioteca/consultas_repository.dart';
import '../cartoes/cartoes_repository.dart';
import '../producoes/producoes_repository.dart';
import '../progresso/metas_repository.dart';
import '../caderno/anotacoes_repository.dart';

const limiteArquivoWeb = 5 * 1024 * 1024;
const limiteJsonBackup = 50 * 1024 * 1024;
typedef Objeto = Map<String, dynamic>;

Objeto _obj(dynamic v) {
  if (v is! Map<String, dynamic>) throw const FormatException('Esperava um objeto JSON.');
  return v;
}
List<Objeto> _lista(dynamic v) {
  if (v == null) return [];
  if (v is! List || v.length > 20000) throw const FormatException('Lista inválida ou grande demais.');
  return v.map(_obj).toList();
}
String _str(Objeto o, String k, {int max = 100000, bool obrigatorio = false}) {
  final v = o[k] ?? '';
  if (v is! String || v.length > max || (obrigatorio && v.trim().isEmpty)) {
    throw FormatException('Campo "$k" inválido.');
  }
  return v;
}
int? _int(Objeto o, String k, int min, int max) {
  final v = o[k];
  if (v == null) return null;
  if (v is! int || v < min || v > max) throw FormatException('Campo "$k" fora dos limites.');
  return v;
}
String? _dia(dynamic v) {
  if (v == null || v == '') return null;
  if (v is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(v) ||
      DateTime.tryParse(v) == null || dataCivil(DateTime.parse(v)) != v) {
    throw const FormatException('Data civil inválida.');
  }
  return v;
}
DateTime? _momento(dynamic v) {
  if (v == null || v == '') return null;
  if (v is! String || DateTime.tryParse(v) == null) throw const FormatException('Data/hora inválida.');
  return DateTime.parse(v).toUtc();
}
List<String> _topicos(dynamic v) {
  if (v == null) return [];
  if (v is! List || v.length > 50 || v.any((t) => t is! String || t.length > 80)) {
    throw const FormatException('Tópicos inválidos.');
  }
  return v.cast<String>().map((t) => t.trim().toLowerCase()).where((t) => t.isNotEmpty).toSet().toList();
}
String _escolha(String valor, Iterable<String> opcoes, String padrao) {
  if (valor.isEmpty) return padrao;
  if (!opcoes.contains(valor)) throw FormatException('Valor desconhecido: $valor');
  return valor;
}
Objeto lerArquivoWeb(List<int> bytes, {bool backup = false}) {
  if (bytes.length > (backup ? limiteJsonBackup : limiteArquivoWeb)) throw const FormatException('O arquivo JSON excede o limite permitido.');
  final dados = _obj(jsonDecode(utf8.decode(bytes)));
  if (dados['formato'] != 'academic-tracker' || dados['versao'] != 1) {
    throw const FormatException('Selecione uma exportação JSON do Cotidia Web (versão 1).');
  }
  for (final k in ['itens','registros','sessoes','cartoes','colecoes','consultas','metas_recorte','_anotacoes','_rodadas_revisao','_referencias']) {
    _lista(dados[k]);
  }
  return dados;
}

class ResumoImportacao {
  int itens = 0, sessoes = 0, cartoes = 0, existentes = 0, colecoes = 0, consultas = 0, anotacoes = 0;
  final avisos = <String>[];
  final mapaItens = <String,String>{};
  String get descricao => '$itens itens novos · $sessoes sessões novas · $cartoes cartões novos\n'
      '$anotacoes anotações livres novas · $existentes registros já existentes preservados';
}
class _Previa implements Exception {
  _Previa(this.resumo);
  final ResumoImportacao resumo;
}

class PortabilidadeRepository {
  PortabilidadeRepository(this.db, {DateTime Function()? clock}) : clock = clock ?? DateTime.now;
  final AppDatabase db;
  final DateTime Function() clock;
  Future<Objeto> _extras() async {
    final r = await db.select(db.dadosWeb).getSingleOrNull();
    return r == null ? <String, dynamic>{} : _obj(jsonDecode(r.json));
  }
  Future<void> _guardarExtras(Objeto extras) async {
    await db.into(db.dadosWeb).insertOnConflictUpdate(
      DadosWebCompanion.insert(id: const Value(1), json: jsonEncode(extras)));
  }

  Future<ResumoImportacao> importar(Objeto dados, {bool previa = false, bool backup = false}) async {
    // Validação também para consumidores fora da interface.
    lerArquivoWeb(utf8.encode(jsonEncode(dados)),backup:backup);
    try {
      return await db.transaction(() async {
        final resumo = await _aplicar(dados);
        if (previa) throw _Previa(resumo);
        return resumo;
      });
    } on _Previa catch (e) {
      return e.resumo;
    }
  }

  Future<ResumoImportacao> _aplicar(Objeto dados) async {
    final r = ResumoImportacao();
    final nativo = dados['_cotidia_offline'] == 1;
    String? localId(Objeto o) {
      if (!nativo || o['_id_local'] == null) return null;
      final id = _str(o, '_id_local', max: 100);
      if (!RegExp(r'^[a-zA-Z0-9:_-]+$').hasMatch(id)) throw const FormatException('Identificador local inválido.');
      return id;
    }
    final agora = clock().toUtc();
    final extras = await _extras();
    final metaItens = _obj(extras['itens'] ?? <String, dynamic>{});
    final metaRegs = _obj(extras['registros'] ?? <String, dynamic>{});
    final etapas = _obj(extras['producao_estados'] ?? <String,dynamic>{});
    if (nativo && extras['autor_local'] == null && dados['_autor_local'] is String) {
      extras['autor_local'] = _str(dados,'_autor_local',max:200).trim();
    }
    final refs = <String, String>{};
    final registros = <String, Objeto>{};
    for (final reg in _lista(dados['registros'])) {
      final ref = _str(reg, 'item', max: 50, obrigatorio: true);
      if (registros.containsKey(ref)) throw const FormatException('Registro duplicado no arquivo.');
      registros[ref] = reg;
    }
    final existentes = await db.select(db.itens).get();
    for (final i in _lista(dados['itens'])) {
      final ref = _str(i, 'ref', max: 50, obrigatorio: true);
      if (refs.containsKey(ref)) throw const FormatException('Referência repetida no arquivo.');
      final reg = registros.remove(ref) ?? <String, dynamic>{};
      final titulo = _str(i, 'titulo', max: 500, obrigatorio: true).trim();
      final tipoOriginal = _str(i, 'tipo', max: 30);
      final tipo = _escolha(tipoOriginal == 'dissertacao' ? 'tese' : tipoOriginal,
        TipoItem.values.map((t) => t.name), 'outro');
      final doi = normalizarDoi(_str(i, 'doi', max: nativo ? limiteJsonBackup : 200));
      final isbn = normalizarIsbn(_str(i, 'isbn', max: 20));
      // IDs nativos distinguem itens homônimos; o ZIP também aceita URLs longas já salvas.
      final url = _str(i, 'url', max: nativo ? limiteJsonBackup : 1000);
      if (url.isNotEmpty && !(url.toLowerCase().startsWith('https://') || url.toLowerCase().startsWith('http://'))) {
        throw const FormatException('URL inválida.');
      }
      final origemId = localId(i);
      final possiveis = existentes.where((e) =>
        (origemId != null && e.id == origemId) ||
        (doi != null && doi == e.doi) || (isbn != null && isbn == e.isbn) ||
        (origemId == null && doi == null && isbn == null && e.doi == null && e.isbn == null &&
          e.tipo == tipo && e.url == url && e.titulo.toLowerCase() == titulo.toLowerCase())).toList();
      if (possiveis.length > 1) throw FormatException('Identificação ambígua para "$titulo".');
      final e = possiveis.isEmpty ? null : possiveis.single;
      if (e != null && ((doi != null && e.doi != null && doi != e.doi) ||
          (isbn != null && e.isbn != null && isbn != e.isbn))) {
        throw FormatException('DOI/ISBN conflitantes para "$titulo".');
      }
      final id = e?.id ?? origemId ?? const Uuid().v4();
      if (refs.containsValue(id)) throw FormatException('Itens duplicados no arquivo: "$titulo".');
      refs[ref] = id;
      r.mapaItens[ref] = id;
      final statusOriginal = _str(reg, 'status', max: 30);
      final status = _escolha(statusOriginal == 'abandonado' ? 'pausado' : statusOriginal,
        StatusItem.values.map((s) => s.codigo), 'quero_estudar');
      final medida = _escolha(_str(reg, 'medida', max: 30),
        ['', 'percentual', 'posicoes', 'paginas', 'capitulos', 'aulas', 'minutos', 'secoes','unidades'], '');
      final limiteProgresso = nativo ? 0x7fffffffffffffff : 1000000;
      final total = _int(reg, 'total', 1, limiteProgresso) ?? _int(i, 'paginas_total', 1, 100000);
      final posicao = _int(reg, 'posicao', 0, limiteProgresso);
      final criado = _momento(reg['criado_em']) ?? agora;
      final atualizado = _momento(reg['atualizado_em']) ?? criado;
      final grau = _str(i, 'grau', max: 30);
      if (e == null) {
        await db.into(db.itens).insert(ItensCompanion.insert(id: id, titulo: titulo,
          tipo: Value(tipo), status: Value(status), grau: Value(tipoOriginal == 'dissertacao' && grau.isEmpty ? 'mestrado' : grau),
          doi: Value(doi), isbn: Value(isbn), url: Value(url), ano: Value(_int(i,'ano',1,3000)),
          notas: Value(_str(reg, 'notas', max: nativo ? limiteJsonBackup : 100000)), avaliacao: Value(_int(reg,'avaliacao',0,5)),
          posicao: Value(posicao), total: Value(total), medida: Value(medida),
          iniciadoEm: Value(_dia(reg['iniciado_em'])), concluidoEm: Value(_dia(reg['concluido_em'])),
          metaSemanal: Value(_int(reg,'meta_semanal',1,7)), terminarAte: Value(_dia(reg['terminar_ate'])),
          arquivado: Value(reg['arquivado'] == true || statusOriginal == 'abandonado'),
          producao: Value(reg['producao'] == true), criadoEm: criado, atualizadoEm: atualizado));
        if (reg['producao'] == true && nativo) {
          etapas[id] = EtapaProducao.ler(reg['_etapa_producao']).name;
        }
        r.itens++;
        existentes.add((await (db.select(db.itens)..where((t) => t.id.equals(id))).getSingle()));
      } else {
        r.existentes++;
      }
      // Campos bibliográficos e tópicos são preservados na próxima exportação.
      metaItens.putIfAbsent(id, () => <String, dynamic>{
        for (final k in ['autores','onde','editora','titulo_obra','volume','numero','paginas','edicao','paginas_total'])
          if (i.containsKey(k)) k: i[k],
      });
      metaRegs.putIfAbsent(id, () => <String, dynamic>{'topicos': _topicos(reg['topicos'])});
    }
    if (registros.isNotEmpty) throw const FormatException('Registro aponta para item inexistente.');
    String vinculo(dynamic ref) {
      final id = refs[ref];
      if (id == null) throw const FormatException('Referência a item inexistente.');
      return id;
    }
    if (nativo) {
      final atuais = referenciasLocais(extras);
      final chaves = atuais.map((r) => r.chave).toSet();
      for (final raw in _lista(dados['_referencias'])) {
        final ref = ReferenciaLocal.ler({...raw, 'item': vinculo(raw['item']),
          'alvo': raw['alvo'] == null ? null : vinculo(raw['alvo'])});
        if (ref == null || ref.item == ref.alvo) throw const FormatException('Referência bibliográfica inválida.');
        if (chaves.add(ref.chave)) atuais.add(ref);
      }
      extras['referencias'] = atuais.map((r) => r.toJson()).toList();
    }
    final sessoesExistentes = await db.select(db.sessoes).get();
    final idsSessoes = sessoesExistentes.map((s) => s.id).toSet();
    final chaves = sessoesExistentes.map((s) => jsonEncode([s.itemId,s.data,s.minutos,s.nota])).toSet();
    for (final s in _lista(dados['sessoes'])) {
      final id = vinculo(s['item']);
      final dia = _dia(s['data']);
      final min = _int(s,'minutos',1,1440);
      final nota = _str(s,'nota',max:2000);
      if (dia == null || min == null) throw const FormatException('Sessão sem data ou minutos.');
      final chave = jsonEncode([id,dia,min,nota]);
      final sessaoId = localId(s);
      if (sessaoId == null ? !chaves.add(chave) : !idsSessoes.add(sessaoId)) { r.existentes++; continue; }
      chaves.add(chave);
      final inicio = _momento(s['inicio']);
      await db.into(db.sessoes).insert(SessoesCompanion.insert(id: sessaoId ?? const Uuid().v4(),
        itemId: id, data: dia, minutos: min, nota: Value(nota),
        posicao: Value(_int(s,'posicao',0,nativo ? 0x7fffffffffffffff : 1000000)), inicioUtc: Value(inicio),
        criadaEm: _momento(s['criada_em']) ?? inicio ?? DateTime.parse(dia).toUtc()));
      r.sessoes++;
    }
    final chavesCartoes = (await db.select(db.cartoes).get()).map((c) => c.chave).toSet();
    final vinculosCartoes = <String,String>{};
    for (final c in _lista(dados['cartoes'])) {
      final frente = _str(c,'frente',max:500,obrigatorio:true).trim();
      final chave = chaveCartao(frente);
      final item = c['item'] == null ? null : vinculo(c['item']);
      if (!chavesCartoes.add(chave)) { r.existentes++; continue; }
      final id = localId(c) ?? const Uuid().v4();
      if (await (db.select(db.cartoes)..where((t)=>t.id.equals(id))).getSingleOrNull()!=null) { r.existentes++; continue; }
      final proxima = _dia(c['proxima_revisao']);
      await db.into(db.cartoes).insert(CartoesCompanion.insert(id:id, frente:frente,
        verso:Value(_str(c,'verso',max:5000)), exemplo:Value(_str(c,'exemplo',max:5000)),
        referencia:Value(_str(c,'referencia',max:100)), chave:chave,itemId:Value(item),
        caixa: Value(proxima == null ? 0 : _int(c,'caixa',0,6) ?? 0),
        proximaRevisao: Value(proxima), revisadoEm:Value(_momento(c['revisado_em'])),
        criadoEm: _momento(c['criado_em']) ?? agora, atualizadoEm: _momento(c['atualizado_em']) ?? agora));
      for (final t in _topicos(c['topicos'])) {
        await db.into(db.cartaoTopicos).insert(CartaoTopicosCompanion.insert(cartaoId:id,nome:t));
      }
      if(nativo && c['_colecao']!=null) vinculosCartoes[id]=_str(c,'_colecao',max:200,obrigatorio:true);
      r.cartoes++;
    }
    // Coleções e seções usam o mesmo armazenamento editado pela interface local.
    final colecoes = _lista(extras['colecoes']);
    for (final c in _lista(dados['colecoes'])) {
      final nome = _str(c,'nome',max:200,obrigatorio:true);
      final secoes = _lista(c['secoes']);
      final entradas = _lista(c['entradas']).map((e) => <String,dynamic>{
        'item':vinculo(e['item']), 'secao':e['secao'], 'ordem':e['ordem'], 'nota':e['nota'],
      }).toList();
      final matches = colecoes.where((x) => x['nome'].toString().toLowerCase() == nome.toLowerCase());
      if (matches.isEmpty) {
        colecoes.add({'nome':nome,'descricao':_str(c,'descricao',max:20000),
          'secoes':secoes,'entradas':entradas});
        r.colecoes++;
      } else {
        final alvo = matches.first;
        final ss = _lista(alvo['secoes']);
        final es = _lista(alvo['entradas']);
        for (final s in secoes) {
          if (!ss.any((x) => x['nome'].toString().toLowerCase() == s['nome'].toString().toLowerCase())) ss.add(s);
        }
        for (final e in entradas) {
          if (!es.any((x) => x['item'] == e['item'])) es.add(e);
        }
        alvo['secoes'] = ss; alvo['entradas'] = es;
      }
    }
    String? colecaoId(dynamic nome) {
      if(nome==null) return null;
      if(nome is! String) throw const FormatException('Coleção inválida na anotação ou cartão.');
      final matches=colecoes.where((c)=>c['nome'].toString().toLowerCase()==nome.toLowerCase());
      if(matches.isEmpty) throw const FormatException('Coleção da anotação ou cartão não encontrada.');
      final c=matches.first;
      return c['_id_colecao'] is String?c['_id_colecao'] as String:'nome:${c['nome']}';
    }
    for(final v in vinculosCartoes.entries){
      await (db.update(db.cartoes)..where((t)=>t.id.equals(v.key))).write(CartoesCompanion(colecaoId:Value(colecaoId(v.value))));
    }
    if(nativo){
      final idsNotas=(await db.select(db.anotacoes).get()).map((n)=>n.id).toSet();
      for(final n in _lista(dados['_anotacoes'])){
        final id=localId(n);
        if(id==null) throw const FormatException('Anotação sem identificador.');
        if(!idsNotas.add(id)){r.existentes++;continue;}
        final titulo=_str(n,'titulo',max:200).trim();
        final texto=_str(n,'texto',max:50000);
        if(titulo.isEmpty&&texto.trim().isEmpty) throw const FormatException('Anotação sem conteúdo.');
        final tags=_topicos(n['topicos']);
        if(tags.length>30) throw const FormatException('Muitos tópicos na anotação.');
        await db.into(db.anotacoes).insert(AnotacoesCompanion.insert(id:id,titulo:titulo,texto:Value(texto),
          itemId:Value(n['item']==null?null:vinculo(n['item'])),colecaoId:Value(colecaoId(n['colecao'])),
          topicosJson:Value(jsonEncode(tags)),fixada:Value(n['fixada']==true),
          criadoEm:_momento(n['criado_em'])??agora,atualizadoEm:_momento(n['atualizado_em'])??agora));
        r.anotacoes++;
      }
    }
    final consultas = consultasLocais(extras);
    for (final c in _lista(dados['consultas'])) {
      final novo = <String,dynamic>{'de':vinculo(c['de']), 'para':c['para'] == null ? null : vinculo(c['para']),
        for(final k in ['url','titulo','nota','criada_em']) if(c.containsKey(k)) k:c[k]};
      final consulta = ConsultaLocal.ler(novo);
      if (consulta != null && !consultas.any(consulta.mesmaConsulta)) { consultas.add(consulta); r.consultas++; }
    }
    extras['itens'] = metaItens; extras['registros'] = metaRegs;
    extras['producao_estados'] = etapas;
    extras['colecoes'] = colecoes; extras['consultas'] = consultas.map((c) => c.toJson()).toList();
    if (extras['meta'] == null && dados['meta'] is Map<String,dynamic>) extras['meta'] = dados['meta'];
    final metas = _lista(extras['metas_recorte']);
    for (final m in _lista(dados['metas_recorte'])) {
      if (!metas.any((x) => x['tipo_item'] == m['tipo_item'] && x['colecao'] == m['colecao'])) metas.add(m);
    }
    extras['metas_recorte'] = metas;
    if(nativo){
      final anuais=_lista(extras['metas_anuais']);
      for(final a in _lista(dados['_metas_anuais'])){
        final meta=MetaAnualLocal.ler(a);
        if(meta!=null&&!anuais.any((m)=>m['ano']==meta.ano&&m['tipo']==meta.tipo)) anuais.add(meta.toJson());
      }
      extras['metas_anuais']=anuais;
    }
    if(nativo){
      for(final rodada in _lista(dados['_rodadas_revisao'])){
        final id=localId(rodada);
        if(id==null) throw const FormatException('Rodada de revisão sem ID.');
        await db.into(db.rodadasRevisao).insert(RodadasRevisaoCompanion.insert(id:id,criadaEm:_momento(rodada['criada_em'])??agora),mode:InsertMode.insertOrIgnore);
      }
    }
    await _guardarExtras(extras);
    if (metaItens.isNotEmpty || colecoes.isNotEmpty || consultas.isNotEmpty || extras['meta'] != null ||
        metas.isNotEmpty) {
      r.avisos.add('Metadados bibliográficos e metas gerais/por recorte são preservados para reexportação. Tópicos dos itens ficam disponíveis na Biblioteca. Autores ficam disponíveis no detalhe e nas sugestões de produções. Coleções ficam disponíveis na Biblioteca; consultas, no detalhe dos itens. Metas gerais importadas ficam disponíveis no Progresso; as já existentes são preservadas.');
    }
    r.avisos.add('Perfil, seguidores e visibilidade social não são importados.');
    return r;
  }

  Future<String> exportar({bool backup = false}) => db.transaction(() async {
    final extras = await _extras();
    final metaItens = _obj(extras['itens'] ?? <String,dynamic>{});
    final metaRegs = _obj(extras['registros'] ?? <String,dynamic>{});
    final itens = await db.select(db.itens).get();
    final refs = <String,String>{for(var i=0;i<itens.length;i++) itens[i].id:'i${i+1}'};
    final sessoes = await db.select(db.sessoes).get();
    final cartoes = await db.select(db.cartoes).get();
    final topicos = await db.select(db.cartaoTopicos).get();
    final anotacoes = await db.select(db.anotacoes).get();
    final rodadas = backup ? await db.select(db.rodadasRevisao).get() : <RodadaRevisaoLocal>[];
    final nomePorColecao = <String,String>{for(final c in _lista(extras['colecoes']))
      (c['_id_colecao'] is String ? c['_id_colecao'] as String : 'nome:${c['nome']}'):c['nome'].toString()};
    final colecoes = _lista(extras['colecoes']).map((c) => <String,dynamic>{
      ...c,'visibilidade':'privado','entradas':_lista(c['entradas'])
        .where((e) => refs.containsKey(e['item'])).map((e) => {...e,'item':refs[e['item']]}).toList(),
    }..remove('_id_colecao')).toList();
    final consultas = _lista(extras['consultas']).where((c) =>
      refs.containsKey(c['de']) && (c['para'] == null || refs.containsKey(c['para'])))
      .map((c) => {...c,'de':refs[c['de']],'para':refs[c['para']]}).toList();
    final dados = <String,dynamic>{
      'formato':'academic-tracker','versao':1,'_cotidia_offline':1,'exportado_em':clock().toUtc().toIso8601String(),
      'usuario':'','escopo':'tudo','perfil':null,'seguindo':[],
      if (extras['autor_local'] is String) '_autor_local':extras['autor_local'],
      'meta':extras['meta'],'metas_recorte':extras['metas_recorte'] ?? [],
      '_metas_anuais':extras['metas_anuais']??[],
      'itens':itens.map((i) => {
        ..._obj(metaItens[i.id] ?? <String,dynamic>{}),
        'ref':refs[i.id],'_id_local':i.id,'tipo':i.tipo,'titulo':i.titulo,'ano':i.ano,'doi':i.doi,'isbn':i.isbn,
        'url':i.url,'grau':i.grau,'paginas_total':_obj(metaItens[i.id] ?? <String,dynamic>{})['paginas_total'],
      }).toList(),
      'registros':itens.map((i) => {
        ..._obj(metaRegs[i.id] ?? <String,dynamic>{}),
        'item':refs[i.id],'status':i.status,'avaliacao':i.avaliacao,'notas':i.notas,
        'visibilidade':'privado','posicao':i.posicao,'total':i.total,'medida':i.medida,
        'iniciado_em':i.iniciadoEm,'concluido_em':i.concluidoEm,'arquivado':i.arquivado,
        'meta_semanal':i.metaSemanal,'terminar_ate':i.terminarAte,'producao':i.producao,
        if (i.producao) '_etapa_producao':DadosProducao(extras).etapa(i).name,
        'criado_em':i.criadoEm.toUtc().toIso8601String(),'atualizado_em':i.atualizadoEm.toUtc().toIso8601String(),
      }).toList(),
      'sessoes':sessoes.map((s) => {
        'item':refs[s.itemId],'_id_local':s.id,'data':s.data,'minutos':s.minutos,'nota':s.nota,
        'posicao':s.posicao,'inicio':s.inicioUtc?.toUtc().toIso8601String(),
        'criada_em':s.criadaEm.toUtc().toIso8601String(),
      }).toList(),
      'colecoes':colecoes,'consultas':consultas,
      '_referencias':referenciasLocais(extras).where((r) => refs.containsKey(r.item))
        .map((r) => {...r.toJson(), 'item': refs[r.item], 'alvo': refs[r.alvo]}).toList(),
      if(backup) '_rodadas_revisao':rodadas.map((r)=>{'_id_local':r.id,'criada_em':r.criadaEm.toUtc().toIso8601String()}).toList(),
      '_anotacoes':anotacoes.map((n)=>{'_id_local':n.id,'titulo':n.titulo,'texto':n.texto,
        'item':refs[n.itemId],'colecao':nomePorColecao[n.colecaoId],'topicos':topicosAnotacao(n),'fixada':n.fixada,
        'criado_em':n.criadoEm.toUtc().toIso8601String(),'atualizado_em':n.atualizadoEm.toUtc().toIso8601String()}).toList(),
      'cartoes':cartoes.map((c) => {
        if(backup) '_id_local':c.id,'frente':c.frente,'verso':c.verso,'exemplo':c.exemplo,'referencia':c.referencia,
        'item':refs[c.itemId],if(nomePorColecao.containsKey(c.colecaoId)) '_colecao':nomePorColecao[c.colecaoId], 'topicos':topicos.where((t)=>t.cartaoId==c.id).map((t)=>t.nome).toList(),
        if(c.proximaRevisao!=null) 'caixa':c.caixa,
        if(c.proximaRevisao!=null) 'proxima_revisao':c.proximaRevisao,
        'revisado_em':c.revisadoEm?.toUtc().toIso8601String(),
        'criado_em':c.criadoEm.toUtc().toIso8601String(),
        'atualizado_em':c.atualizadoEm.toUtc().toIso8601String(),
      }).toList(),
    };
    final texto = const JsonEncoder.withIndent('  ').convert(dados);
    lerArquivoWeb(utf8.encode(texto),backup:backup); // Mesmo limite da aplicação Web.
    return texto;
  });
}
