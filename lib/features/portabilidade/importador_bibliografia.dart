import 'portabilidade.dart';
import '../biblioteca/cadastro_tipo.dart';
import '../biblioteca/regras_item.dart';

class EntradaBibliografia {
  const EntradaBibliografia(this.item,this.motivo);
  final Objeto item;
  final String? motivo;
  bool get nova=>motivo==null;
}

String _titulo(Objeto item)=>(item['titulo'] as String).toLowerCase().trim().replaceAll(RegExp(r'\s+'),' ');
bool _duplicado(Objeto a,Objeto b){
  if(a['doi']!=null&&a['doi']==b['doi']||a['isbn']!=null&&a['isbn']==b['isbn'])return true;
  if(a['doi']!=null&&b['doi']!=null&&a['doi']!=b['doi']||a['isbn']!=null&&b['isbn']!=null&&a['isbn']!=b['isbn'])return false;
  return a['tipo']==b['tipo']&&_titulo(a)==_titulo(b)&&
    (a['ano']==null||b['ano']==null||a['ano']==b['ano']||
      (a['doi']==null&&b['doi']==null&&a['isbn']==null&&b['isbn']==null&&a['url']==b['url']));
}

/// Prévia sem mutações; o mesmo teste é refeito na transação de importação.
class ImportadorBibliografia {
  ImportadorBibliografia(this.portabilidade);
  final PortabilidadeRepository portabilidade;
  Future<List<EntradaBibliografia>> previa(List<Objeto> itens)async{
    final locais=await portabilidade.db.select(portabilidade.db.itens).get();
    final existentes=[for(final i in locais) <String,dynamic>{
      'titulo':i.titulo,'tipo':i.tipo,'ano':i.ano,'doi':i.doi,'isbn':i.isbn,'url':i.url,
    }];
    final novos=<Objeto>[];
    final result=<EntradaBibliografia>[];
    for(final i in itens){
      final motivo=existentes.any((e)=>_duplicado(i,e))?'Já existente ou possível duplicata':
        novos.any((e)=>_duplicado(i,e))?'Repetido no arquivo':null;
      if(motivo==null)novos.add(i);
      result.add(EntradaBibliografia(i,motivo));
    }
    return result;
  }
  Future<({int novos,int ignorados})> importar(List<Objeto> selecionados) =>
    portabilidade.db.transaction(()async{
      final conferidos=await previa(selecionados);
      final novos=conferidos.where((e)=>e.nova).map((e)=>e.item).toList();
      if(novos.isEmpty)return (novos:0,ignorados:selecionados.length);
      final dados=<String,dynamic>{
        'formato':'academic-tracker','versao':1,'itens':novos,
        'registros':[for(final i in novos) {
          'item':i['ref'],'status':'quero_estudar',
          'medida':medidaSugerida(TipoItem.values.byName(i['tipo'] as String)),
        }],
      };
      final r=await portabilidade.importar(dados);
      return (novos:r.itens,ignorados:selecionados.length-r.itens);
    });
}
