import 'dart:convert';
import 'portabilidade.dart';

typedef ImportacaoExterna = ({Objeto dados, List<String> avisos});

String _campo(Objeto o, String chave) => (o[chave] ?? '').toString();
List<Objeto> _objetos(Objeto o, String chave) =>
    (o[chave] as List? ?? []).cast<Objeto>();
String _html(String s) => const HtmlEscape().convert(s)
    .replaceAll('\r\n', '\n').replaceAll('\r', '\n')
    .replaceAll('\n', '<br>').replaceAll('\t', ' ');

String _textoHtml(String s) => s
    .replaceAll(RegExp(r'<(?:br\s*/?|/div|/p|/li)>', caseSensitive: false), '\n')
    .replaceAll(RegExp(r'<[^>]*>'), '')
    .replaceAllMapped(RegExp(r'&(?:amp|lt|gt|quot|apos|nbsp|#39|#x27|#\d+|#x[0-9a-fA-F]+);'), (m) {
      final entity = m[0]!;
      const nomes = {'&amp;':'&', '&lt;':'<', '&gt;':'>', '&quot;':'"', '&apos;':"'", '&nbsp;':' ', '&#39;':"'", '&#x27;':"'"};
      if (nomes.containsKey(entity)) return nomes[entity]!;
      final hex = entity.startsWith('&#x');
      final n = int.tryParse(entity.substring(hex ? 3 : 2, entity.length - 1), radix: hex ? 16 : 10);
      return n != null && n > 0 && n <= 0x10ffff && !(n >= 0xd800 && n <= 0xdfff) ? String.fromCharCode(n) : entity;
    }).trim();

/// CSV/TSV com aspas duplas, CRLF e campos multilinha.
List<List<String>> lerTabular(String texto, String separador) {
  final linhas = <List<String>>[];
  var linha = <String>[], campo = StringBuffer();
  var aspas = false, fechado = false;
  for (var i = 0; i < texto.length; i++) {
    final c = texto[i];
    if (aspas) {
      if (c == '"') {
        if (i + 1 < texto.length && texto[i + 1] == '"') { campo.write('"'); i++; }
        else { aspas = false; fechado = true; }
      } else { campo.write(c); }
    } else if (c == separador || c == '\n' || c == '\r') {
      linha.add(campo.toString()); campo = StringBuffer(); fechado = false;
      if (c != separador) {
        if (c == '\r' && i + 1 < texto.length && texto[i + 1] == '\n') i++;
        if (linha.any((v) => v.trim().isNotEmpty)) linhas.add(linha);
        linha = [];
        if (linhas.length > 20001) throw const FormatException('O arquivo contém mais de 20 mil registros.');
      }
    } else if (c == '"' && campo.isEmpty && !fechado) {
      aspas = true;
    } else {
      if (fechado) throw const FormatException('Aspas inválidas no arquivo tabular.');
      campo.write(c);
    }
  }
  if (aspas) throw const FormatException('Campo entre aspas não foi encerrado.');
  linha.add(campo.toString());
  if (linha.any((v) => v.trim().isNotEmpty)) linhas.add(linha);
  return linhas;
}

