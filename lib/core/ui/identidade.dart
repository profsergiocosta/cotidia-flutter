// Mantém a API Material do SDK durante a migração para material_ui.
import 'dart:typed_data';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'capas_locais.dart';
import '../../features/biblioteca/regras_item.dart';

const cotidiaAzul = Color(0xFF1464B9);
const cotidiaTurquesa = Color(0xFF008A9A);
const cotidiaVerde = Color(0xFF267542);

/// Sistema visual Cotidia: superfícies frias, acentos da marca e hierarquia
/// tipográfica compacta. Todos os componentes usam os mesmos tokens.
ThemeData temaCotidia(Brightness brightness) {
  final escuro = brightness == Brightness.dark;
  final esquema = ColorScheme.fromSeed(
    seedColor: cotidiaAzul, brightness: brightness,
    primary: escuro ? const Color(0xFF9CC4FF) : cotidiaAzul,
    onPrimary: escuro ? const Color(0xFF0D2948) : Colors.white,
    primaryContainer: escuro ? const Color(0xFF213B59) : const Color(0xFFE5EFFC),
    onPrimaryContainer: escuro ? const Color(0xFFE3F0FF) : const Color(0xFF174F91),
    secondary: escuro ? const Color(0xFF6BD6D7) : const Color(0xFF006E7C),
    onSecondary: escuro ? const Color(0xFF0C3738) : Colors.white,
    secondaryContainer: escuro ? const Color(0xFF1B3940) : const Color(0xFFE1F3F3),
    onSecondaryContainer: escuro ? const Color(0xFFC8F3F2) : const Color(0xFF17585B),
    surface: escuro ? const Color(0xFF162230) : Colors.white,
    onSurface: escuro ? const Color(0xFFEDF3FA) : const Color(0xFF172632),
    onSurfaceVariant: escuro ? const Color(0xFFADBDCD) : const Color(0xFF526373),
    surfaceContainerLowest: escuro ? const Color(0xFF0C1520) : const Color(0xFFF4F7FA),
    surfaceContainerLow: escuro ? const Color(0xFF121E2B) : const Color(0xFFF0F4F8),
    surfaceContainer: escuro ? const Color(0xFF1A2938) : const Color(0xFFEEF3F7),
    surfaceContainerHigh: escuro ? const Color(0xFF213242) : const Color(0xFFE7EDF3),
    surfaceContainerHighest: escuro ? const Color(0xFF283B4C) : const Color(0xFFDFE7EE),
    outline: escuro ? const Color(0xFF8498AB) : const Color(0xFF687B8C),
    outlineVariant: escuro ? const Color(0xFF314354) : const Color(0xFFDCE4EB),
    surfaceTint: Colors.transparent,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: esquema, brightness: brightness);
  final texto = base.textTheme.copyWith(
    displayLarge: base.textTheme.displayLarge?.copyWith(fontWeight: FontWeight.w700, fontSize: 56, letterSpacing: -1.5),
    headlineMedium: base.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700, fontSize: 27, height: 1.16, letterSpacing: -0.6),
    headlineSmall: base.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, fontSize: 23, height: 1.24, letterSpacing: -0.4),
    titleLarge: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, fontSize: 19, height: 1.25, letterSpacing: -0.25),
    titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600, fontSize: 15, height: 1.3, letterSpacing: 0),
    titleSmall: base.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600, fontSize: 14, height: 1.3, letterSpacing: 0),
    bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 15, height: 1.45, letterSpacing: 0),
    bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 14, height: 1.42, letterSpacing: 0),
    bodySmall: base.textTheme.bodySmall?.copyWith(fontSize: 13, height: 1.4, letterSpacing: 0, color: esquema.onSurfaceVariant),
    labelLarge: base.textTheme.labelLarge?.copyWith(fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0),
    labelMedium: base.textTheme.labelMedium?.copyWith(fontSize: 12, fontWeight: FontWeight.w500, letterSpacing: 0, color: esquema.onSurfaceVariant),
    labelSmall: base.textTheme.labelSmall?.copyWith(fontSize: 12, letterSpacing: 0, color: esquema.onSurfaceVariant),
  );
  final forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  return base.copyWith(
    scaffoldBackgroundColor: esquema.surfaceContainerLowest,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    textTheme: texto,
    appBarTheme: AppBarThemeData(backgroundColor: esquema.surfaceContainerLowest,
      foregroundColor: esquema.onSurface, elevation: 0, scrolledUnderElevation: 0,
      toolbarHeight: 58, centerTitle: false, titleSpacing: 16, titleTextStyle: texto.titleLarge?.copyWith(color: esquema.onSurface)),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: esquema.surface,
      elevation: 0, height: 72, indicatorColor: esquema.primaryContainer,
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(size: 23,
        color: states.contains(WidgetState.selected) ? esquema.primary : esquema.onSurfaceVariant)),
      labelTextStyle: WidgetStateProperty.resolveWith((states) => texto.labelMedium?.copyWith(
        color: states.contains(WidgetState.selected) ? esquema.primary : esquema.onSurfaceVariant,
        fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500))),
    cardTheme: CardThemeData(color: esquema.surface, surfaceTintColor: Colors.transparent,
      elevation: 0, margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: esquema.outlineVariant, width: .7))),
    listTileTheme: ListTileThemeData(contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      titleTextStyle: texto.titleMedium?.copyWith(color: esquema.onSurface),
      subtitleTextStyle: texto.bodySmall, iconColor: esquema.onSurfaceVariant),
    dividerTheme: DividerThemeData(color: esquema.outlineVariant, thickness: .7),
    inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: esquema.surface,
      isDense: true, hintStyle: texto.bodyMedium?.copyWith(color: esquema.onSurfaceVariant),
      labelStyle: texto.bodyMedium?.copyWith(color: esquema.onSurfaceVariant),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: esquema.outline, width: 1)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: esquema.primary, width: 2)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
    chipTheme: ChipThemeData(backgroundColor: esquema.surfaceContainerLow,
      selectedColor: escuro ? const Color(0xFF315576) : const Color(0xFFC7DFFF),
      labelStyle: texto.labelLarge?.copyWith(color: esquema.onSurface),
      checkmarkColor: esquema.primary,
      side: WidgetStateBorderSide.resolveWith((states) => BorderSide(
        color: states.contains(WidgetState.selected) ? esquema.primary : esquema.outline,
        width: states.contains(WidgetState.selected) ? 1.5 : 1)),
      shape: const StadiumBorder(), showCheckmark: true, padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3)),
    tabBarTheme: TabBarThemeData(labelColor: esquema.primary, unselectedLabelColor: esquema.onSurfaceVariant,
      labelStyle: texto.titleMedium, dividerColor: esquema.outlineVariant,
      indicatorColor: esquema.primary, indicatorSize: TabBarIndicatorSize.tab),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
      minimumSize: const Size(48, 48), shape: forma, textStyle: texto.labelLarge)),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
      foregroundColor: esquema.primary, side: BorderSide(color: esquema.outline),
      minimumSize: const Size(48, 48), shape: forma, textStyle: texto.labelLarge)),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(
      minimumSize: const Size(48, 48), textStyle: texto.labelLarge)),
    iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(
      minimumSize: const Size(48, 48))),
    popupMenuTheme: PopupMenuThemeData(color: esquema.surface, surfaceTintColor: Colors.transparent,
      shape: forma, textStyle: texto.bodyMedium),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: esquema.surface, modalBackgroundColor: esquema.surface,
      surfaceTintColor: Colors.transparent, shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)))),
    floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: esquema.primary,
      foregroundColor: esquema.onPrimary, elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: esquema.secondary, linearTrackColor: esquema.surfaceContainerHighest,
      linearMinHeight: 5, borderRadius: BorderRadius.circular(8)),
  );
}

