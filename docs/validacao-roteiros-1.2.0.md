---
layout: manual
title: "Validação dos roteiros"
permalink: /validacao-roteiros-1.2.0.html
---

# Validação dos roteiros de uso — candidata 1.2.0

Data: 01/01/2027. Branch: `feature/paridade-academica`.

A elaboração dos [roteiros](perfis-de-uso.html) cruzou o manual anterior com a implementação dos fluxos. Os itens abaixo distinguem falha observada, lacuna de documentação e cenário ainda não testado. Não constituem certificação de UX.

| Fluxo | Resultado da revisão | Próximo teste |
| --- | --- | --- |
| Instalação Dev | APK release assinado compilado; instalação em emuladores Android 12L/API 32 e 13/API 33 passou. APK anterior falhou no Tab M9. O desenvolvedor informou que o novo APK foi validado; confirmar modelo e escopo do teste físico. | Prioridade alta: instalar o novo APK release no Tab M9, atualizar sem apagar dados e guardar erro exato se falhar. |
| Capturas | Perfis tablet-7 e tablet-10 concluíram; mobile interrompido por perda de conexão ADB/emulador, após Início, Biblioteca, Filtros. | 27 PNG recuperados e incorporados; verificar captura em novo emulador. Histórico dos tablets exemplifica prática sem sessões; selecionar livro ou curso com sessões no próximo lote. Não confundir com falha comprovada no app. |
| Leitor | Manual explica ISBN, progresso, histórico paginado e filtros de tipos. | Cadastro ISBN pela câmera física, consulta indisponível, sessão manual, edição e preservação da história. |
| Aprendiz | Cadastro por tipo, hábito e registro de sessões previstos. | Muitas práticas/hábitos, marcação de feito, cronômetro em segundo plano e tela pequena. |
| Estudante | Manual diferencia diário, nota livre e cartão; detalha checklist e revisão. | Checklist clicável, rotação durante edição, filtros sem resultados, revisão e retorno ao caderno. |
| Pesquisador | Referências têm inclusão explícita; Crossref não fornece necessariamente referências/arquivo; BibTeX/RIS não importa PDFs. | Consulta DOI real, duplicata, referências vazias, incluir/vincular/desvincular, importar/exportar e verificar dados restaurados. |
| Produtor | Etapa de produção e estado de estudo são independentes. | Cadastro próprio, sugestão por autoria, prazo, edição da etapa e tempo em Progresso. |
| Privacidade | Política já distingue armazenamento local de consultas opcionais online. | Conferir dependências, fluxo de rede e declarações Play antes de enviar o AAB. |
| Acessibilidade e tablet | Layout adaptativo inspecionado em código; emuladores não substituem aparelho físico. | Tema escuro, TalkBack, fonte ampliada, teclado, três botões/gestos e rotação. |

## Pendências de UX já documentadas

A [revisão anterior](revisao-ux-mobile-tablet.md) aponta pontos a confirmar: precedência de hábitos, vazio do Diário filtrado, listas grandes, continuidade do painel da Biblioteca ao redimensionar e largura de alguns editores. Não ampliar o escopo de 1.2.0 antes de validar se afetam a experiência de fato.

## Checklist dos testadores

- [ ] Testar um roteiro completo em celular.
- [ ] Testar o mesmo roteiro em tablet, retrato e paisagem.
- [ ] Conferir importação, restauração ZIP e ausência de perda de dados.
- [ ] Conferir consulta online e fallback manual sem internet.
- [ ] Revisar textos, imagens e consistência dos nomes das ações.
- [ ] Registrar modelo, versão Android, versão do app, passos, resultado esperado e observado.

A aprovação para publicar ou fazer merge não está implícita neste documento.
