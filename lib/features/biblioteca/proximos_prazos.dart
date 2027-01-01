// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/ui/identidade.dart';
import '../../core/database/app_database.dart';
import '../colecoes/colecoes_repository.dart';

class PrazoLocal {
  const PrazoLocal(this.titulo, this.data, {this.itemId, this.colecaoId});
  final String titulo;
  final DateTime data;
  final String? itemId, colecaoId;
  int dias(DateTime hoje) => DateTime.utc(data.year, data.month, data.day)
    .difference(DateTime.utc(hoje.year, hoje.month, hoje.day)).inDays;
}

List<PrazoLocal> listarPrazos(List<ItemLocal> itens, List<ColecaoLocal> colecoes) {
  final ativos = {for (final i in itens) if (!i.arquivado) i.id: i};
  final resultado = <PrazoLocal>[];
  for (final i in ativos.values) {
    final data = DateTime.tryParse(i.terminarAte ?? '');
    if (data != null && i.status != 'concluido') resultado.add(PrazoLocal(i.titulo, data, itemId: i.id));
  }
  for (final c in colecoes) {
    for (final s in c.secoes) {
      final data = DateTime.tryParse(s.ate ?? '');
      if (data == null) continue;
      final materiais = c.entradas.where((e) => e.secao == s.nome)
        .map((e) => ativos[e.itemId]).whereType<ItemLocal>().where((i) => i.tipo != 'pratica').toList();
      if (materiais.isNotEmpty && materiais.every((i) => i.status == 'concluido')) continue;
      resultado.add(PrazoLocal('${c.nome} · ${s.nome}', data, colecaoId: c.id));
    }
  }
  resultado.sort((a, b) {
    final ordem = a.data.compareTo(b.data);
    return ordem == 0 ? a.titulo.compareTo(b.titulo) : ordem;
  });
  return resultado;
}

enum FiltroPrazo {
  todos('Todos'),
  vencidos('Vencidos'),
  hoje('Hoje'),
  proximos('Próximos 7 dias'),
  mensal('Próximos 30 dias'),
  trimestre('Próximos 90 dias'),
  futuros('Mais adiante');

  const FiltroPrazo(this.rotulo);
  final String rotulo;

  bool aceita(PrazoLocal prazo, DateTime data) {
    final dias = prazo.dias(data);
    return switch (this) {
      FiltroPrazo.todos => true,
      FiltroPrazo.vencidos => dias < 0,
      FiltroPrazo.hoje => dias == 0,
      FiltroPrazo.proximos => dias >= 0 && dias <= 7,
      FiltroPrazo.mensal => dias >= 0 && dias <= 30,
      FiltroPrazo.trimestre => dias >= 0 && dias <= 90,
      FiltroPrazo.futuros => dias > 7,
    };
  }
}

class _LinhaPrazo extends StatelessWidget {
  const _LinhaPrazo({required this.prazo, required this.hoje,
    required this.onItem, required this.onColecao});
  final PrazoLocal prazo;
  final DateTime hoje;
  final ValueChanged<String> onItem, onColecao;

  @override
  Widget build(BuildContext context) {
    final dias = prazo.dias(hoje);
    final tema = Theme.of(context);
    final cor = dias < 0 ? tema.colorScheme.error : dias <= 7
      ? (tema.brightness == Brightness.dark ? const Color(0xFFF3C685) : const Color(0xFF8B571B))
      : tema.colorScheme.primary;
    final rotulo = dias < 0 ? 'Vencido há ${-dias} ${dias == -1 ? 'dia' : 'dias'}'
      : dias == 0 ? 'Hoje' : dias == 1 ? 'Amanhã' : 'Em $dias dias';
    final data = '${prazo.data.day.toString().padLeft(2, '0')}/${prazo.data.month.toString().padLeft(2, '0')}/${prazo.data.year}';
    return ListTile(
      leading: Icon(prazo.itemId != null ? Icons.event_outlined : Icons.folder_outlined, color: cor),
      title: Text(prazo.titulo, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Wrap(spacing: 8, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(data, style: tema.textTheme.bodySmall),
          Text(rotulo, style: tema.textTheme.bodySmall?.copyWith(color: cor, fontWeight: FontWeight.w700)),
        ]),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        if (prazo.itemId != null) {
          onItem(prazo.itemId!);
        } else {
          onColecao(prazo.colecaoId!);
        }
      },
    );
  }
}

class ProximosPrazos extends StatelessWidget {
  const ProximosPrazos({super.key, required this.prazos, required this.hoje,
    required this.onItem, required this.onColecao});
  final List<PrazoLocal> prazos;
  final DateTime hoje;
  final ValueChanged<String> onItem, onColecao;