Color corEstadoCotidia(BuildContext context, StatusItem estado) {
  final escuro = Theme.of(context).brightness == Brightness.dark;
  return switch(estado) {
    StatusItem.queroEstudar => escuro ? const Color(0xFFADBDCD) : const Color(0xFF526373),
    StatusItem.estudando => Theme.of(context).colorScheme.primary,
    StatusItem.pausado => escuro ? const Color(0xFFF3C685) : const Color(0xFF8B571B),
    StatusItem.concluido => escuro ? const Color(0xFF95D5A6) : cotidiaVerde,
  };
}

class SeloCotidia extends StatelessWidget {
  const SeloCotidia({super.key, required this.texto, this.cor, this.icone});
  final String texto;
  final Color? cor;
  final IconData? icone;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final c = cor ?? t.colorScheme.onSurfaceVariant;
    return Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(color: c.withValues(alpha: .10), borderRadius: BorderRadius.circular(8)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icone != null) ...[Icon(icone, size: 13, color: c), const SizedBox(width: 4)],
        Flexible(child: Text(texto, style: t.textTheme.labelMedium?.copyWith(color: c, fontWeight: FontWeight.w600))),
      ]));
  }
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
    final simbolo = SizedBox(width: 26, height: 26, child: Column(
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
      Text('Cotidia', style: TextStyle(color: esquema.primary, fontSize: 21, fontWeight: FontWeight.w700,
        letterSpacing: -0.5)),
    ]);
  }
}

