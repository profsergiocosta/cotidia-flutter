// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'regras_item.dart';

String? isbnDaCamera(String? raw) {
  if (raw == null || !(raw.startsWith('978') || raw.startsWith('979')) ||
      raw.length != 13) {
    return null;
  }
  try { return normalizarIsbn(raw); } on FormatException { return null; }
}

class LeitorIsbn extends StatefulWidget {
  const LeitorIsbn({super.key});
  @override
  State<LeitorIsbn> createState() => _LeitorIsbnState();
}

class _LeitorIsbnState extends State<LeitorIsbn> {
  final scanner = MobileScannerController(formats: [BarcodeFormat.ean13]);
  bool lido = false;
  @override
  void dispose() {
    scanner.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ler ISBN')),
    body: SafeArea(child: Column(children: [
      const Padding(padding: EdgeInsets.all(16),
        child: Text('Aponte para o código de barras do livro (ISBN-13). A leitura é local.')),
      Expanded(child: MobileScanner(controller: scanner, onDetect: (capture) {
        if (lido || !mounted) return;
        for (final code in capture.barcodes) {
          final isbn = isbnDaCamera(code.rawValue);
          if (isbn != null) {
            lido = true;
            Navigator.pop(context, isbn);
            return;
          }
        }
      })),
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Digitar ISBN')),
    ])),
  );
}