  @override
  Widget build(BuildContext context) {
    if (prazos.isEmpty) return const SizedBox.shrink();
    final vencidos = prazos.where((p) => p.dias(hoje) < 0).length;
    final semana = prazos.where((p) => p.dias(hoje) >= 0 && p.dias(hoje) <= 7).toList();
    void abrir(FiltroPrazo filtro) => Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TodosPrazosScreen(onItem: onItem, onColecao: onColecao, filtroInicial: filtro)));
    return Padding(padding: const EdgeInsets.only(bottom: 16), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text('Próximos prazos', style: Theme.of(context).textTheme.titleLarge),
          TextButton(onPressed: () => abrir(FiltroPrazo.todos),
            child: Text('Ver todos (${prazos.length})')),
        ]),
        if (vencidos > 0) TextButton.icon(onPressed: () => abrir(FiltroPrazo.vencidos),
          icon: const Icon(Icons.event_busy_outlined),
          label: Text('$vencidos ${vencidos == 1 ? 'prazo vencido' : 'prazos vencidos'}')),
        Card(child: Column(children: [
          if (semana.isEmpty) const Padding(padding: EdgeInsets.all(16),
            child: Text('Nenhum prazo nos próximos 7 dias.')),
          for (final (n, p) in semana.take(3).indexed) ...[
            if (n > 0) const Divider(height: 1, indent: 52, endIndent: 12),
            _LinhaPrazo(prazo: p, hoje: hoje, onItem: onItem, onColecao: onColecao),
          ],
          if (semana.length > 3) TextButton(onPressed: () => abrir(FiltroPrazo.proximos),
            child: Text('Ver mais ${semana.length - 3} desta semana')),
        ])),
      ]));
  }
}

/// Consulta os mesmos dados locais em tempo real, inclusive após editar um item.
class TodosPrazosScreen extends ConsumerStatefulWidget {
  const TodosPrazosScreen({super.key, required this.onItem, required this.onColecao, this.filtroInicial = FiltroPrazo.todos});
  final ValueChanged<String> onItem, onColecao;
  final FiltroPrazo filtroInicial;

  @override
  ConsumerState<TodosPrazosScreen> createState() => _TodosPrazosScreenState();
}

class _TodosPrazosScreenState extends ConsumerState<TodosPrazosScreen> {
  late FiltroPrazo filtro = widget.filtroInicial;

  @override
  Widget build(BuildContext context) {
    final itens = ref.watch(itensProvider(false));
    final colecoes = ref.watch(colecoesProvider);
    final hoje = ref.watch(diaAtualProvider).value ?? DateTime.now();
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Todos os prazos')),
      body: SafeArea(top: false, child: itens.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text('Não foi possível carregar os itens.')),
        data: (lista) => colecoes.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const Center(child: Text('Não foi possível carregar as coleções.')),
          data: (cs) {
            final prazos = listarPrazos(lista, cs);
            final filtrados = prazos.where((p) => filtro.aceita(p, hoje)).toList();
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), child: Wrap(
                spacing: 8, runSpacing: 4, children: [
                  for (final f in FiltroPrazo.values.where((f) => f != FiltroPrazo.futuros)) ChoiceChip(
                    label: Text(f.rotulo),
                    selected: filtro == f,
                    showCheckmark: true,
                    selectedColor: esquema.primary,
                    checkmarkColor: esquema.onPrimary,
                    labelStyle: tema.textTheme.labelLarge?.copyWith(
                      color: filtro == f ? esquema.onPrimary : esquema.onSurface),
                    onSelected: (_) => setState(() => filtro = f),
                  ),
                ])),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Text('${filtrados.length} ${filtrados.length == 1 ? 'prazo' : 'prazos'}',
                  style: tema.textTheme.bodySmall)),
              Expanded(child: filtrados.isEmpty
                ? ListView(padding: const EdgeInsets.all(16), children: [
                    EstadoVazio(icone: Icons.event_available_outlined,
                      titulo: 'Nenhum prazo', mensagem: prazos.isEmpty
                        ? 'Você não tem prazos pendentes.'
                        : 'Não há prazos neste período.'),
                  ])
                : ListView.builder(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: filtrados.length, itemBuilder: (_, i) => Card(
                      child: _LinhaPrazo(prazo: filtrados[i], hoje: hoje,
                        onItem: widget.onItem, onColecao: widget.onColecao)))),
            ]);
          },
        ),
      )),
    );
  }
}