/// Representação por tipo, sem inventar uma capa bibliográfica.
class CapaItem extends StatefulWidget {
  const CapaItem({super.key, required this.tipo, this.largura = 44, this.titulo = '', this.id});
  final String? id;
  final String tipo, titulo;
  final double largura;
  @override
  State<CapaItem> createState() => _CapaItemState();
}

class _CapaItemState extends State<CapaItem> {
  Future<Uint8List?>? imagem;
  @override
  void initState() {
    super.initState();
    CapasLocais.instancia.alteracoes.addListener(_atualizar);
    _ler();
  }
  void _ler() {
    final id = widget.id;
    imagem = id == null ? null : CapasLocais.instancia.ler(id);
  }
  void _atualizar() { if (mounted) setState(_ler); }
  @override
  void didUpdateWidget(covariant CapaItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) _ler();
  }
  @override
  void dispose() {
    CapasLocais.instancia.alteracoes.removeListener(_atualizar);
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final simbolo = _CapaSimbolica(tipo: widget.tipo, titulo: widget.titulo, largura: widget.largura);
    if (imagem == null) return simbolo;
    return FutureBuilder<Uint8List?>(key: ValueKey(widget.id), future: imagem, builder: (context, snapshot) {
      final bytes = snapshot.data;
      if (bytes == null) return simbolo;
      return ExcludeSemantics(child: ClipRRect(borderRadius: BorderRadius.circular(6),
        child: Image.memory(bytes, width: widget.largura, height: widget.largura * 1.28,
          fit: BoxFit.contain, errorBuilder: (_, _, _) => simbolo)));
    });
  }
}

class _CapaSimbolica extends StatelessWidget {
  const _CapaSimbolica({required this.tipo, required this.largura, required this.titulo});
  final String tipo, titulo;
  final double largura;
  @override
  Widget build(BuildContext context) {
    final (corBase, icone) = switch (TipoItem.values.byName(tipo)) {
      TipoItem.livro => (const Color(0xFF174E81), Icons.menu_book_outlined),
      TipoItem.artigo || TipoItem.capitulo || TipoItem.tese => (const Color(0xFF3D5367), Icons.description_outlined),
      TipoItem.pratica => (const Color(0xFF267542), Icons.repeat),
      TipoItem.curso => (const Color(0xFF157C8B), Icons.school_outlined),
      TipoItem.video || TipoItem.palestra => (const Color(0xFF7A557B), Icons.play_circle_outline),
      TipoItem.podcast => (const Color(0xFF925F34), Icons.headphones_outlined),
      _ => (const Color(0xFF536A7D), Icons.bookmark_outline),
    };
    final variante = titulo.codeUnits.fold<int>(0, (n, c) => (n + c) % 4);
    final cor = tipo == 'livro' && titulo.isNotEmpty
      ? const [Color(0xFF174E81), Color(0xFF315E55), Color(0xFF685036), Color(0xFF5F456B)][variante]
      : corBase;
    return ExcludeSemantics(child: Container(
      width: largura, height: largura * 1.28,
      decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color.lerp(cor, Colors.white, .10)!, cor, Color.lerp(cor, Colors.black, .16)!]),
        borderRadius: BorderRadius.circular(6)),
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
