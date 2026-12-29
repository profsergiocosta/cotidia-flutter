import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Rascunhos privados, separados dos registros confirmados no SQLite.
class RascunhosAnotacoes {
  RascunhosAnotacoes({this.diretorio});
  final Future<Directory> Function()? diretorio;
  Future<void> _fila=Future<void>.value();

  Future<File> _arquivo(String? id) async {
    final dir=await (diretorio??getApplicationSupportDirectory)();
    final nome=id==null?'nova':'nota-${base64Url.encode(utf8.encode(id))}';
    return File(p.join(dir.path,'rascunhos', '$nome.json'));
  }

  Future<Map<String,dynamic>?> ler(String? id) async {
    await _fila;
    final f=await _arquivo(id);
    if(!await f.exists())return null;
    final dados=jsonDecode(await f.readAsString());
    if(dados is! Map<String,dynamic>||dados['titulo'] is! String||
      dados['texto'] is! String||dados['topicos'] is! String||dados['fixada'] is! bool||
      (dados['item']!=null&&dados['item'] is! String)||
      (dados['colecao']!=null&&dados['colecao'] is! String)){
      throw const FormatException('Rascunho inválido.');
    }
    return dados;
  }

  Future<void> _enfileirar(Future<void> Function() gravar){
    final tarefa=_fila.then((_)=>gravar());
    _fila=tarefa.then<void>((_){},onError:(Object _,StackTrace __){});
    return tarefa;
  }

  Future<void> salvar(String? id,Map<String,dynamic> dados)=>_enfileirar(()async{
    final f=await _arquivo(id);
    await f.parent.create(recursive:true);
    final tmp=File('${f.path}.tmp');
    await tmp.writeAsString(jsonEncode(dados),flush:true);
    await tmp.rename(f.path);
  });

  Future<void> apagar(String? id)=>_enfileirar(()async{
    final f=await _arquivo(id);
    if(await f.exists())await f.delete();
  });
}
final rascunhosAnotacoesProvider=Provider<RascunhosAnotacoes>((ref)=>RascunhosAnotacoes());
