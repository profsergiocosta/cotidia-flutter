// Mantém a API Material do SDK durante a migração para material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../features/biblioteca/regras_item.dart';

const cotidiaAzul = Color(0xFF1464B9);
const cotidiaTurquesa = Color(0xFF008A9A);
const cotidiaVerde = Color(0xFF267542);

ThemeData temaCotidia(Brightness brightness) {
  final escuro = brightness == Brightness.dark;
  final esquema = ColorScheme.fromSeed(
    seedColor: cotidiaAzul, brightness: brightness,
    primary: escuro ? const Color(0xFFAACBFF) : cotidiaAzul,
    secondary: escuro ? const Color(0xFF73D8DE) : cotidiaTurquesa,
    onPrimary: escuro ? const Color(0xFF102C4B) : Colors.white,
    surface: escuro ? const Color(0xFF19232E) : Colors.white,
    onSurface: escuro ? const Color(0xFFF1F5F9) : const Color(0xFF16222C),
    onSurfaceVariant: escuro ? const Color(0xFFC3D0DE) : const Color(0xFF43525E),
    outline: escuro ? const Color(0xFF8B9CAB) : const Color(0xFF667987),
    outlineVariant: escuro ? const Color(0xFF445566) : const Color(0xFFD2DAE0),
    secondaryContainer: escuro ? const Color(0xFF233B51) : const Color(0xFFDBEAFE),
    onSecondaryContainer: escuro ? const Color(0xFFE3F0FF) : const Color(0xFF174F91),
  );
  final base = ThemeData(useMaterial3: true, colorScheme: esquema, brightness: brightness);
  return base.copyWith(
    scaffoldBackgroundColor: escuro ? const Color(0xFF101820) : const Color(0xFFF3F6F8),
    textTheme: base.textTheme.copyWith(
      headlineMedium: base.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700, fontSize: 26, height: 1.18),
      headlineSmall: base.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, fontSize: 22),
      titleLarge: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, fontSize: 19),
      titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600, fontSize: 16),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.35),
      labelLarge: base.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarThemeData(backgroundColor: esquema.surface, foregroundColor: esquema.onSurface,
      elevation: 0, scrolledUnderElevation: 0, centerTitle: false, titleSpacing: 16),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: esquema.surface, elevation: 0,
      height: 68, indicatorColor: esquema.secondaryContainer,
      labelTextStyle: WidgetStatePropertyAll(base.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600))),
    cardTheme: CardThemeData(color: esquema.surface, elevation: 0, margin: const EdgeInsets.symmetric(vertical: 3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: esquema.outlineVariant))),
    inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: esquema.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: esquema.outlineVariant)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14)),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
      minimumSize: const Size(48, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)))),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
      minimumSize: const Size(48, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)))),
    floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: esquema.primary,
      foregroundColor: esquema.onPrimary, elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: esquema.secondary, linearTrackColor: esquema.outlineVariant, linearMinHeight: 5),
  );
}

/// O estado desabilitado não pode parecer um botão ativo.
ButtonStyle estiloInicioRapido(BuildContext context) {
  final c = Theme.of(context).colorScheme;
  return IconButton.styleFrom(backgroundColor: c.primary, foregroundColor: c.onPrimary,
    disabledBackgroundColor: c.onSurface.withValues(alpha: .10),
    disabledForegroundColor: c.onSurface.withValues(alpha: .38));
}

/// Marca geométrica inspirada na identidade do próprio Cotidia Web.
class MarcaCotidia extends StatelessWidget {
  const MarcaCotidia({super.key, this.somenteSimbolo = false});
  final bool somenteSimbolo;
  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final simbolo = SizedBox(width: 29, height: 29, child: Column(
      children: List.generate(3, (linha) => Expanded(child: Row(
        children: List.generate(3, (coluna) => Expanded(child: Container(
          margin: const EdgeInsets.all(0.8),
          decoration: BoxDecoration(color: const [
            Color(0xFF1464B9), Color(0xFF69A7D7), Color(0xFF00A3B4),
            Color(0xFF008A9A), Color(0xFF82C8D0), Color(0xFF50A65E),
            Color(0xFF62AA69), Color(0xFF1464B9), Color(0xFF267542),
          ][linha * 3 + coluna], borderRadius: BorderRadius.circular(2)),
        ))),
      ))),
    ));
    if (somenteSimbolo) return ExcludeSemantics(child: simbolo);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      ExcludeSemantics(child: simbolo), const SizedBox(width: 10),
      Text('Cotidia', style: TextStyle(color: esquema.primary, fontSize: 22, fontWeight: FontWeight.w800,
        letterSpacing: -0.5)),
    ]);
  }
}

/// Representação por tipo, sem inventar uma capa bibliográfica.
class CapaItem extends StatelessWidget {
  const CapaItem({super.key, required this.tipo, this.largura = 44});
  final String tipo;
  final double largura;
  @override
  Widget build(BuildContext context) {
    final (cor, icone) = switch (TipoItem.values.byName(tipo)) {
      TipoItem.livro => (const Color(0xFF174E81), Icons.menu_book_outlined),
      TipoItem.artigo || TipoItem.capitulo || TipoItem.tese => (const Color(0xFF3D5367), Icons.description_outlined),
      TipoItem.pratica => (const Color(0xFF267542), Icons.repeat),
      TipoItem.curso => (const Color(0xFF157C8B), Icons.school_outlined),
      TipoItem.video || TipoItem.palestra => (const Color(0xFF7A557B), Icons.play_circle_outline),
      TipoItem.podcast => (const Color(0xFF925F34), Icons.headphones_outlined),
      _ => (const Color(0xFF536A7D), Icons.bookmark_outline),
    };
    return ExcludeSemantics(child: Container(
      width: largura, height: largura * 1.28,
      decoration: BoxDecoration(color: cor, borderRadius: BorderRadius.circular(5)),
      child: Row(children: [
        Container(width: 4, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18),
          borderRadius: const BorderRadius.horizontal(left: Radius.circular(5)))),
        Expanded(child: Icon(icone, color: Colors.white, size: largura * 0.46)),
      ]),
    ));
  }
}

class EstadoVazio extends StatelessWidget {
  const EstadoVazio({super.key, required this.icone, required this.titulo,
    required this.mensagem, this.acao});
  final IconData icone;
  final String titulo, mensagem;
  final Widget? acao;
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(20),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(icone, size: 32, color: Theme.of(context).colorScheme.primary),
      const SizedBox(height: 8),
      Text(titulo, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 6),
      Text(mensagem, textAlign: TextAlign.center),
      if (acao != null) ...[const SizedBox(height: 12), acao!],
    ])));
}
