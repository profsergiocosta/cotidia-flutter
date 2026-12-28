import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import '../../core/ui/capas_locais.dart';
import 'portabilidade.dart';

const limiteZip = 128 * 1024 * 1024;
const _maxEntradas = 20002;
const _manifesto = 'manifesto.json';
const _dados = 'cotidia.json';

class BackupCompleto {
  const BackupCompleto(this.dados,this.capas,this.aparencia);
  final Objeto dados;
  // Chaves são refs do JSON, não caminhos no dispositivo.
  final Map<String,Uint8List> capas;
  final String aparencia;
}

String _hash(List<int> bytes)=>sha256.convert(bytes).toString();

Uint8List criarZip(BackupCompleto backup){
  final dados=Uint8List.fromList(utf8.encode(jsonEncode(backup.dados)));
  lerArquivoWeb(dados,backup:true);
  final archive=Archive();
  final capas=<Map<String,String>>[];
  var total=dados.length;
  archive.addFile(ArchiveFile.bytes(_dados,dados));
  var n=0;
  for(final e in backup.capas.entries){
    final bytes=e.value;
    if(bytes.isEmpty||bytes.length>CapasLocais.maxBytes) throw const FormatException('Capa inválida ou muito grande.');
    total+=bytes.length;
    if(total>limiteZip||++n>=_maxEntradas-1) throw const FormatException('Backup excede o limite de 128 MB.');
    final nome='capas/$n.png';
    archive.addFile(ArchiveFile.bytes(nome,bytes));
    capas.add({'item':e.key,'arquivo':nome,'sha256':_hash(bytes)});
  }
  final manifesto=utf8.encode(jsonEncode({'formato':'cotidia-backup','versao':1,
    'dados_sha256':_hash(dados),'aparencia':backup.aparencia,'capas':capas}));
  if(manifesto.length>limiteJsonBackup||total+manifesto.length>limiteZip) throw const FormatException('Backup excede o limite de 128 MB.');
  archive.addFile(ArchiveFile.bytes(_manifesto,manifesto));
  final zip=ZipEncoder().encode(archive);
  if(zip.length>limiteZip) throw const FormatException('Backup excede o limite de 128 MB.');
  return Uint8List.fromList(zip);
}

// Verifica a tabela central antes de pedir ao decodificador que descompacte.
// Aceita apenas ZIPs comuns, de volume único, dentro dos limites do aplicativo.
void verificarTamanhoZip(Uint8List bytes){
  if(bytes.length<22||bytes.length>limiteZip) throw const FormatException('ZIP inválido ou maior que 128 MB.');
  final d=ByteData.sublistView(bytes);
  int u16(int i)=>d.getUint16(i,Endian.little);
  int u32(int i)=>d.getUint32(i,Endian.little);
  var fim=bytes.length-22;
  final minimo=fim-65535<0?0:fim-65535;
  while(fim>=minimo && (u32(fim)!=0x06054b50||fim+22+u16(fim+20)!=bytes.length)){fim--;}
  if(fim<minimo||u16(fim+4)!=0||u16(fim+6)!=0||u16(fim+8)!=u16(fim+10)) throw const FormatException('ZIP inválido.');
  final qtd=u16(fim+10), tamanho=u32(fim+12);
  var pos=u32(fim+16), soma=0;
  if(qtd>_maxEntradas||pos+tamanho!=fim) throw const FormatException('Estrutura ZIP inválida.');
  for(var i=0;i<qtd;i++){
    if(pos+46>fim||u32(pos)!=0x02014b50) throw const FormatException('Entrada ZIP inválida.');
    final tamanhoEntrada=u32(pos+24);
    soma+=tamanhoEntrada;
    if(tamanhoEntrada>limiteJsonBackup||soma>limiteZip) throw const FormatException('ZIP descompactado excede o limite.');
    pos+=46+u16(pos+28)+u16(pos+30)+u16(pos+32);
  }
  if(pos!=fim) throw const FormatException('Estrutura ZIP inválida.');
}

