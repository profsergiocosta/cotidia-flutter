# Histórico de versões

## 1.2.0 — em desenvolvimento (branch de paridade acadêmica)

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
