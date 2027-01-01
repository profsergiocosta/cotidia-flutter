import 'dart:async';
import 'dart:io';
// Mantém a API Material do SDK durante a migração para material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../core/ui/editor_layout.dart';
import 'package:flutter/services.dart';
import 'caderno_screen.dart';
import 'anotacoes_screen.dart';
import '../biblioteca/biblioteca_screen.dart';
import '../biblioteca/link_item.dart';
import '../biblioteca/regras_item.dart';

const _canal = MethodChannel('cotidia/compartilhar');

({String frente, String verso}) rascunhoCompartilhado(String texto) {
  final t = texto.trim();
  if (t.isEmpty || t.length > 5000) {
    throw const FormatException('Selecione um trecho de até 5.000 caracteres.');
  }
  return t.length <= 500 ? (frente: t, verso: '') : (frente: '', verso: t);
}

const limiteTextoCompartilhado = 50000;

({String titulo, String texto}) rascunhoAnotacaoCompartilhada(String texto) {
  if (texto.trim().isEmpty || texto.length > limiteTextoCompartilhado) {
    throw const FormatException('Selecione um texto de até 50.000 caracteres.');
  }
  return (titulo: '', texto: texto);
}

/// Reconhece links HTTP/HTTPS compartilhados sozinhos ou junto de um título.
/// Não faz requisições de rede nem altera os parâmetros do endereço.
({String url, String titulo})? rascunhoItemCompartilhado(String texto, {String? assunto}) {
  final limpo = texto.trim();
  final match = RegExp(r'https?://[^\s<>"\u0000-\u001f]+', caseSensitive: false).firstMatch(limpo);
  if (match == null) return null;
  var candidato = match.group(0)!;
  if (candidato.endsWith(')') &&
      '('.allMatches(candidato).length < ')'.allMatches(candidato).length) {
    candidato = candidato.substring(0, candidato.length - 1);
  }
  final uri = urlDeEstudo(candidato);
  if (uri == null) return null;
  var titulo = (assunto ?? '').trim();
  if (titulo.isEmpty || titulo == candidato) {
    titulo = limpo.replaceRange(match.start, match.end, '').trim();
    titulo = titulo.split(RegExp(r'\r?\n')).first.trim();
  }
  if (titulo.isEmpty) titulo = uri.host;
  return (url: candidato, titulo: String.fromCharCodes(titulo.runes.take(250)));
}

class RascunhoItemCompartilhado {
  const RascunhoItemCompartilhado({this.titulo='',this.url='',this.isbn='',this.doi='',this.notas=''});
  final String titulo,url,isbn,doi,notas;
  bool get escolherTipo => isbn.isEmpty&&doi.isEmpty&&url.isEmpty;
  String get descricao => isbn.isNotEmpty?'Livro · ISBN $isbn':
    doi.isNotEmpty?'Artigo · DOI $doi':url.isNotEmpty?'Guardar o link na biblioteca':'Escolher tipo e cadastrar título';
}

String _limitarTitulo(String texto) {
  final valor=texto.trim();
  if(valor.length<=250) return valor;
  var limite=250;
  if(valor.codeUnitAt(limite-1)>=0xd800&&valor.codeUnitAt(limite-1)<=0xdbff) limite--;
  return valor.substring(0,limite).trimRight();
}

/// Reconhecimento exclusivamente local, sem consulta ou criação automática.
RascunhoItemCompartilhado rascunhoBibliotecaCompartilhada(String texto,{String? assunto}) {
  final limpo=texto.trim();
  final link=rascunhoItemCompartilhado(texto,assunto:assunto);
  final uri=link==null?null:Uri.tryParse(link.url);
  String tituloRestante(String trecho) {
    final a=(assunto??'').trim();
    if(a.isNotEmpty&&a!=trecho&&a!=limpo) return _limitarTitulo(a);
    final resto=limpo.replaceFirst(trecho,'').trim().replaceFirst(RegExp(r'^(?:ISBN(?:-1[03])?|DOI)\s*:?\s*$',caseSensitive:false),'').trim();
    return _limitarTitulo(resto.split(RegExp(r'\r?\n')).first);
  }
  String? doi;
  String? trechoDoi;
  if(uri!=null&&{'doi.org','dx.doi.org'}.contains(uri.host.toLowerCase())){
    trechoDoi=link!.url;
    try{doi=normalizarDoi(uri.pathSegments.join('/'));}on FormatException{/* Link comum. */}
  }else{
    final m=RegExp(r'(?:^|\n|DOI\s*:\s*)(10\.\d{4,9}/[^\s<>"]+)',caseSensitive:false).firstMatch(limpo);
    if(m!=null){
      trechoDoi=m.group(0)!.trim();
      try{doi=normalizarDoi(m.group(1));}on FormatException{/* Texto comum. */}
    }
  }
  if(doi!=null&&trechoDoi!=null) {
    return RascunhoItemCompartilhado(titulo:tituloRestante(trechoDoi),doi:doi,url:link?.url??'');
  }
  final m=RegExp(r'(?:^|\n)\s*(?:ISBN(?:-1[03])?\s*:?\s*)?([0-9Xx][0-9Xx -]{8,24})\s*(?:$|\n)',caseSensitive:false).firstMatch(limpo);
  if(m!=null){
    final trecho=m.group(1)!.trim();
    try{
      final isbn=normalizarIsbn(trecho);
      if(isbn!=null&&(isbn.startsWith('978')||isbn.startsWith('979'))) {
        return RascunhoItemCompartilhado(titulo:tituloRestante(m.group(0)!.trim()),isbn:isbn,url:link?.url??'');
      }
    }on FormatException{/* Um código inválido é tratado como texto, sem consulta. */}
  }
  if(link!=null) return RascunhoItemCompartilhado(titulo:link.titulo,url:link.url);
  final linha=limpo.split(RegExp(r'\r?\n')).first;
  final titulo=_limitarTitulo((assunto??'').trim().isEmpty?linha:assunto!);
  return RascunhoItemCompartilhado(titulo:titulo,notas:limpo==titulo?'':texto);
}