BackupCompleto lerZip(Uint8List bytes){
  try{
    verificarTamanhoZip(bytes);
    final archive=ZipDecoder().decodeBytes(bytes);
    final arquivos=<String,ArchiveFile>{};
    for(final f in archive.files){
      if(!f.isFile||arquivos.containsKey(f.name)||
        (f.name!=_manifesto&&f.name!=_dados&&!RegExp(r'^capas/[1-9][0-9]*\.png$').hasMatch(f.name))){
        throw const FormatException('Arquivo inesperado ou duplicado no ZIP.');
      }
      arquivos[f.name]=f;
    }
    Uint8List obter(String nome,int limite){
      final f=arquivos.remove(nome);
      if(f==null||f.size<=0||f.size>limite) throw const FormatException('Arquivo ausente ou grande demais no ZIP.');
      final conteudo=f.content;
      if(conteudo.length!=f.size) throw const FormatException('Arquivo incompleto no ZIP.');
      return Uint8List.fromList(conteudo);
    }
    final m=jsonDecode(utf8.decode(obter(_manifesto,limiteJsonBackup)));
    if(m is! Map<String,dynamic>||m['formato']!='cotidia-backup'||m['versao']!=1||m['capas'] is! List){
      throw const FormatException('Selecione um backup completo Cotidia válido.');
    }
    final dadosBytes=obter(_dados,limiteJsonBackup);
    if(_hash(dadosBytes)!=m['dados_sha256']) throw const FormatException('Dados do backup corrompidos.');
    final dados=lerArquivoWeb(dadosBytes,backup:true);
    if(dados['_cotidia_offline']!=1) throw const FormatException('Backup sem dados nativos.');
    final refs=(dados['itens'] as List? ?? []).map((i)=>i['ref']).toSet();
    final capas=<String,Uint8List>{};
    for(final c in m['capas'] as List){
      if(c is! Map<String,dynamic>||c['item'] is! String||c['arquivo'] is! String||
         !refs.contains(c['item'])||capas.containsKey(c['item'])||!RegExp(r'^capas/[1-9][0-9]*\.png$').hasMatch(c['arquivo'] as String)){
        throw const FormatException('Vínculo de capa inválido.');
      }
      final imagem=obter(c['arquivo'] as String,CapasLocais.maxBytes);
      if(_hash(imagem)!=c['sha256']) throw const FormatException('Imagem corrompida no backup.');
      capas[c['item'] as String]=imagem;
    }
    if(arquivos.isNotEmpty) throw const FormatException('O ZIP contém arquivos não declarados.');
    final tema=m['aparencia'];
    if(tema is! String||!['light','dark','system'].contains(tema)) throw const FormatException('Preferência de aparência inválida.');
    return BackupCompleto(dados,capas,tema);
  }on FormatException{rethrow;}catch(_){throw const FormatException('Não foi possível ler o ZIP do Cotidia.');}
}

class BackupRepository {
  BackupRepository(this.portabilidade,this.capas);
  final PortabilidadeRepository portabilidade;
  final CapasLocais capas;

  Future<Uint8List> exportar(String aparencia)=>portabilidade.db.transaction(()async{
    if(await portabilidade.db.select(portabilidade.db.cronometros).getSingleOrNull()!=null){
      throw const FormatException('Encerre e registre o cronômetro antes de criar o backup completo.');
    }
    final dados=lerArquivoWeb(utf8.encode(await portabilidade.exportar(backup:true)),backup:true);
    final imagens=<String,Uint8List>{};
    var total=0;
    for(final i in dados['itens'] as List){
      final imagem=await capas.lerParaBackup(i['_id_local'] as String);
      if(imagem!=null){
        total+=imagem.length;
        if(total>limiteZip) throw const FormatException('Capas excedem o limite de 128 MB.');
        imagens[i['ref'] as String]=imagem;
      }
    }
    return criarZip(BackupCompleto(dados,imagens,aparencia));
  });

  Future<ResumoImportacao> previa(BackupCompleto backup)=>portabilidade.importar(backup.dados,previa:true,backup:true);

  Future<({ResumoImportacao resumo,int capasNovas,int capasPreservadas})> restaurar(BackupCompleto backup)async{
    final criadas=<String>[];
    var preservadas=0;
    try{
      final resumo=await portabilidade.db.transaction(()async{
        final r=await portabilidade.importar(backup.dados,backup:true);
        for(final e in backup.capas.entries){
          final id=r.mapaItens[e.key];
          if(id==null) throw const FormatException('Imagem sem item correspondente.');
          if(await capas.existe(id)){preservadas++;continue;}
          // A lista de compensação só contém capas que não existiam.
          criadas.add(id);
          await capas.salvar(id,e.value);
        }
        return r;
      });
      return (resumo:resumo,capasNovas:criadas.length,capasPreservadas:preservadas);
    }catch(_){
      for(final id in criadas){
        try{await capas.remover(id);}catch(_){/* Uma falha de disco não altera registros anteriores. */}
      }
      rethrow;
    }
  }
}
