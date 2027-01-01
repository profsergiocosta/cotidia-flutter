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

String rotuloTituloItem(TipoItem tipo) => switch (tipo) {
  TipoItem.pratica => 'Nome da prática',
  TipoItem.curso => 'Nome do curso',
  TipoItem.repositorio => 'Nome do repositório',
  _ => 'Título',
};

String rotuloDetalhesItem(TipoItem tipo) => switch (tipo) {
  TipoItem.pratica => 'Detalhes opcionais',
  TipoItem.curso => 'Dados do curso',
  TipoItem.video => 'Dados do vídeo',
  TipoItem.podcast => 'Dados do podcast',
  TipoItem.palestra => 'Dados da palestra',
  TipoItem.documentacao => 'Dados da documentação',
  TipoItem.repositorio => 'Dados do repositório',
  TipoItem.outro => 'Detalhes opcionais',
  _ => 'Dados bibliográficos',
};

String rotuloLinkItem(TipoItem tipo) => switch (tipo) {
  TipoItem.pratica => 'Link da prática (opcional)',
  TipoItem.curso => 'Link do curso (opcional)',
  TipoItem.video => 'Link do vídeo (opcional)',
  TipoItem.podcast => 'Link do podcast (opcional)',
  TipoItem.repositorio => 'Link do repositório (opcional)',
  _ => 'URL (opcional)',
};
