import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class EstadoBackup {
  const EstadoBackup({this.ultimo,this.lembrete=false});
  final DateTime? ultimo;
  final bool lembrete;
  bool pendente(DateTime agora)=>lembrete&&
    (ultimo==null||agora.difference(ultimo!).inDays>=7);
}

class PreferenciaBackup {
  PreferenciaBackup({this.diretorio});
  final Future<Directory> Function()? diretorio;
  Future<void> _fila=Future<void>.value();
  Future<File> _arquivo()async{
    final dir=await (diretorio??getApplicationSupportDirectory)();
    return File(p.join(dir.path,'backup-preferencia.json'));
  }
  Future<EstadoBackup> _ler()async{
    final f=await _arquivo();
    if(!await f.exists())return const EstadoBackup();
    final m=jsonDecode(await f.readAsString()) as Map<String,dynamic>;
    return EstadoBackup(ultimo:DateTime.tryParse(m['ultimo']?.toString()??'')?.toLocal(),
      lembrete:m['lembrete']==true);
  }
  Future<EstadoBackup> ler()async{
    await _fila;
    try{return await _ler();}catch(_){return const EstadoBackup();}
  }
  Future<void> _atualizar(EstadoBackup Function(EstadoBackup) mudar){
    final t=_fila.then((_)async{
      final atual=mudar(await _ler());
      final f=await _arquivo();
      await f.parent.create(recursive:true);
      final tmp=File('${f.path}.tmp');
      await tmp.writeAsString(jsonEncode({'ultimo':atual.ultimo?.toUtc().toIso8601String(),
        'lembrete':atual.lembrete}),flush:true);
      await tmp.rename(f.path);
    });
    _fila=t.then<void>((_){},onError:(Object _,StackTrace __){});
    return t;
  }
  Future<void> registrar(DateTime agora)=>_atualizar((a)=>EstadoBackup(ultimo:agora,lembrete:a.lembrete));
  Future<void> definirLembrete(bool valor)=>_atualizar((a)=>EstadoBackup(ultimo:a.ultimo,lembrete:valor));
}
final preferenciaBackupProvider=Provider<PreferenciaBackup>((ref)=>PreferenciaBackup());
final estadoBackupProvider=FutureProvider<EstadoBackup>((ref)=>ref.watch(preferenciaBackupProvider).ler());
