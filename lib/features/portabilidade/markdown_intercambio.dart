import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'backup_completo.dart';
import 'integracoes.dart';
import 'portabilidade.dart';

const _maxTexto=50000;
const _maxBytesMarkdown=4*_maxTexto;
const _maxNotas=20000;

String _nomeNotion(String nome)=>nome.replaceFirst(
  RegExp(r'\s+(?:[a-f0-9]{32}|[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12})$',caseSensitive:false),'').trim();

String _hash(String texto)=>sha256.convert(utf8.encode(texto)).toString();

String _limitarNome(String texto,int limite){
  if(texto.length<=limite) return texto;
  final sufixo=' · ${_hash(texto).substring(0,8)}';
  var fim=limite-sufixo.length;
  if(texto.codeUnitAt(fim-1)>=0xd800&&texto.codeUnitAt(fim-1)<=0xdbff) fim--;
  return '${texto.substring(0,fim).trimRight()}$sufixo';
}

List<String> _partes(String caminho){
  if(caminho.contains('\\')||caminho.startsWith('/')||caminho.contains('\u0000')||
    RegExp(r'^[a-zA-Z]:').hasMatch(caminho)) {
    throw const FormatException('Caminho inválido no ZIP.');
  }
  final partes=caminho.split('/');
  if(partes.any((p)=>p.isEmpty||p=='.'||p=='..')) throw const FormatException('Caminho inválido no ZIP.');
  return partes;
}
bool _markdown(String nome)=>RegExp(r'\.(md|markdown)$',caseSensitive:false).hasMatch(nome);
String _semExtensao(String nome)=>nome.replaceFirst(RegExp(r'\.(md|markdown)$',caseSensitive:false),'');

/// Lê textos sem extrair arquivos do ZIP para o disco nem acessar links.
ImportacaoExterna importarAnotacoesMarkdown(Uint8List bytes,String nome,{bool organizar=true}){
  final textos=<String,Uint8List>{};
  final pastas=<String>{};
  final nomes=<String>{};
  var outros=0, grandes=0, invalidos=0;
  final zip=nome.toLowerCase().endsWith('.zip');
  if(zip){
    try{
      verificarTamanhoZip(bytes);
      final arquivo=ZipDecoder().decodeBytes(bytes);
      for(final f in arquivo.files){
        if(!f.isFile) continue;
        final partes=_partes(f.name);
        if(!nomes.add(f.name)) throw const FormatException('O ZIP contém caminhos repetidos.');
        if(partes.any((p)=>p.startsWith('.')||p=='__MACOSX')) continue;
        for(var i=1;i<partes.length;i++){
          pastas.add(partes.take(i).join('/'));
        }
        if(!_markdown(partes.last)){outros++;continue;}
        if(f.size>_maxBytesMarkdown){grandes++;continue;}
        final b=f.content;
        if(b.length!=f.size) throw const FormatException('Markdown incompleto no ZIP.');
        textos[f.name]=Uint8List.fromList(b);
      }
    }on FormatException{rethrow;}catch(_){throw const FormatException('Não foi possível ler o ZIP de Markdown.');}
  }else{
    if(!_markdown(nome)) throw const FormatException('Escolha um arquivo Markdown ou ZIP.');
    _partes(nome);
    if(bytes.length>_maxBytesMarkdown) throw const FormatException('A anotação excede 50.000 caracteres.');
    textos[nome]=bytes;
  }
  final notas=<Objeto>[], colecoes=<String,Objeto>{};
  for(final e in textos.entries){
    String texto;
    try{texto=utf8.decode(e.value).replaceFirst('\uFEFF','');}
    on FormatException{invalidos++;continue;}
    if(texto.length>_maxTexto){grandes++;continue;}
    if(texto.trim().isEmpty){invalidos++;continue;}
    final partes=_partes(e.key);
    final base=_semExtensao(partes.last);
    // No Notion a página mãe e sua pasta irmã têm o mesmo nome.
    final pai=partes.take(partes.length-1).toList();
    if(pastas.contains([...pai,base].join('/'))) pai.add(base);
    final nomeColecao=pai.map(_nomeNotion).where((s)=>s.isNotEmpty).join(' / ');
    String? colecao;
    if(organizar&&nomeColecao.isNotEmpty){
      final candidata=_limitarNome(nomeColecao,200);
      colecao=colecoes.putIfAbsent(candidata.toLowerCase(),()=>{'nome':candidata,
        'descricao':'Importada de Markdown','secoes':<Objeto>[],'entradas':<Objeto>[]})['nome'] as String;
    }
    final tituloArquivo=_nomeNotion(base);
    final heading=RegExp(r'^#\s+([^\r\n]+)').firstMatch(texto.trimLeft())?.group(1)?.trim();
    final titulo=_limitarNome((heading!=null&&heading.isNotEmpty)?heading:(tituloArquivo.isEmpty?'Anotação':tituloArquivo),200);
    // Mesmo caminho e conteúdo não geram duplicatas; uma edição é outra anotação.
    notas.add({'_id_local':'md:${_hash(jsonEncode([e.key,texto]))}','titulo':titulo,'texto':texto,
      'colecao':colecao,'topicos':<String>[],'fixada':false});
    if(notas.length>_maxNotas) throw const FormatException('Limite de 20 mil anotações por importação.');
  }
  if(notas.isEmpty) {
    throw FormatException(zip
    ?'Nenhuma anotação Markdown válida. Exporte o Notion como Markdown e CSV, com subpáginas. Se houver outro ZIP dentro, extraia-o primeiro.'
    :'A anotação está vazia, não é UTF-8 ou excede 50.000 caracteres.');
  }
  final dados=<String,dynamic>{'formato':'academic-tracker','versao':1,'_cotidia_offline':1,
    'colecoes':colecoes.values.toList(),'_anotacoes':notas};
  lerArquivoWeb(utf8.encode(jsonEncode(dados)),backup:true);
  return(dados:dados,avisos:[
    if(zip&&outros>0) '$outros arquivos não Markdown (imagens, anexos, CSV ou outros) não serão importados.',
    if(grandes>0) '$grandes páginas acima de 50.000 caracteres não serão importadas.',
    if(invalidos>0) '$invalidos páginas vazias ou com codificação inválida não serão importadas.',
    if(zip) 'Links e referências a anexos ficam como texto Markdown. Nenhum arquivo externo será baixado.',
    'Páginas idênticas no mesmo caminho não são duplicadas. Páginas editadas viram novas anotações.',
  ]);
}
