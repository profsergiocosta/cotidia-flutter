// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const canalLinksCotidia = MethodChannel('cotidia/links');

/// Somente URLs de navegação comuns. Não aceita intents, arquivos ou scripts.
Uri? urlDeEstudo(String? texto) {
  if (texto == null || texto.trim().isEmpty) return null;
  final uri = Uri.tryParse(texto.trim());
  if (uri == null || !['http','https'].contains(uri.scheme) ||
      !uri.hasAuthority || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
    return null;
  }
  return uri;
}

Future<void> abrirUrlDeEstudo(Uri uri) async {
  if (urlDeEstudo(uri.toString()) == null) {
    throw const FormatException('Endereço inválido. Use um link HTTP ou HTTPS.');
  }
  await canalLinksCotidia.invokeMethod<void>('open', uri.toString());
}

Future<void> abrirLinkItem(BuildContext context, Uri uri) async {
  try {
    await abrirUrlDeEstudo(uri);
  } on PlatformException {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Não foi possível abrir o link. Confira o endereço ou instale um navegador.')));
    }
  } on MissingPluginException {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('A abertura externa de links não está disponível nesta plataforma.')));
    }
  } on FormatException catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}

class AbrirLinkItem extends StatelessWidget {
  const AbrirLinkItem({super.key, required this.url, this.compacto = false});
  final String? url;
  final bool compacto;
  @override
  Widget build(BuildContext context) {
    final uri = urlDeEstudo(url);
    if (uri == null) return const SizedBox.shrink();
    if (compacto) {
      return IconButton(tooltip: 'Abrir ${uri.host}',
        color: Theme.of(context).colorScheme.onSecondaryContainer,
        onPressed: () => abrirLinkItem(context, uri), icon: const Icon(Icons.open_in_new));
    }
    return OutlinedButton.icon(
      onPressed: () => abrirLinkItem(context, uri),
      icon: const Icon(Icons.open_in_new),
      label: Text('Abrir ${uri.host}', maxLines: 2, overflow: TextOverflow.ellipsis),
    );
  }
}
