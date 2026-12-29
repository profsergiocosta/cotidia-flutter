import '../../core/database/app_database.dart';

String duracaoHistorico(int minutos) {
  if(minutos<60)return '$minutos min';
  final horas=minutos~/60;
  final resto=minutos%60;
  return resto==0?'${horas}h':'${horas}h ${resto.toString().padLeft(2,'0')}min';
}

List<({String dia,int minutos})> diasRecentes(Iterable<SessaoLocal> sessoes,{int limite=5}){
  final porDia=<String,int>{};
  for(final s in sessoes){
    porDia.update(s.data,(n)=>n+s.minutos,ifAbsent:()=>s.minutos);
  }
  final dias=porDia.keys.toList()..sort((a,b)=>b.compareTo(a));
  return [for(final d in dias.take(limite)) (dia:d,minutos:porDia[d]!)];
}

String mesDaSessao(SessaoLocal s)=>s.data.substring(0,7);

String rotuloMesHistorico(String mes){
  const nomes=['Janeiro','Fevereiro','Março','Abril','Maio','Junho',
    'Julho','Agosto','Setembro','Outubro','Novembro','Dezembro'];
  final d=DateTime.tryParse('$mes-01');
  return d==null?mes:'${nomes[d.month-1]} de ${d.year}';
}

List<SessaoLocal> filtrarHistorico(Iterable<SessaoLocal> sessoes,
    {String? dia,String mes='',String item=''})=>sessoes.where((s)=>
      (dia==null||s.data==dia)&&(mes.isEmpty||mesDaSessao(s)==mes)&&
      (item.isEmpty||s.itemId==item)).toList()..sort((a,b){
      final d=b.data.compareTo(a.data);
      if(d!=0)return d;
      final c=b.criadaEm.compareTo(a.criadaEm);
      return c==0?a.id.compareTo(b.id):c;
    });