String _csv(Iterable<String> campos) => campos.map((c) => '"${c.replaceAll('"', '""')}"').join(',');
String _decodificar(List<int> bytes) {
  if (bytes.length > limiteArquivoWeb) throw const FormatException('Arquivo maior que 5 MB.');
  return utf8.decode(bytes).replaceFirst('\uFEFF', '');
}
String _cortar(String s, int limite) {
  if (s.length <= limite) return s;
  var fim = limite;
  if (s.codeUnitAt(fim - 1) >= 0xd800 && s.codeUnitAt(fim - 1) <= 0xdbff) fim--;
  return s.substring(0, fim);
}

ImportacaoExterna _pacote(List<Objeto> cartoes, int ignorados, int reduzidos) {
  if (cartoes.isEmpty) throw const FormatException('Nenhum cartão válido encontrado.');
  if (cartoes.length > 20000) throw const FormatException('Limite de 20 mil cartões.');
  return (dados: {'formato':'academic-tracker', 'versao':1, 'cartoes':cartoes},
    avisos: [if (ignorados > 0) '$ignorados linhas sem frente foram ignoradas.',
      if (reduzidos > 0) '$reduzidos cartões tiveram campos ou tópicos ajustados aos limites locais.']);
}

Objeto? _cartao(String frente, String verso, String exemplo, String referencia, List<String> tags, void Function() reduzido) {
  frente = frente.trim(); verso = verso.trim(); exemplo = exemplo.trim(); referencia = referencia.trim();
  if (frente.isEmpty) return null;
  final topicos = tags.map((t) => t.trim()).where((t) => t.isNotEmpty).toSet();
  if (frente.length > 500 || verso.length > 5000 || exemplo.length > 5000 ||
      referencia.length > 100 || topicos.length > 30 || topicos.any((t) => t.length > 80)) {
    reduzido();
  }
  if (frente.length > 500) { verso = '$frente\n\n$verso'; frente = '${_cortar(frente, 499)}…'; }
  return {'frente':frente, 'verso':_cortar(verso,5000), 'exemplo':_cortar(exemplo,5000),
    'referencia':_cortar(referencia,100), 'topicos':topicos.take(30).map((t) => _cortar(t,80)).toList()};
}

ImportacaoExterna importarAnki(List<int> bytes) {
  var texto = _decodificar(bytes);
  var sep = '\t', html = false;
  final colunas = <String,int>{};
  while (texto.startsWith('#')) {
    final fim = texto.indexOf('\n');
    final linha = (fim < 0 ? texto : texto.substring(0,fim)).trim();
    texto = fim < 0 ? '' : texto.substring(fim+1);
    final m = RegExp(r'^#\s*([^:]+):\s*(.*)$').firstMatch(linha);
    if (m == null) continue;
    final chave = m[1]!.trim().toLowerCase(), valor = m[2]!.trim();
    if (chave == 'separator') {
      sep = {'tab':'\t','comma':',','semicolon':';','pipe':'|','space':' ','colon':':'}[valor.toLowerCase()] ?? valor;
      if (sep.length != 1) throw const FormatException('Separador Anki não reconhecido.');
    } else if (chave == 'html') { html = valor.toLowerCase() == 'true'; }
    else if (chave.endsWith(' column')) {
      final n = int.tryParse(valor);
      if (n != null && n > 0) colunas[chave.substring(0,chave.length-7)] = n-1;
    }
  }
  final linhas = lerTabular(texto,sep);
  if (!colunas.containsKey('tags') && sep == '\t' && linhas.isNotEmpty &&
      linhas.take(20).every((l) => l.length == 3)) {
    colunas['tags'] = 2;
  }
  final cartoes = <Objeto>[];
  var ignorados = 0, reduzidos = 0;
  for (final l in linhas) {
    String coluna(String nome) { final n = colunas[nome]; return n != null && n < l.length ? l[n] : ''; }
    final campos = [for (var i=0;i<l.length;i++) if (!colunas.containsValue(i)) html ? _textoHtml(l[i]) : l[i].trim()];
    var frente = campos.isEmpty ? '' : campos.first;
    var verso = campos.length > 1 ? campos[1] : '';
    final cloze = RegExp(r'\{\{c\d+::([^{}]*?)\}\}');
    if (cloze.hasMatch(frente)) {
      final completo = frente.replaceAllMapped(cloze, (m) => m[1]!.split('::').first);
      frente = frente.replaceAllMapped(cloze, (m) {
        final partes = m[1]!.split('::'); return '[${partes.length > 1 ? partes[1] : '…'}]';
      });
      verso = '$completo\n\n$verso'.trim();
    }
    final deck = coluna('deck');
    final c = _cartao(frente, verso, campos.skip(2).join('\n\n'), '',
      [...coluna('tags').split(RegExp(r'\s+')), if (deck.isNotEmpty) deck.split('::').last], () => reduzidos++);
    if (c == null) { ignorados++; } else { cartoes.add(c); }
  }
  return _pacote(cartoes, ignorados, reduzidos);
}

String exportarAnki(Objeto dados) {
  final itens = {for (final i in _objetos(dados,'itens')) i['ref']: _campo(i,'titulo')};
  final linhas = ['#separator:tab','#html:true','#tags column:3'];
  for (final c in _objetos(dados,'cartoes')) {
    var verso = _html(_campo(c,'verso'));
    final exemplo = _campo(c,'exemplo');
    final origem = [itens[c['item']] ?? '', _campo(c,'referencia')].where((s) => s.isNotEmpty).join(' · ');
    if (exemplo.isNotEmpty) verso += '<div><i>${_html(exemplo)}</i></div>';
    if (origem.isNotEmpty) verso += '<div><small>${_html(origem)}</small></div>';
    final tags = (c['topicos'] as List? ?? []).map((t) => t.toString().replaceAll(RegExp(r'\s+'),'_')).join(' ');
    // Aspas CSV evitam ambiguidades quando o texto começa com aspas.
    linhas.add([_html(_campo(c,'frente')), verso, tags].map((s) => '"${s.replaceAll('"','""')}"').join('\t'));
  }
  return '${linhas.join('\n')}\n';
}

String exportarNotion(Objeto dados) =>
  ['Frente,Verso,Exemplo,Referência,Tópicos,Origem',
    for (final c in _objetos(dados,'cartoes')) _csv([
      for (final k in ['frente','verso','exemplo','referencia']) _campo(c,k),
      (c['topicos'] as List? ?? []).join(', '),
      _objetos(dados,'itens').where((i) => i['ref']==c['item']).map((i) => _campo(i,'titulo')).join(),
    ])].join('\r\n');

ImportacaoExterna importarNotion(List<int> bytes) {
  final texto = _decodificar(bytes);
  final linhas = lerTabular(texto, ',');
  if (linhas.isEmpty) throw const FormatException('CSV vazio.');
  final cab = linhas.first.map((s) => s.trim().toLowerCase()).toList();
  int indice(List<String> nomes) => cab.indexWhere(nomes.contains);
  final f = indice(['frente','front','pergunta','question','name','nome','title','título']);
  final v = indice(['verso','back','resposta','answer']);
  if (f < 0 || v < 0) throw const FormatException('O CSV precisa ter colunas Frente e Verso (ou Front e Back).');
  final cartoes = <Objeto>[];
  var ignorados=0, reduzidos=0;
  for(final l in linhas.skip(1)) {
    String get(int i) => i >= 0 && i < l.length ? l[i] : '';
    final origem = get(indice(['origem','source']));
    final referencia = get(indice(['referência','referencia','reference']));
    final exemplo = get(indice(['exemplo','example','contexto']));
    final c = _cartao(get(f),get(v),[exemplo, if(origem.isNotEmpty) 'Origem: $origem'].where((s)=>s.isNotEmpty).join('\n\n'),
      referencia,get(indice(['tópicos','topicos','tags'])).split(','),()=>reduzidos++);
    if(c==null) { ignorados++; } else { cartoes.add(c); }
  }
  return _pacote(cartoes,ignorados,reduzidos);
}

String exportarMarkdown(Objeto dados) {
  final b = StringBuffer('# Cotidia · Caderno\n\n');
  final registros = {for(final r in _objetos(dados,'registros')) r['item']:r};
  final sessoes = _objetos(dados,'sessoes');
  for(final i in _objetos(dados,'itens')) {
    b.writeln('## ${_campo(i,'titulo')}\n');
    final notas = _campo(registros[i['ref']] ?? {},'notas');
    if(notas.isNotEmpty) b.writeln('$notas\n');
    for(final s in sessoes.where((s)=>s['item']==i['ref'] && _campo(s,'nota').isNotEmpty)) {
      b.writeln('### ${_campo(s,'data')} · ${_campo(s,'minutos')} min\n\n${_campo(s,'nota')}\n');
    }
  }
  b.writeln('## Anotações livres\n');
  for(final n in _objetos(dados,'_anotacoes')) {
    final titulo=_campo(n,'titulo');
    b.writeln('### ${titulo.isEmpty?'Sem título':titulo}\n');
    if(_campo(n,'colecao').isNotEmpty) b.writeln('Coleção: ${_campo(n,'colecao')}\n');
    b.writeln('${_campo(n,'texto')}\n');
  }
  b.writeln('## Cartões\n');
  for(final c in _objetos(dados,'cartoes')) {
    b.writeln('### ${_campo(c,'frente')}\n\n${_campo(c,'verso')}\n');
    for(final k in ['exemplo','referencia']) { if(_campo(c,k).isNotEmpty) b.writeln('${_campo(c,k)}\n'); }
  }
  return b.toString();
}


/// Bibliografia local em BibTeX, sem consultar serviço externo.
String exportarBibtex(Objeto dados,{String? colecao}) {
  final itens=_objetos(dados,'itens');
  final colecoes=_objetos(dados,'colecoes');
  final ids=colecao==null?null:colecoes.where((c)=>c['nome']==colecao)
    .expand((c)=>_objetos(c,'entradas').map((e)=>e['item'])).toSet();
  String veiculo(dynamic v)=>v is Map? (v['nome']??'').toString(): (v??'').toString();
  String latex(String v)=>v.replaceAllMapped(RegExp(r'[\\{}%&#_$~^]'),(m){
    const mapa={r'\':r'\textbackslash{}','{':r'\{','}':r'\}','%':r'\%','&':r'\&','#':r'\#','_':r'\_',r'$':r'\$', '~':r'\textasciitilde{}','^':r'\textasciicircum{}'};
    return mapa[m[0]]!;
  }).replaceAll(RegExp(r'\s+'),' ').trim();
  final b=StringBuffer('% Cotidia · bibliografia\n\n');
  var n=0;
  for(final i in itens.where((i)=>(ids==null||ids.contains(i['ref']))&&i['tipo']!='pratica')){
    final tipo=switch(i['tipo']){
      'artigo'=>'article','livro'=>'book','capitulo'=>'incollection',
      'tese'=>i['grau']=='mestrado'?'mastersthesis':'phdthesis',_=>'misc',
    };
    final autores=_objetos(i,'autores').map((a)=>[_campo(a,'sobrenome'),_campo(a,'nome')].where((v)=>v.isNotEmpty).join(', ')).where((a)=>a.isNotEmpty).join(' and ');
    final onde=veiculo(i['onde']),editora=veiculo(i['editora']);
    final campos=<String,String>{
      'title':_campo(i,'titulo'),'author':autores,'year':_campo(i,'ano'),
      if(tipo=='article') 'journal':onde,
      if(tipo=='incollection') 'booktitle':_campo(i,'titulo_obra').isEmpty?onde:_campo(i,'titulo_obra'),
      if(tipo=='book'||tipo=='incollection') 'publisher':editora.isEmpty?onde:editora,
      if(tipo=='phdthesis'||tipo=='mastersthesis') 'school':onde,
      if(tipo=='misc') 'howpublished':onde,
      'volume':_campo(i,'volume'),'number':_campo(i,'numero'),'pages':_campo(i,'paginas'),
      'edition':_campo(i,'edicao'),'doi':_campo(i,'doi'),'isbn':_campo(i,'isbn'),'url':_campo(i,'url'),
    };
    b.writeln('@$tipo{cotidia${++n},');
    for(final e in campos.entries.where((e)=>e.value.trim().isNotEmpty)){
      b.writeln('  ${e.key} = {${latex(e.value)}},');
    }
    b.writeln('}\n');
  }
  return b.toString();
}

String exportarSessoesCsv(Objeto dados){
  final itens={for(final i in _objetos(dados,'itens')) i['ref']:i};
  // Prefixo evita executar fórmulas quando um CSV é aberto em planilha.
  String seguro(String v)=>RegExp(r'^\s*[=+\-@]').hasMatch(v)?"'$v":v;
  final linhas=['Data,Início UTC,Minutos,Item,Tipo,Posição,Nota',
    for(final s in _objetos(dados,'sessoes')) _csv([
      _campo(s,'data'),_campo(s,'inicio'),_campo(s,'minutos'),
      seguro(_campo(itens[s['item']]??{},'titulo')),_campo(itens[s['item']]??{},'tipo'),
      _campo(s,'posicao'),seguro(_campo(s,'nota')),
    ])];
  return '${linhas.join('\r\n')}\r\n';
}

/// iCalendar: sessões sem horário real viram eventos de dia inteiro.
String exportarSessoesIcs(Objeto dados){
  final itens={for(final i in _objetos(dados,'itens')) i['ref']:i};
  String esc(String v)=>v.replaceAll(r'\',r'\\').replaceAll('\r\n','\n').replaceAll('\r','\n')
    .replaceAll('\n',r'\n').replaceAll(';',r'\;').replaceAll(',',r'\,');
  String instante(DateTime d)=>'${d.toUtc().toIso8601String().split('.').first.replaceAll('-','').replaceAll(':','')}Z';
  String dia(DateTime d)=>'${d.year.toString().padLeft(4,'0')}${d.month.toString().padLeft(2,'0')}${d.day.toString().padLeft(2,'0')}';
  final carimbo=instante(DateTime.tryParse(_campo(dados,'exportado_em'))??DateTime.now());
  final linhas=['BEGIN:VCALENDAR','VERSION:2.0','PRODID:-//Cotidia//Sessoes//PT','CALSCALE:GREGORIAN'];
  var n=0;
  for(final s in _objetos(dados,'sessoes')){
    final data=DateTime.tryParse(_campo(s,'data')), min=int.tryParse(_campo(s,'minutos'));
    if(data==null||min==null||min<=0) continue;
    final inicio=DateTime.tryParse(_campo(s,'inicio'));
    final i=itens[s['item']]??{};
    final id=_campo(s,'_id_local');
    linhas.addAll(['BEGIN:VEVENT','UID:${id.isEmpty?'sessao-${_campo(s,'data')}-${++n}':esc(id)}@cotidia.local','DTSTAMP:$carimbo',
      if(inicio!=null) ...['DTSTART:${instante(inicio)}','DTEND:${instante(inicio.add(Duration(minutes:min)))}']
      else ...['DTSTART;VALUE=DATE:${dia(data)}','DTEND;VALUE=DATE:${dia(DateTime(data.year,data.month,data.day+1))}','TRANSP:TRANSPARENT'],
      'SUMMARY:${esc(_campo(i,'titulo'))}','DESCRIPTION:${esc('$min min\n${_campo(s,'nota')}')}','END:VEVENT']);
  }
  linhas.add('END:VCALENDAR');
  // RFC 5545: quebras por octetos, sem dividir caracteres UTF-8.
  String dobrar(String l){
    final b=StringBuffer();var bytes=0;
    for(final rune in l.runes){
      final c=String.fromCharCode(rune),len=utf8.encode(c).length;
      if(bytes+len>75){b.write('\r\n ');bytes=1;}
      b.write(c);bytes+=len;
    }
    return b.toString();
  }
  return '${linhas.map(dobrar).join('\r\n')}\r\n';
}
