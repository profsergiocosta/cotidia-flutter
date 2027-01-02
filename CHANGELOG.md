# Histórico de versões

## 1.2.0 — candidata à release (não publicada)

- Build 38: tela Sobre e licenças consultam a versão real do pacote Android, incluindo o número da build; elimina o texto fixo desatualizado. Sem mudança de dados ou assinatura.

- UX mobile e tablet: navegação lateral em telas largas, Início em duas colunas conforme o espaço disponível, biblioteca com lista/estante e detalhes em dois painéis, quatro colunas de anotações em telas amplas e largura confortável dos editores. Em telas estreitas, a navegação e os fluxos continuam compactos. Sem migração de dados.
- Distribuição: APK Dev otimizado em modo release, assinatura permanente e identificador isolado; preparação de APK/AAB oficiais, versionCode 37 (substituído pelo 38), e automação das capturas mobile/tablet. Validação física ainda necessária.

- Início: prazos de hoje e dos próximos sete dias, até três registros; vencidos em um resumo com acesso direto à lista. Consulta por hoje, 7, 30 e 90 dias ou todos os prazos, sem mostrar datas distantes na tela inicial.
- Anotações: fixadas e recentes em destaque, grade ou lista, busca e filtros por coleção, item de origem e tópico; agrupamento por tópico continua opcional. Grade adaptativa com prévias e datas de atualização.
- Compartilhamento Android para itens: reconhecimento local de ISBN válido, DOI e link DOI, além de títulos/texto e links comuns. Identificadores preenchem o formulário de livro/artigo; texto sem identificador permite escolher o tipo e preserva o conteúdo excedente nas anotações do item. Nenhuma consulta ou criação automática.

- UX e acessibilidade: contraste maior nos contornos dos campos e ações secundárias, seleção de chips com marca e borda destacada, áreas mínimas de 48 dp para botões compartilhados, barra de navegação um pouco mais alta, textos auxiliares maiores e checklists com rótulos para leitores de tela. Seletores do Caderno com estado desabilitado e altura mínima explícitos. Sem alterações nos dados ou fluxos de importação.

- UX da portabilidade: backup ZIP e intercâmbio JSON em blocos separados, prioridade para o backup completo, integração bibliográfica em destaque e feedback de andamento/resultado fixo acima da lista, inclusive para erros. A prévia bibliográfica permite buscar por título, autoria, identificador ou ano, ocultar duplicatas e selecionar apenas os resultados visíveis sem perder seleções fora do filtro. Sem alteração dos formatos de backup ou do banco.

- UX do Caderno: atalhos separados para anotações, diário e cartões no Início, criação rápida de anotação, fixadas visíveis na visão por tópicos e busca tolerante a acentos. Seletores pesquisáveis de fonte, coleção e tópico nos filtros e vínculos de anotações/cartões, com cancelamento sem alteração e opção de desvincular; criação respeita o recorte selecionado.
- UX do cadastro: rótulos adequados ao tipo, detalhes opcionais contextualizados, tópicos, progresso e anotações recolhíveis; práticas podem acompanhar progresso em unidades ou outras medidas. Os valores são preservados ao recolher as seções. Sem migração de banco.
- Correção de dois avisos de lint que impediam a validação da etapa de biblioteca.

- UX da biblioteca: busca local por título, autoria, DOI, ISBN, tópicos e URL, tolerante a acentos; identificação de ISBN formatado/ISBN-10 e DOI em endereço web. Ordenação por atualização, título, primeiro autor, cadastro ou última sessão, na lista e na estante. Autoria visível na lista, recuperação de filtros sem resultados, seletores de coleção e itens pesquisáveis e atalho de importação BibTeX/RIS no botão + e na biblioteca vazia. Sem migração de banco.

- UX do detalhe de item: abas Resumo, Histórico e Referências; ações de estudo em destaque, total de tempo e última sessão no resumo, organização, hábitos, prazos e anotações do item recolhíveis. Histórico preserva as cinco sessões recentes e acesso à lista completa, com constância recolhível; referências e consultas permanecem acessíveis. Sem alteração de banco.

- UX do Início: resumo semanal, hábitos, continuidade dos estudos, caderno e próximos prazos, nessa ordem. O lembrete de backup permanece disponível ao final; guia de primeiros passos preservado.

- Importação local BibTeX e RIS: prévia selecionável, avisos de leitura, deduplicação por DOI/ISBN e possíveis homônimos, conferência transacional; não sobrescreve itens existentes. Suporta campos bibliográficos comuns, sem importar anexos nem referências citadas automaticamente.

- Edição manual dos dados bibliográficos: autoria ordenada, ORCID, ano, publicação, editora, título de obra, volume, número, páginas, edição e grau. Campos adaptados ao tipo; edição explícita prevalece sobre consultas que apenas preenchem campos vazios. Compatível com JSON/ZIP Django, sem migração de banco.

- Checklists Markdown interativas na leitura das anotações: marcar e desmarcar tarefas salva diretamente no banco local, preservando o texto, os vínculos e os tópicos. Caixas em exemplos de código não são modificadas.

- Cadastro de itens por tipo: seleção visual inicial, título em destaque, ISBN/câmera para livros, DOI para artigos e teses, meta semanal para práticas e unidades de progresso sugeridas. Identificadores existentes continuam acessíveis; compartilhamento abre diretamente o formulário preenchido. Sem migração de banco.

- Consultas de estudo: registrar links avulsos, vincular itens existentes, consultar vínculos inversos, editar notas e retirar vínculos; adicionar um link à biblioteca somente mediante ação explícita. Compatível com o campo `consultas` do JSON/ZIP da web, sem migração de banco.

- Tópicos nos itens da biblioteca: criação/edição no cadastro, sugestões de tópicos existentes e exibição no detalhe. Filtros multisseleção por tópicos e coleções, combináveis com tipo e estado. Usa os tópicos já importados, sem migração do banco.

## 1.1.0 — em desenvolvimento (ainda não publicada)

### Melhorias
- Biblioteca: pesquisa bibliográfica por ISBN (Open Library/Google Books) e DOI (Crossref), com prévia e preenchimento de campos vazios; capa opcional.
- Leitura de ISBN-13 pela câmera, sem envio de imagens nem consulta automática.
- Prazos de itens e seções de coleção: três mais urgentes no Início, depois do Caderno, indicações de urgência, lista completa e filtros por vencimento.
- Histórico no detalhe do item: cinco sessões mais recentes, notas resumidas, totais e tela completa com filtro por mês e carregamento progressivo.
- Referências bibliográficas: armazenamento local das citações fornecidas pelo Crossref, sem criação automática de itens; vinculação por DOI, cadastro individual, vínculos manuais e consulta de quem cita dentro da biblioteca; backup JSON/ZIP.

### Testes e distribuição
- Coti·dia Dev: pacote independente `org.lambdageo.cotidia.dev`, assinatura de teste permanente, dados separados da versão Google Play.
- Antes do lançamento: validar as funcionalidades no aparelho, restaurar backup, conferir a migração da versão oficial e as declarações de privacidade/segurança de dados; preparar AAB oficial com versionCode maior que o publicado.
- Registrar feedback real recebido e correções correspondentes durante o teste fechado, sem atribuir mudanças a testadores quando forem iniciativa do desenvolvedor.

## 1.0.0

Primeira versão Android offline em teste fechado; biblioteca, coleções, produções, cronômetro, hábitos, caderno, cartões, revisão espaçada, progresso e portabilidade.