enum _DestinoTexto { cartao, anotacao, item }

/// A escolha precede a edição; o usuário pode cancelar sem criar registros.
Future<void> abrirTextoCompartilhado(BuildContext context, String texto, {String? destinoPreferido, String? assunto}) async {
  final nota = rascunhoAnotacaoCompartilhada(texto);
  final item = rascunhoItemCompartilhado(texto, assunto: assunto);
  final trechos = texto.trim().runes.take(241).toList();
  final previa = String.fromCharCodes(trechos.take(240)) + (trechos.length > 240 ? '…' : '');
  final cabeCartao = texto.trim().length <= 5000;
  final destino = destinoPreferido == 'item' && item != null ? _DestinoTexto.item :
      destinoPreferido == 'anotacao' ? _DestinoTexto.anotacao :
      destinoPreferido == 'cartao' && cabeCartao ? _DestinoTexto.cartao :
      await mostrarPainelInferior<_DestinoTexto>(
    context: context,
    builder: (ctx) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('Salvar no Cotidia', style: Theme.of(ctx).textTheme.titleLarge)),
          const SizedBox(height: 8),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(previa, maxLines: 3, overflow: TextOverflow.ellipsis,
              style: Theme.of(ctx).textTheme.bodyMedium)),
          const SizedBox(height: 12),
          ListTile(leading: const Icon(Icons.add_card),
            title: const Text('Novo cartão'),
            enabled: cabeCartao,
            subtitle: Text(cabeCartao ? 'Para memorizar e revisar' : 'Limite de 5.000 caracteres'),
            onTap: cabeCartao ? () => Navigator.pop(ctx, _DestinoTexto.cartao) : null),
          ListTile(leading: const Icon(Icons.note_alt_outlined),
            title: const Text('Nova anotação'),
            subtitle: const Text('Para guardar ideias, textos e referências'),
            onTap: () => Navigator.pop(ctx, _DestinoTexto.anotacao)),
          if (item != null) ListTile(leading: const Icon(Icons.link),
            title: const Text('Novo item'), subtitle: const Text('Guardar o link na biblioteca'),
            onTap: () => Navigator.pop(ctx, _DestinoTexto.item)),
          if (destinoPreferido == 'item' && item == null)
            const Padding(padding: EdgeInsets.all(12), child: Text('Não foi encontrado um link HTTP ou HTTPS. Você pode guardar o texto como anotação.')),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        ]),
    ),
  );
  if (!context.mounted || destino == null) return;
  if (destino == _DestinoTexto.cartao) {
    final r = rascunhoCompartilhado(texto);
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) =>
      EditorCartao(frente: r.frente, verso: r.verso)));
  } else if (destino == _DestinoTexto.item && item != null) {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) =>
      EditorItem(tituloInicial: item.titulo, urlInicial: item.url)));
  } else {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) =>
      EditorAnotacao(tituloInicial: nota.titulo, textoInicial: nota.texto)));
  }
}

/// Abre um rascunho editável. Nenhum texto externo é salvo automaticamente.
class CompartilharTextoHost extends StatefulWidget {
  const CompartilharTextoHost({super.key, required this.child});
  final Widget child;
  @override
  State<CompartilharTextoHost> createState() => _CompartilharTextoHostState();
}

class _CompartilharTextoHostState extends State<CompartilharTextoHost> with WidgetsBindingObserver {
  bool ocupado = false;
  @override
  void initState() {
    super.initState();
    if (!Platform.isAndroid) return;
    WidgetsBinding.instance.addObserver(this);
    _canal.setMethodCallHandler((call) async {
      if(call.method == 'sharedText') unawaited(_receber());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_receber()));
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if(state == AppLifecycleState.resumed) unawaited(_receber());
  }

  Future<void> _receber() async {
    if (!mounted || ocupado) return;
    ocupado = true;
    try {
      while (mounted) {
        final recebido = await _canal.invokeMapMethod<String, String>('consumeText');
        final texto = recebido?['texto'];
        if (texto == null || !mounted) break;
        try {
          await abrirTextoCompartilhado(context, texto, destinoPreferido: recebido?['destino'], assunto: recebido?['assunto']);
        } on FormatException catch (e) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
        }
      }
    } on PlatformException {
      // Integração opcional: o caderno continua acessível pelo app.
    } on MissingPluginException {
      // Sem integração nativa nesta plataforma.
    } finally { ocupado = false; }
  }
  @override
  void dispose() {
    if(Platform.isAndroid) {
      WidgetsBinding.instance.removeObserver(this);
      _canal.setMethodCallHandler(null);
    }
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => widget.child;
}
