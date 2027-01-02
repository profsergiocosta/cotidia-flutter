---
layout: manual
title: "Notas da versão 1.2.0"
permalink: /release-1.2.0.html
---

# Coti·dia 1.2.0 — versão pública

A 1.2.0 consolida as versões de desenvolvimento 1.1 e 1.2. O build 38 foi publicado no [GitHub Releases](https://github.com/profsergiocosta/cotidia-flutter/releases/tag/v1.2.0). A atualização pela Google Play ainda depende de submissão ao teste fechado.

## O que mudou

- **Celular e tablet:** navegação adaptável, Início em duas colunas quando houver espaço, detalhe da biblioteca ao lado da lista ou estante, grade de anotações e formulários com largura confortável.
- **Biblioteca acadêmica:** busca por ISBN e DOI com prévia opcional, ISBN-13 pela câmera, metadados bibliográficos contextualizados, tópicos, busca tolerante a acentos, filtros múltiplos e ordenação.
- **Referências e consultas:** vínculos locais, obras citadas, referências manuais e inclusão explícita na biblioteca.
- **Cadastro por tipo:** campos relevantes ao material, sem exigir DOI/ISBN para práticas, por exemplo.
- **Prazos e histórico:** prazos próximos depois do Caderno, filtros de horizonte temporal; histórico do item com sessões recentes e carregamento progressivo.
- **Caderno:** anotações recentes e fixadas, busca e filtros, grade/lista, checklists interativas em Markdown e compartilhamento para cartões, anotações e itens.
- **Portabilidade:** importação BibTeX/RIS com prévia e deduplicação, backup ZIP, intercâmbio JSON e mensagens de resultado mais claras.
- **Usabilidade:** ações e estados com contraste aprimorado, áreas de toque, proteção de rascunhos e melhor organização dos formulários.

O funcionamento local e a ausência de cadastro, anúncios e servidor permanecem. A consulta bibliográfica online é voluntária. As imagens da câmera para leitura de ISBN não são enviadas pelo aplicativo.

## Distribuição

- `versionName`: 1.2.0; `versionCode`: 38 (substitui a candidata 37, por correção do número exibido na tela Sobre).
- Dev otimizado: `org.lambdageo.cotidia.dev`, assinado com a chave permanente já existente.
- Oficial: `org.lambdageo.cotidia`, APK/AAB assinados pelo workflow de produção; verificar o certificado de upload da Google Play antes da submissão.
- Capturas: celular, tablet compacto em retrato e tablet grande em paisagem, com banco fictício de demonstração.
- O [CHANGELOG](../CHANGELOG.md) apresenta os detalhes por etapa.

## Notas curtas para o Google Play (pt-BR)

A versão 1.2.0 traz interface adaptada a celulares e tablets, cadastro de itens por tipo, consulta de ISBN e DOI, leitura de ISBN pela câmera e referências bibliográficas. Também melhora os filtros, prazos, histórico, anotações com checklists e importação BibTeX/RIS. Seus dados continuam locais, com backup ZIP e intercâmbio JSON.

## Checklist de lançamento

- [x] Novo APK Dev release: validação informada pelo desenvolvedor.
- [ ] Confirmar modelo/dispositivos validados e atualização mantendo dados.
- [x] CI, build oficial e build Dev release concluídos; instalação limpa em emuladores API 32 e 33 aprovada (execuções 53218037719, 53218037571, 53218037777).
- [x] Conferir hashes dos artefatos e continuidade do certificado do APK em relação à versão 1.0.0 (execução 53237644684).
- [ ] Validar atualização física.
- [ ] Validar backup/restauração ZIP, consulta bibliográfica, câmera, cronômetro, compartilhamento, tema escuro e rotação.
- [ ] Revisar capturas reais mobile e tablet; conferir textos e acessibilidade. 39 imagens reais da série 1.2.0 incorporadas: 15 mobile e 12 por tablet; tela Sobre mobile ainda histórica.
- [ ] Confirmar versionCode e assinatura de upload do AAB na Play Console.
- [ ] Rever política de privacidade e declaração de segurança dos dados diante das consultas opcionais e uso da câmera.
- [x] Merge autorizado e integrado à main.
- [x] Autorizar e publicar tag/release v1.2.0 no commit do build 38; atualizar os links públicos.
- [ ] Confirmar depósito/DOI Zenodo após a release; não inventar DOI.

O [manual por perfis](perfis-de-uso.html) e a [validação dos roteiros](validacao-roteiros-1.2.0.html) orientam a avaliação dos testadores.

A branch de paridade foi integrada à main. O build 38 corrige a leitura da versão exibida na tela Sobre; conferir também em aparelho físico.
