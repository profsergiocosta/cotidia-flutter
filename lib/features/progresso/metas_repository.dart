import 'dart:convert';
import 'package:drift/drift.dart';
import '../../core/database/app_database.dart';
import '../biblioteca/regras_item.dart';
import 'ofensiva.dart';

typedef MapaMeta = Map<String,dynamic>;
MapaMeta _obj(dynamic v) => v is MapaMeta ? v : <String,dynamic>{};
List<MapaMeta> _lista(dynamic v) => v is List ? v.whereType<MapaMeta>().toList() : [];

class MetaSemanal {
  const MetaSemanal({this.porMinutos = false, this.valor = 4});
  final bool porMinutos;
  final int valor;
  bool get valida => valor >= 1 && valor <= (porMinutos ? 10080 : 7);
  String get rotulo => '$valor ${porMinutos ? 'min' : 'dias'}/semana';
  MapaMeta toJson() => {'tipo':porMinutos?'minutos':'dias','valor':valor};
  static MetaSemanal? ler(dynamic v) {
    final m = _obj(v);
    final valor = m['valor'];
    if (valor is! int || !['dias','minutos'].contains(m['tipo'])) return null;
    final meta = MetaSemanal(porMinutos:m['tipo']=='minutos',valor:valor);
    return meta.valida ? meta : null;
  }
  int realizado(Iterable<SessaoLocal> sessoes, DateTime hoje) {
    final inicio = dataCivil(segunda(hoje)), fim = dataCivil(hoje);
    final semana = sessoes.where((s) => s.data.compareTo(inicio)>=0 && s.data.compareTo(fim)<=0);
    return porMinutos ? semana.fold<int>(0,(n,s)=>n+s.minutos) : semana.map((s)=>s.data).toSet().length;
  }
}

class MetaRecorteLocal {
  const MetaRecorteLocal({required this.chave, required this.meta});
  /// t:tipo ou c:nome da coleção, o mesmo contrato do JSON Web.
  final String chave;
  final MetaSemanal meta;
  MapaMeta toJson()=>{...meta.toJson(), if(chave.startsWith('t:')) 'tipo_item':chave.substring(2)
    else 'colecao':chave.substring(2)};
  static MetaRecorteLocal? ler(dynamic v) {
    final m=_obj(v), meta=MetaSemanal.ler(v);
    if(meta==null) return null;
    if(TipoItem.values.any((t)=>t.name==m['tipo_item'])) {
      return MetaRecorteLocal(chave:'t:${m['tipo_item']}',meta:meta);
    }
    if(m['colecao'] is String && (m['colecao'] as String).isNotEmpty) {
      return MetaRecorteLocal(chave:'c:${m['colecao']}',meta:meta);
    }
    return null;
  }
}

class MetaAnualLocal {
  const MetaAnualLocal({required this.ano, required this.tipo, required this.quantidade});
  final int ano, quantidade;
  final String tipo;
  bool get valida=>ano>=2000&&ano<=2100&&quantidade>=1&&quantidade<=1000&&
    (tipo.isEmpty||TipoItem.values.any((t)=>t.name==tipo&&t!=TipoItem.pratica));
  int realizados(Iterable<ItemLocal> itens)=>itens.where((i)=>i.tipo!='pratica' &&
    i.status=='concluido' && (i.concluidoEm?.startsWith('$ano-')??false) &&
    (tipo.isEmpty||i.tipo==tipo)).length;
  MapaMeta toJson()=>{'ano':ano,'tipo':tipo,'quantidade':quantidade};
  static MetaAnualLocal? ler(dynamic v) {
    final m=_obj(v);
    final ano=m['ano'], tipo=m['tipo'], quantidade=m['quantidade'];
    if(ano is! int||tipo is! String||quantidade is! int) return null;
    final a=MetaAnualLocal(ano:ano,tipo:tipo,quantidade:quantidade);
    return a.valida?a:null;
  }
}

class MetasLocais {
  MetasLocais(MapaMeta extras): geral=MetaSemanal.ler(extras['meta'])??const MetaSemanal(),
    recortes=_lista(extras['metas_recorte']).map(MetaRecorteLocal.ler).whereType<MetaRecorteLocal>().toList(),
    anuais=_lista(extras['metas_anuais']).map(MetaAnualLocal.ler).whereType<MetaAnualLocal>().toList();
  final MetaSemanal geral;
  final List<MetaRecorteLocal> recortes;
  final List<MetaAnualLocal> anuais;
}

class MetasRepository {
  MetasRepository(this.db);
  final AppDatabase db;
  MapaMeta _decodificar(DadosWebLocal? r)=>r==null?{}:_obj(jsonDecode(r.json));
  Stream<MetasLocais> observar()=>db.select(db.dadosWeb).watchSingleOrNull().map((r)=>MetasLocais(_decodificar(r)));
  Future<void> _editar(void Function(MapaMeta) f)=>db.transaction(()async{
    final extras=_decodificar(await db.select(db.dadosWeb).getSingleOrNull());
    f(extras);
    await db.into(db.dadosWeb).insertOnConflictUpdate(DadosWebCompanion.insert(id:const Value(1),json:jsonEncode(extras)));
  });
  Future<void> definirGeral(MetaSemanal meta)=>_editar((extras){
    if(!meta.valida) throw const FormatException('Meta fora dos limites.');
    extras['meta']=meta.toJson();
  });
  Future<void> definirRecorte(String chave,MetaSemanal? meta)=>_editar((extras){
    if(meta!=null&&!meta.valida) throw const FormatException('Meta fora dos limites.');
    final lista=_lista(extras['metas_recorte']);
    lista.removeWhere((m)=>MetaRecorteLocal.ler(m)?.chave==chave);
    if(meta!=null){
      if(lista.length>=5) throw const FormatException('Limite de cinco metas por tipo ou coleção.');
      final m=MetaRecorteLocal(chave:chave,meta:meta);
      if(MetaRecorteLocal.ler(m.toJson())==null) throw const FormatException('Recorte inválido.');
      if(chave.startsWith('c:')&&!_lista(extras['colecoes']).any((c)=>c['nome']==chave.substring(2))){
        throw const FormatException('Coleção não encontrada.');
      }
      lista.add(m.toJson());
    }
    extras['metas_recorte']=lista;
  });
  Future<void> definirAnual(MetaAnualLocal a,{bool excluir=false})=>_editar((extras){
    if(!a.valida) throw const FormatException('Meta anual inválida.');
    final lista=_lista(extras['metas_anuais']);
    lista.removeWhere((m)=>m['ano']==a.ano&&m['tipo']==a.tipo);
    if(!excluir) lista.add(a.toJson());
    extras['metas_anuais']=lista;
  });
}
