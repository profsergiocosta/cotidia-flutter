import 'dart:convert';
import '../biblioteca/regras_item.dart';
import '../biblioteca/metadados_bibliograficos.dart';
import 'portabilidade.dart';

const limiteBibliografia = 2 * 1024 * 1024;
const maxEntradasBibliografia = 1000;
class BibliografiaImportada {
  BibliografiaImportada(this.itens,this.avisos);
  final List<Objeto> itens;
  final List<String> avisos;
}

class _Bib {
  _Bib(this.s,this.avisos);
  final String s;
  final List<String> avisos;
  int i=0;
  final macros=<String,String>{for(final m in ['jan','feb','mar','apr','may','jun','jul','aug','sep','oct','nov','dec']) m:m};
  bool get fim=>i>=s.length;
  String get c=>fim?'':s[i];
  void espacos(){
    while(!fim){
      if(c.trim().isEmpty){i++;continue;}
      if(c=='%'){while(!fim&&c!='\n'){i++;}continue;}
      break;
    }
  }
  Never erro()=>throw FormatException('BibTeX inválido próximo ao caractere ${i+1}.');
  String palavra(){
    espacos();final a=i;
    while(!fim&&RegExp(r'[a-zA-Z0-9_:\-.]').hasMatch(c)){i++;}
    if(a==i)erro();return s.substring(a,i);
  }
  String delimitado(String abertura){
    i++;final b=StringBuffer();var nivel=0;
    while(!fim){
      final ch=c;i++;
      if(ch==r'\'){b.write(ch);if(!fim){b.write(c);i++;}continue;}
      if(ch=='{'){nivel++;b.write(ch);continue;}
      if(ch=='}'){
        if(nivel==0&&abertura=='{')return b.toString();
        nivel--;if(nivel<0)erro();b.write(ch);continue;
      }
      if(ch=='"'&&abertura=='"'&&nivel==0)return b.toString();
      b.write(ch);
    }
    erro();
  }
  String valor(){
    final b=StringBuffer();
    while(true){
      espacos();
      if(c=='{'||c=='"'){b.write(delimitado(c));}
      else{
        final v=palavra(),macro=macros[v.toLowerCase()];
        if(macro==null&&int.tryParse(v)==null&&avisos.length<50)avisos.add('Macro BibTeX não definida: $v (mantida como texto).');
        b.write(macro??v);
      }
      espacos();if(c!='#')return b.toString();i++;
    }
  }
  List<(String,Map<String,String>)> ler(){
    final dados=<(String,Map<String,String>)>[];
    while(!fim){
      espacos();if(fim)break;
      if(c!='@'){i++;continue;}
      i++;final tipo=palavra().toLowerCase();espacos();
      if(c!='{'&&c!='(')erro();
      final abertura=c,fecha=c=='{'?'}':')';
      if(tipo=='comment'||tipo=='preamble'){
        if(abertura=='{'){delimitado('{');}
        else{
          i++;var nivel=0;
          while(!fim){
            if(c=='{'||c=='"'){delimitado(c);continue;}
            if(c=='(')nivel++;
            if(c==')'){if(nivel==0)break;nivel--;}
            i++;
          }
          if(fim)erro();i++;
        }
        continue;
      }
      i++;espacos();
      if(tipo=='string'){
        final k=palavra().toLowerCase();espacos();if(c!='=')erro();i++;
        macros[k]=valor();espacos();if(c==','){i++;espacos();}
        if(c!=fecha)erro();i++;continue;
      }
      final inicio=i;
      while(!fim&&c!=','&&c!=fecha){i++;}
      if(i==inicio||fim||c==fecha)erro();i++;
      final campos=<String,String>{};
      while(true){
        espacos();if(c==fecha){i++;break;}
        final k=palavra().toLowerCase();espacos();if(c!='=')erro();i++;
        campos[k]=valor();espacos();
        if(c==','){i++;continue;}
        if(c==fecha){i++;break;}
        erro();
      }
      if(dados.length>=maxEntradasBibliografia)throw const FormatException('Importe até 1.000 referências por arquivo.');
      dados.add((tipo,campos));
    }
    return dados;
  }
}

String _latex(String s){
  const comandos={r'\textbackslash{}':r'\',r'\textasciitilde{}':'~',r'\textasciicircum{}':'^',
    r'\&':'&',r'\%':'%',r'\#':'#',r'\_':'_',r'\$':r'$',r'\{':'{',r'\}':'}'};
  final achados=<String>[];
  s=s.replaceAllMapped(RegExp(r'\\(?:textbackslash\{\}|textasciitilde\{\}|textasciicircum\{\}|[&%#_$\{\}])'),(m){
    achados.add(comandos[m[0]]??m[0]!);return '\u0001${achados.length-1}\u0002';
  });
  const acentos={"'":'\u0301','\u0060':'\u0300','^':'\u0302','"':'\u0308','~':'\u0303','c':'\u0327'};
  s=s.replaceAllMapped(RegExp(r'''\\(['\x60^"~c])\s*\{?([A-Za-z])\}?'''),(m)=>'${m[2]}${acentos[m[1]]}');
  s=s.replaceAll(RegExp(r'[{}]'),'');
  s=s.replaceAllMapped(RegExp('\u0001(\\d+)\u0002'),(m)=>achados[int.parse(m[1]!)]);
  return s.replaceAll(RegExp(r'\s+'),' ').trim();
}
List<String> _separarAutores(String s){
  final out=<String>[];var nivel=0,a=0,i=0;
  while(i<s.length){
    if(s[i]==r'\'){i+=2;continue;}
    if(s[i]=='{')nivel++;
    if(s[i]=='}')nivel--;
    if(nivel==0){
      final m=RegExp(r'\s+and\s+',caseSensitive:false).matchAsPrefix(s,i);
      if(m!=null){out.add(s.substring(a,i));i=m.end;a=i;continue;}
    }
    i++;
  }
  out.add(s.substring(a));return out;
}
Map<String,dynamic>? _autor(String raw,{required bool bibtex}){
  final institucional=bibtex&&raw.trim().startsWith('{')&&raw.trim().endsWith('}');
  final nome=bibtex?_latex(raw):raw.trim();if(nome.isEmpty)return null;
  final partes=nome.split(',').map((s)=>s.trim()).toList();
  String prenome='',sobrenome='';
  if(institucional){sobrenome=nome;}
  else if(partes.length>1){
    sobrenome=partes.first;prenome=partes.last;
    if(partes.length>2)sobrenome='$sobrenome ${partes[1]}';
  }else{
    final p=nome.split(RegExp(r'\s+'));sobrenome=p.removeLast();prenome=p.join(' ');
  }
  if(sobrenome.isEmpty||sobrenome.length>200||prenome.length>200)return null;
  return {'nome':prenome,'sobrenome':sobrenome,'orcid':null};
}

List<Map<String,List<String>>> _ris(String s,List<String> avisos){
  final dados=<Map<String,List<String>>>[];
  Map<String,List<String>>? atual;String? ultima;
  for(final l in const LineSplitter().convert(s)){
    final m=RegExp(r'^([A-Z0-9]{2})\s{2,}-\s?(.*)$').firstMatch(l);
    if(m==null){
      if(ultima!=null&&atual!=null&&l.trim().isNotEmpty){
        final lista=atual[ultima]!;lista[lista.length-1]='${lista.last} ${l.trim()}';
      }
      continue;
    }
    final k=m[1]!,v=m[2]!.trim();
    if(k=='TY'){
      if(atual!=null){dados.add(atual);if(avisos.length<100)avisos.add('Registro RIS sem ER; interpretado até o próximo TY.');}
      atual={};ultima=null;
    }
    if(k=='ER'){
      if(atual!=null)dados.add(atual);atual=null;ultima=null;
    }else if(atual!=null){(atual[k]??=[]).add(v);ultima=k;}
    if(dados.length>maxEntradasBibliografia)throw const FormatException('Importe até 1.000 referências por arquivo.');
  }
  if(atual!=null){dados.add(atual);avisos.add('Último registro RIS sem ER.');}
  if(dados.length>maxEntradasBibliografia)throw const FormatException('Importe até 1.000 referências por arquivo.');
  return dados;
}

Objeto? _item(int n,TipoItem tipo,Map<String,String> c,List<String> autores,List<String> avisos,{required bool bibtex}){
  void aviso(String v){if(avisos.length<100)avisos.add('Registro $n: $v');}
  String campo(String k,int max){
    final raw=c[k]??'';
    final v=bibtex?_latex(raw):raw.trim();
    if(v.length>max){aviso('$k excede $max caracteres e foi omitido.');return '';}
    return v;
  }
  final titulo=campo('title',500);
  if(titulo.isEmpty){aviso('sem título válido, ignorado.');return null;}
  String? doi,isbn;
  try{doi=normalizarDoi(campo('doi',200));}on FormatException{aviso('DOI inválido, omitido.');}
  final rawIsbn=campo('isbn',60);
  if(rawIsbn.isNotEmpty){
    final candidato=RegExp(r'(?:97[89][\d -]{10,20}|\d[\d -]{8,18}[\dXx])').firstMatch(rawIsbn)?.group(0)??rawIsbn;
    try{isbn=normalizarIsbn(candidato);}on FormatException{aviso('ISBN inválido, omitido.');}
  }
  var url=campo('url',1000);final uri=Uri.tryParse(url);
  if(url.isNotEmpty&&(uri==null||!['http','https'].contains(uri.scheme)||uri.host.isEmpty)){aviso('URL inválida, omitida.');url='';}
  final ano=int.tryParse(RegExp(r'\b[12]\d{3}\b').firstMatch(c['year']??'')?.group(0)??'');
  final pessoas=autores.map((a)=>_autor(a,bibtex:bibtex)).whereType<Map<String,dynamic>>().take(200).toList();
  if(pessoas.length<autores.where((v)=>v.trim().isNotEmpty).length)aviso('Alguns autores inválidos ou acima do limite foram omitidos.');
  final editora=campo('publisher',300),onde=campo('where',300),obra=campo('booktitle',500);
  final paginas=int.tryParse(c['pagetotal']??'');
  final detalhes={for(final e in const {'volume':'volume','number':'numero','pages':'paginas','edition':'edicao'}.entries)
    e.value:campo(e.key,30)};
  return {'ref':'bib$n','titulo':titulo,'tipo':tipo.name,
    if(ano!=null)'ano':ano,if(doi!=null)'doi':doi,if(isbn!=null)'isbn':isbn,
    'url':url,if(pessoas.isNotEmpty)'autores':pessoas,
    if(editora.isNotEmpty)'editora':{'nome':editora,'categoria':'editora'},
    if(onde.isNotEmpty)'onde':{'nome':onde,'categoria':c['categoria']??categoriaSugerida(tipo)},
    if(obra.isNotEmpty)'titulo_obra':obra,
    if(['mestrado','doutorado'].contains(c['grau']))'grau':c['grau'],
    if(paginas!=null&&paginas>0&&paginas<=100000)'paginas_total':paginas,
    for(final e in detalhes.entries)if(e.value.isNotEmpty)e.key:e.value,
  };
}

BibliografiaImportada lerBibliografia(List<int> bytes,String formato){
  if(bytes.length>limiteBibliografia)throw const FormatException('Arquivo bibliográfico maior que 2 MB.');
  final avisos=<String>[],itens=<Objeto>[];
  String s;
  try{s=utf8.decode(bytes);}on FormatException{s=latin1.decode(bytes);avisos.add('Arquivo lido como Latin-1; confira os acentos.');}
  if(s.startsWith('\uFEFF'))s=s.substring(1);
  var n=0;
  if(formato=='BibTeX'){
    for(final (t,c) in _Bib(s,avisos).ler()){
      final tipo=switch(t){
        'article'||'inproceedings'||'conference'=>TipoItem.artigo,
        'book'||'booklet'||'collection'||'proceedings'=>TipoItem.livro,
        'inbook'||'incollection'=>TipoItem.capitulo,
        'phdthesis'||'mastersthesis'||'thesis'=>TipoItem.tese,
        _=>TipoItem.outro,
      };
      c['where']=c['journal']??c['journaltitle']??(tipo==TipoItem.tese?c['school']??c['institution']:null)??
        (t=='inproceedings'||t=='conference'?c['booktitle']:null)??c['howpublished']??'';
      if(t=='inproceedings'||t=='conference')c['categoria']='evento';
      if(t=='mastersthesis')c['grau']='mestrado';
      if(t=='phdthesis')c['grau']='doutorado';
      final item=_item(++n,tipo,c,_separarAutores(c['author']??c['editor']??''),avisos,bibtex:true);
      if(item!=null)itens.add(item);
    }
  }else if(formato=='RIS'){
    for(final r in _ris(s,avisos)){
      String v(List<String> ks){for(final k in ks){final x=r[k];if(x!=null&&x.isNotEmpty&&x.first.isNotEmpty)return x.first;}return '';}
      final t=v(['TY']);
      final tipo=switch(t){
        'JOUR'||'JFULL'||'CONF'||'CPAPER'||'MGZN'=>TipoItem.artigo,
        'BOOK'||'EBOOK'||'EDBOOK'=>TipoItem.livro,
        'CHAP'||'ECHAP'=>TipoItem.capitulo,
        'THES'=>TipoItem.tese,
        _=>TipoItem.outro,
      };
      final sp=v(['SP']),ep=v(['EP']),sn=v(['SN']),m3=v(['M3']).toLowerCase();
      final c=<String,String>{
        'title':v(['TI','T1','CT']),'year':v(['PY','Y1','DA']),
        'publisher':v(['PB']),'where':tipo==TipoItem.tese?v(['PB','T2']):v(['JO','JF','JA','T2']),
        'booktitle':tipo==TipoItem.capitulo?v(['T2','BT']):'',
        'volume':v(['VL']),'number':v(['IS']),'pages':[sp,ep].where((s)=>s.isNotEmpty).join('-'),
        'edition':v(['ET']),'doi':v(['DO']),'isbn':tipo==TipoItem.livro||tipo==TipoItem.capitulo?sn:'',
        'url':v(['UR','L1']),
        if(t=='CONF'||t=='CPAPER')'categoria':'evento',
        if(tipo==TipoItem.tese&&RegExp(r'phd|doutor|doctor').hasMatch(m3))'grau':'doutorado',
        if(tipo==TipoItem.tese&&RegExp(r'master|mestrado').hasMatch(m3))'grau':'mestrado',
      };
      final item=_item(++n,tipo,c,r['AU']??r['A1']??[],avisos,bibtex:false);
      if(item!=null)itens.add(item);
    }
  }else{throw const FormatException('Formato bibliográfico desconhecido.');}
  if(itens.isEmpty)throw const FormatException('Nenhuma referência bibliográfica válida encontrada.');
  return BibliografiaImportada(itens,avisos);
}
