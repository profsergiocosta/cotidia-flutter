import 'dart:io';
import 'package:file_picker/file_picker.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../core/ui/capas_locais.dart';
import '../../core/ui/identidade.dart';

Future<void> abrirEditorCapa(BuildContext context, {required String id, required String tipo, required String titulo}) =>
  showModalBottomSheet<void>(context: context, useSafeArea: true, isScrollControlled: true, showDragHandle: true,
    builder: (_) => _EditorCapa(id: id, tipo: tipo, titulo: titulo));

class _EditorCapa extends StatefulWidget {
  const _EditorCapa({required this.id, required this.tipo, required this.titulo});
  final String id, tipo, titulo;
  @override
  State<_EditorCapa> createState() => _EditorCapaState();
}

class _EditorCapaState extends State<_EditorCapa> {
  final capas = CapasLocais.instancia;
  bool ocupado = false;
  String? erro;

  Future<void> _acao(Future<void> Function() acao) async {
    setState(() { ocupado = true; erro = null; });
    try {
      await acao();
    } catch (e) {
      if (mounted) {
        setState(() => erro = e is FormatException
          ? e.message : 'Não foi possível usar a imagem. A capa anterior foi mantida.');
      }
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  Future<void> _escolher() => _acao(() async {
    final escolha = await FilePicker.platform.pickFiles(type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'], withData: false);
    if (escolha == null) return;
    final f = escolha.files.single;
    if (f.path == null || f.size > CapasLocais.maxBytes) {
      throw const FormatException('Selecione uma imagem de até 12 MB.');
    }
    final arquivo = File(f.path!);
    if (await arquivo.length() > CapasLocais.maxBytes) {
      throw const FormatException('Selecione uma imagem de até 12 MB.');
    }
    await capas.salvar(widget.id, await arquivo.readAsBytes());
  });

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), child: Column(
      mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Capa do item', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 16),
        Center(child: CapaItem(tipo: widget.tipo, titulo: widget.titulo, id: widget.id, largura: 108)),
        const SizedBox(height: 12),
        Text(widget.titulo, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 8),
        const Text('A imagem fica neste aparelho. O backup completo ZIP inclui as capas; o JSON não.', textAlign: TextAlign.center),
        const SizedBox(height: 14),
        FilledButton.icon(onPressed: ocupado ? null : _escolher,
          icon: const Icon(Icons.photo_library_outlined), label: const Text('Escolher imagem')),
        TextButton(onPressed: ocupado ? null : () => _acao(() => capas.remover(widget.id)),
          child: const Text('Usar capa simbólica')),
        if (ocupado) const LinearProgressIndicator(),
        if (erro != null) Text(erro!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        TextButton(onPressed: ocupado ? null : () => Navigator.pop(context), child: const Text('Concluir')),
      ]));
}
