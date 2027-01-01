import 'regras_item.dart';

/// Apenas os identificadores relevantes aparecem no formulário principal.
bool mostraIsbn(TipoItem tipo) => tipo == TipoItem.livro || tipo == TipoItem.capitulo;
bool mostraDoi(TipoItem tipo) => [TipoItem.artigo, TipoItem.capitulo, TipoItem.tese].contains(tipo);

String medidaSugerida(TipoItem tipo) => switch (tipo) {
  TipoItem.livro || TipoItem.artigo || TipoItem.capitulo || TipoItem.tese => 'paginas',
  TipoItem.curso => 'aulas',
  TipoItem.video || TipoItem.podcast || TipoItem.palestra => 'minutos',
  _ => '',
};

String rotuloTotal(String medida) => switch (medida) {
  'paginas' => 'Total de páginas',
  'capitulos' => 'Total de capítulos',
  'aulas' => 'Total de aulas',
  'minutos' => 'Duração (minutos)',
  'secoes' => 'Total de seções',
  _ => 'Total',
};
