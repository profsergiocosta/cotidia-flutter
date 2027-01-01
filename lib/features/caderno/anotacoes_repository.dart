import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../core/database/app_database.dart';
import '../colecoes/colecoes_repository.dart';

List<String> topicosAnotacao(AnotacaoLocal n) => (jsonDecode(n.topicosJson) as List).whereType<String>().toList();

class AnotacoesRepository {
  AnotacoesRepository(this.db,{DateTime Function()? clock}):clock=clock??DateTime.now;
  final AppDatabase db;
  final DateTime Function() clock;
  Stream<List<AnotacaoLocal>> observar() => (db.select(db.anotacoes)
    ..orderBy([(t)=>OrderingTerm.desc(t.fixada),(t)=>OrderingTerm.desc(t.atualizadoEm)])).watch();
  Future<String> salvar({String? id, required String titulo, required String texto,
    String? itemId,String? colecaoId,List<String> topicos=const [],bool fixada=false})=>db.transaction(()async{
    titulo=titulo.trim();
    if(titulo.length>200||texto.length>50000||(titulo.isEmpty&&texto.trim().isEmpty)){
      throw const FormatException('Informe um título ou conteúdo. Limites: 200 caracteres no título e 50.000 no texto.');
    }
    final tags=topicos.map((t)=>t.trim().toLowerCase()).where((t)=>t.isNotEmpty).toSet().toList();
    if(tags.length>30||tags.any((t)=>t.length>80)) throw const FormatException('Use até 30 tópicos de até 80 caracteres.');
    if(colecaoId!=null&&!(await ColecoesRepository(db).listar()).any((c)=>c.id==colecaoId)){
      throw const FormatException('Coleção não encontrada.');
    }
    final agora=clock().toUtc(), nid=id??const Uuid().v4();
    final dados=AnotacoesCompanion(id:Value(nid),titulo:Value(titulo),texto:Value(texto),
      itemId:Value(itemId),colecaoId:Value(colecaoId),topicosJson:Value(jsonEncode(tags)),fixada:Value(fixada),
      criadoEm:id==null?Value(agora):const Value.absent(),atualizadoEm:Value(agora));
    if(id==null){
      await db.into(db.anotacoes).insert(dados);
    }else{
      final n=await (db.update(db.anotacoes)..where((t)=>t.id.equals(nid))).write(dados);
      if(n!=1) throw const FormatException('Anotação não encontrada.');
    }
    return nid;
  });
  /// Persiste só o texto, sem sobrescrever título, tópicos ou vínculos.
  Future<void> atualizarChecklist(String id, String anterior, String novo) async {
    final n = await (db.update(db.anotacoes)
      ..where((t) => t.id.equals(id) & t.texto.equals(anterior))).write(
        AnotacoesCompanion(texto:Value(novo), atualizadoEm:Value(clock().toUtc())));
    if (n != 1) {
      throw const FormatException('A anotação mudou. Reabra antes de marcar tarefas.');
    }
  }
  Future<void> remover(String id)async{
    await (db.delete(db.anotacoes)..where((t)=>t.id.equals(id))).go();
  }
}
