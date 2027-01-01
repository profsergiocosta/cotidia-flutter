---
layout: manual
title: "Notas da versão 1.2.0"
permalink: /release-1.2.0.html
---

# Coti·dia 1.2.0 — candidata à release

A 1.2.0 consolida as versões de desenvolvimento 1.1 e 1.2. Ela ainda não está publicada. A 1.0.0 permanece a versão pública até a validação.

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

## Distribuição candidata

- `versionName`: 1.2.0; `versionCode`: 37.
- Dev otimizado: `org.lambdageo.cotidia.dev`, assinado com a chave permanente já existente.
- Oficial: `org.lambdageo.cotidia`, APK/AAB assinados pelo workflow de produção; verificar o certificado de upload da Google Play antes da submissão.
- Capturas: celular, tablet compacto em retrato e tablet grande em paisagem, com banco fictício de demonstração.
- O [CHANGELOG](../CHANGELOG.md) apresenta os detalhes por etapa.

## Notas curtas para o Google Play (pt-BR)

A versão 1.2.0 traz interface adaptada a celulares e tablets, cadastro de itens por tipo, consulta de ISBN e DOI, leitura de ISBN pela câmera e referências bibliográficas. Também melhora os filtros, prazos, histórico, anotações com checklists e importação BibTeX/RIS. Seus dados continuam locais, com backup ZIP e intercâmbio JSON.

## Checklist de lançamento

- [ ] APK Dev release: validar instalação e atualização no Lenovo Tab M9 e celular.
- [ ] Confirmar resultados do CI, testes e hashes/certificados.
- [ ] Validar backup/restauração ZIP, consulta bibliográfica, câmera, cronômetro, compartilhamento, tema escuro e rotação.
- [ ] Revisar capturas reais mobile e tablet; conferir textos e acessibilidade.
- [ ] Confirmar versionCode e assinatura de upload do AAB na Play Console.
- [ ] Rever política de privacidade e declaração de segurança dos dados diante das consultas opcionais e uso da câmera.
- [ ] Obter aprovação para merge/tag/release e atualizar os links públicos de download apenas depois.
- [ ] Confirmar depósito/DOI Zenodo após a release; não inventar DOI.

A evolução continua na branch de paridade, sem PR ou merge automático.
