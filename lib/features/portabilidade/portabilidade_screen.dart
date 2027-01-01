import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
// Mantém a API Material do SDK durante a migração para material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../ajuda/preferencia_guia.dart';
import '../biblioteca/regras_item.dart';
import 'portabilidade.dart';
import 'integracoes.dart';
import 'bibliografia_importacao.dart';
import 'importador_bibliografia.dart';
import 'previa_bibliografia.dart';
import 'backup_completo.dart';
import 'preferencia_backup.dart';
import 'markdown_intercambio.dart';
import '../../core/ui/capas_locais.dart';
import '../../core/ui/aparencia.dart';

class PortabilidadeScreen extends ConsumerStatefulWidget {
  const PortabilidadeScreen({super.key, this.somenteBibliografia = false});
  final bool somenteBibliografia;
  @override
  ConsumerState<PortabilidadeScreen> createState() => _PortabilidadeScreenState();
}

class _PortabilidadeScreenState extends ConsumerState<PortabilidadeScreen> {
  bool ocupado = false;
  String? resultado;
  String operacao = '';
  bool erro = false;
  Future<void> _acao(String descricao, Future<void> Function() acao) async {
    if (ocupado) return;
    setState(() { ocupado = true; resultado = null; erro = false; operacao = descricao; });
    try {
      await acao();
    } catch (e) {
      if (mounted) {
        setState(() {
          erro = true;
          resultado = e is FormatException ? e.message : 'Não foi possível concluir a operação. Confira os registros e tente novamente.';
        });
      }
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  BackupRepository get _backup => BackupRepository(ref.read(portabilidadeProvider),CapasLocais.instancia);

  Future<void> _exportarZip()=>_acao('Criando backup ZIP', ()async{
    final tema=ref.read(temaProvider).value??ThemeMode.system;
    final bytes=await _backup.exportar(tema.name);
    if(!mounted) return;
    final caminho=await FilePicker.platform.saveFile(dialogTitle:'Salvar backup completo',
      fileName:'cotidia-completo-${dataCivil(DateTime.now())}.zip',bytes:bytes);
    if(caminho!=null&&mounted){
      var aviso='';
      try{
        await ref.read(preferenciaBackupProvider).registrar(DateTime.now());
        if(mounted)ref.invalidate(estadoBackupProvider);
      }catch(_){aviso=' Não foi possível registrar a data do backup.';}
      if(mounted)setState(()=>resultado='Backup completo ZIP exportado. Guarde-o fora do aparelho.$aviso');
    }
  });

  Future<void> _restaurarZip()=>_acao('Restaurando backup ZIP', ()async{
    final escolha=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['zip'],withData:false);
    if(escolha==null||!mounted) return;
    final f=escolha.files.single;
    if(f.path==null||f.size>limiteZip) throw const FormatException('ZIP inacessível ou maior que 128 MB.');
    final arquivo=File(f.path!);
    if(await arquivo.length()>limiteZip) throw const FormatException('ZIP maior que 128 MB.');
    final dados=lerZip(await arquivo.readAsBytes());
    if(!mounted) return;
    final repo=_backup;
    final previa=await repo.previa(dados);
    if(!mounted) return;
    var aplicarTema=false;
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,set)=>AlertDialog(
      title:const Text('Restaurar backup completo'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(f.name),const SizedBox(height:12),Text(previa.descricao),
        Text('${previa.colecoes} coleções novas · ${dados.capas.length} capas no arquivo'),
        const SizedBox(height:12),const Text('Registros e capas existentes serão preservados. Nenhum dado será apagado.'),
        CheckboxListTile(contentPadding:EdgeInsets.zero,value:aplicarTema,onChanged:(v)=>set(()=>aplicarTema=v??false),title:const Text('Restaurar também a aparência')),
      ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancelar')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Restaurar'))])));
    if(ok!=true||!mounted) return;
    final r=await repo.restaurar(dados);
    if (mounted) await ref.read(guiaProvider.notifier).definir(false);
    var aviso='';
    if(aplicarTema&&mounted){
      try{await ref.read(temaProvider.notifier).mudar(ThemeMode.values.byName(dados.aparencia));}
      catch(_){aviso='\nNão foi possível salvar a aparência; os dados foram restaurados.';}
    }
    if(mounted) setState(()=>resultado='Restauração concluída.\n${r.resumo.descricao}\n${r.capasNovas} capas restauradas · ${r.capasPreservadas} preservadas$aviso');
  });

  Future<void> _exportar() => _acao('Exportando JSON', () async {
    final texto = await ref.read(portabilidadeProvider).exportar();
    final caminho = await FilePicker.platform.saveFile(
      dialogTitle: 'Salvar backup Cotidia', fileName: 'cotidia-${dataCivil(DateTime.now())}.json',
      bytes: Uint8List.fromList(utf8.encode(texto)));
    if (caminho != null && mounted) setState(() => resultado = 'Arquivo JSON exportado.');
  });

  Future<void> _exportarExterno(String formato) => _acao('Exportando $formato', () async {
    final dados = lerArquivoWeb(utf8.encode(await ref.read(portabilidadeProvider).exportar()));
    final (texto, extensao) = switch (formato) {
      'Anki' => (exportarAnki(dados), 'txt'),
      'CSV de cartões' => (exportarNotion(dados), 'csv'),
      'Sessões CSV' => (exportarSessoesCsv(dados),'csv'),
      'Calendário' => (exportarSessoesIcs(dados),'ics'),
      _ => (exportarMarkdown(dados), 'md'),
    };
    final caminho = await FilePicker.platform.saveFile(dialogTitle: 'Exportar $formato',
      fileName: 'cotidia-${dataCivil(DateTime.now())}.$extensao',
      bytes: Uint8List.fromList(utf8.encode(texto)));
    if (caminho != null && mounted) setState(() => resultado = 'Arquivo $formato exportado.');
  });

  Future<void> _exportarBibliografia() => _acao('Exportando BibTeX', () async {
    final dados=lerArquivoWeb(utf8.encode(await ref.read(portabilidadeProvider).exportar()));
    if(!mounted) return;
    final colecoes=(dados['colecoes'] as List? ?? []).whereType<Map<String,dynamic>>().toList();
    var escolha='';
    final recorte=await showDialog<String>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,set)=>AlertDialog(
      title:const Text('Exportar BibTeX'),content:DropdownButtonFormField<String>(isExpanded:true,initialValue:escolha,
        items:[const DropdownMenuItem(value:'',child:Text('Toda a biblioteca')),for(final c in colecoes) DropdownMenuItem(value:c['nome'] as String,child:Text(c['nome'] as String,overflow:TextOverflow.ellipsis))],
        onChanged:(v)=>set(()=>escolha=v??'')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancelar')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,escolha),child:const Text('Exportar'))])));
    if(recorte==null||!mounted) return;
    final texto=exportarBibtex(dados,colecao:recorte.isEmpty?null:recorte);
    final caminho=await FilePicker.platform.saveFile(dialogTitle:'Exportar BibTeX',fileName:'cotidia-bibliografia.bib',bytes:Uint8List.fromList(utf8.encode(texto)));
    if(caminho!=null&&mounted) setState(()=>resultado='Bibliografia BibTeX exportada.');
  });

  Future<void> _importarBibliografia(String formato) => _acao('Importando $formato', () async {
    final escolha=await FilePicker.platform.pickFiles(type:FileType.custom,
      allowedExtensions:formato=='BibTeX'?['bib','bibtex']:['ris'],withData:false);
    if(escolha==null||!mounted)return;
    final f=escolha.files.single;
    if(f.path==null||f.size>limiteBibliografia)throw const FormatException('Arquivo inacessível ou maior que 2 MB.');
    final arquivo=File(f.path!);
    if(await arquivo.length()>limiteBibliografia)throw const FormatException('Arquivo maior que 2 MB.');
    final dados=lerBibliografia(await arquivo.readAsBytes(),formato);
    if(!mounted)return;
    final importador=ImportadorBibliografia(ref.read(portabilidadeProvider));
    final previa=await importador.previa(dados.itens);
    if(!mounted)return;
    final selecionados=await Navigator.of(context).push<List<Objeto>>(MaterialPageRoute(
      builder:(_)=>PreviaBibliografia(entradas:previa,avisos:dados.avisos,arquivo:f.name)));
    if(selecionados==null||selecionados.isEmpty||!mounted)return;
    final r=await importador.importar(selecionados);
    if(mounted)setState(()=>resultado='Importação bibliográfica concluída.\n${r.novos} itens novos · ${r.ignorados} ignorados na conferência final.');
  });

  Future<void> _importar([String formato = 'JSON']) => _acao('Importando $formato', () async {
    final markdown=formato=='Markdown';
    final limite=markdown?limiteZip:limiteArquivoWeb;
    final escolha = await FilePicker.platform.pickFiles(type: FileType.custom,
      allowedExtensions: switch(formato){'Anki'=>['txt','tsv','csv'],'CSV de cartões'=>['csv'],'Markdown'=>['md','markdown','zip'],_=>['json']}, withData: false);
    if (escolha == null || !mounted) return;
    final f = escolha.files.single;
    if (f.size > limite || f.path == null) throw FormatException(markdown?'Arquivo inacessível ou maior que 128 MB.':'Arquivo inacessível ou maior que 5 MB.');
    final arquivo = File(f.path!);
    if (await arquivo.length() > limite) throw FormatException(markdown?'Arquivo maior que 128 MB.':'Arquivo maior que 5 MB.');
    final bytes = await arquivo.readAsBytes();
    final (:dados, :avisos) = switch (formato) {
      'Anki' => importarAnki(bytes),
      'CSV de cartões' => importarNotion(bytes),
      'Markdown' => importarAnotacoesMarkdown(bytes,f.name),
      _ => (dados: lerArquivoWeb(bytes), avisos: <String>[]),
    };
    if (!mounted) return;
    final repo = ref.read(portabilidadeProvider);
    final previa = await repo.importar(dados, previa: true,backup:markdown);
    if (!mounted) return;
    final nomesColecoes=(dados['colecoes'] as List? ?? []).map((c)=>c['nome'].toString()).toList();
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: Text(markdown?'Importar anotações Markdown':'Confirmar importação'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(f.name), const SizedBox(height: 12),
          if(markdown) ...[
            Text('${previa.anotacoes} anotações novas · ${previa.existentes} registros já existentes'),
            if(nomesColecoes.isNotEmpty) Text('Coleções sugeridas: ${nomesColecoes.take(8).join(', ')}${nomesColecoes.length>8?'…':''}'),
          ]else Text(previa.descricao),
          Text('${previa.colecoes} coleções · ${previa.consultas} consultas preservadas'),
          const SizedBox(height: 12),
          ...[...avisos, ...previa.avisos].map((a) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(a))),
          const Text('Os dados existentes não serão sobrescritos.'),
        ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Importar')),
      ]));
    if (ok != true || !mounted) return;
    final res = await repo.importar(dados,backup:markdown);
    if (mounted && formato == 'JSON') await ref.read(guiaProvider.notifier).definir(false);
    if (mounted) setState(() => resultado = 'Importação concluída.\n${res.descricao}');
  });

  Future<void> _definirLembrete(bool valor)async{
    try{
      await ref.read(preferenciaBackupProvider).definirLembrete(valor);
      if(mounted)ref.invalidate(estadoBackupProvider);
    }catch(_){if(mounted)setState(() { erro=true; resultado='Não foi possível salvar a preferência de lembrete.'; });}
  }
  Widget _cartaoBibliografia() => Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(
        crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text('Bibliografia',style:Theme.of(context).textTheme.titleMedium),
          const Text('Importe referências de Zotero, JabRef e outros gerenciadores. Selecione os itens na prévia.'),
          Wrap(spacing:8,children:[
            OutlinedButton.icon(onPressed:ocupado?null:()=>_importarBibliografia('BibTeX'),
              icon:const Icon(Icons.upload_file),label:const Text('Importar BibTeX')),
            OutlinedButton.icon(onPressed:ocupado?null:()=>_importarBibliografia('RIS'),
              icon:const Icon(Icons.upload_file),label:const Text('Importar RIS')),
            OutlinedButton.icon(onPressed:ocupado?null:_exportarBibliografia,
              icon:const Icon(Icons.download_outlined),label:const Text('Exportar BibTeX')),
          ]),
        ])));

  Widget _estadoOperacao() {
    final cores = Theme.of(context).colorScheme;
    if (ocupado) {
      return Semantics(liveRegion: true, child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('$operacao…'),
          const SizedBox(height: 8),
          const LinearProgressIndicator(),
        ]),
      ));
    }
    if (resultado == null) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Card(color: erro ? cores.errorContainer : cores.secondaryContainer,
        child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.only(top: 8, right: 8),
              child: Icon(erro ? Icons.error_outline : Icons.check_circle_outline,
                color: erro ? cores.onErrorContainer : cores.onSecondaryContainer)),
            Expanded(child: ConstrainedBox(constraints: const BoxConstraints(maxHeight: 144),
              child: SingleChildScrollView(child: Semantics(liveRegion: true,
                child: SelectableText(resultado!, style: TextStyle(
                  color: erro ? cores.onErrorContainer : cores.onSecondaryContainer)))))),
            IconButton(tooltip: 'Dispensar mensagem', icon: const Icon(Icons.close),
              onPressed: () => setState(() => resultado = null)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.somenteBibliografia
    ? Scaffold(
      appBar: AppBar(title: const Text('Importar bibliografia')),
      body: SafeArea(top: false, child: Column(children: [
        _estadoOperacao(),
        Expanded(child: ListView(padding: const EdgeInsets.all(20), children: [_cartaoBibliografia()])),
      ])))
    : Scaffold(
    appBar: AppBar(title: const Text('Importação e exportação')),
    body: SafeArea(top:false,child:Column(children: [
      _estadoOperacao(),
      Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(20,20,20,32), children: [
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Backup completo', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height:6),
          const Text('ZIP com todos os registros, anotações, agenda de revisão, coleções, metas, capas e preferência de aparência. Recomendado antes de trocar de aparelho.'),
          const SizedBox(height:8),
          ref.watch(estadoBackupProvider).when(
            loading:()=>const LinearProgressIndicator(),
            error:(_,_)=>const Text('Data de backup indisponível.'),
            data:(estado)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(estado.ultimo==null?'Nenhum backup ZIP registrado neste aparelho.':
                'Último backup ZIP: ${dataCivil(estado.ultimo!).split('-').reversed.join('/')}'),
              SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Lembrete semanal na tela inicial'),
                value:estado.lembrete,onChanged:ocupado?null:_definirLembrete),
            ])),
          const SizedBox(height:8),
          FilledButton.icon(onPressed:ocupado?null:_exportarZip,icon:const Icon(Icons.download_outlined),label:const Text('Criar backup ZIP')),
          OutlinedButton.icon(onPressed:ocupado?null:_restaurarZip,icon:const Icon(Icons.restore),label:const Text('Restaurar ZIP')),
          const SizedBox(height: 8),
          const Text('Guarde o ZIP fora do aparelho. O arquivo não é criptografado.'),
        ]))),
      const SizedBox(height: 8),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Intercâmbio JSON',style:Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          const Text('Para transferir registros entre o Coti·dia Web, desktop e mobile. Não inclui capas personalizadas; para isso use o ZIP.'),
          const SizedBox(height: 16),
          OutlinedButton.icon(onPressed: ocupado ? null : _exportar,
            icon: const Icon(Icons.download_outlined), label: const Text('Exportar JSON')),
          OutlinedButton.icon(onPressed: ocupado ? null : _importar,
            icon: const Icon(Icons.upload_file), label: const Text('Importar JSON')),
        ]))),
      const SizedBox(height: 16),
      Text('Outras integrações', style: Theme.of(context).textTheme.titleLarge),
      _cartaoBibliografia(),
      for (final (nome, desc, formato) in [
        ('Anki', 'Cartões em texto, sem histórico de revisão', 'Anki'),
        ('CSV de cartões', 'Colunas Frente e Verso, para planilhas e outros aplicativos', 'CSV de cartões'),
      ])
        Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(nome, style: Theme.of(context).textTheme.titleMedium),
            Text(desc, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              OutlinedButton.icon(onPressed: ocupado ? null : () => _importar(formato),
                icon: const Icon(Icons.upload_file, size: 18), label: const Text('Importar')),
              OutlinedButton.icon(onPressed: ocupado ? null : () => _exportarExterno(formato),
                icon: const Icon(Icons.download_outlined, size: 18), label: const Text('Exportar')),
            ]),
          ]))),
      Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Notion e Obsidian',style:Theme.of(context).textTheme.titleMedium),
          const Text('Anotações em Markdown. Importe um arquivo .md ou um ZIP com subpáginas; as pastas viram coleções.'),
          const SizedBox(height:8),
          Wrap(spacing:8,children:[
            OutlinedButton.icon(onPressed:ocupado?null:()=>_importar('Markdown'),
              icon:const Icon(Icons.upload_file,size:18),label:const Text('Importar Markdown/ZIP')),
            OutlinedButton.icon(onPressed:ocupado?null:()=>_exportarExterno('Markdown'),
              icon:const Icon(Icons.download_outlined,size:18),label:const Text('Exportar caderno')),
          ]),
        ]))),
      Card(child:ListTile(leading:const Icon(Icons.table_chart_outlined),title:const Text('Sessões CSV'),
        subtitle:const Text('Planilhas e análise de dados'),trailing:const Icon(Icons.download_outlined),onTap:ocupado?null:()=>_exportarExterno('Sessões CSV'))),
      Card(child:ListTile(leading:const Icon(Icons.calendar_month_outlined),title:const Text('Sessões iCalendar (.ics)'),
        subtitle:const Text('Calendários; sessões sem horário aparecem no dia inteiro'),trailing:const Icon(Icons.download_outlined),onTap:ocupado?null:()=>_exportarExterno('Calendário'))),
      const Divider(height: 32),
      const Text('Formato: academic-tracker, versão 1.'),
      const SizedBox(height: 8),
      const Text('Inclui biblioteca, registros, sessões, anotações, hábitos, cartões e agenda de revisão. Metadados, coleções e consultas importados da Web são preservados para reexportação. Dados sociais e cronômetro ativo não entram no arquivo.'),
      const SizedBox(height: 8),
      const Text('Não compartilhe dados pessoais sem necessidade.'),
    ])),
    ])));
}
