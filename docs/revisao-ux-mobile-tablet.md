# Revisão de UX e usabilidade — mobile e tablet

**Data:** 01/01/2027  
**Escopo:** Coti·dia Flutter 1.2.0 Dev, branch `feature/paridade-academica`.  
**Método:** inspeção das telas, navegação, componentes compartilhados e fluxos no código; análise da arquitetura de layout e dos testes existentes. Não substitui teste com pessoas, TalkBack, tablet físico ou medição de desempenho. A geração e os testes automatizados devem ser confirmados no Actions.

## Princípios

- O Início convida à aprendizagem, não cobra produtividade. Hábitos e continuidade acima dos prazos.
- Privacidade, funcionamento local e backup manual explícito são parte da experiência.
- Mesma informação e operações em celular e tablet, sem duplicar dados nem criar menus paralelos.
- Adaptar pela largura disponível e escala de texto, não pelo modelo do aparelho.
- Preferir poucas ações evidentes, feedback claro, preservação de rascunhos e desfazer ou confirmação para operações destrutivas.

## Implementado nesta etapa

- Navegação inferior no celular e lateral a partir de 600 dp, quando há altura e escala de texto adequadas; áreas seguras respeitadas.
- Início em duas colunas quando o conteúdo dispõe de pelo menos 760 dp, mantendo a mesma sequência em telas estreitas; prazos permanecem abaixo do Caderno.
- Biblioteca com lista/estante à esquerda e detalhe à direita a partir de 860 dp de área disponível. O item selecionado recebe destaque; fechar o detalhe não fecha o app. Em telas menores abre uma rota como anteriormente.
- Até quatro colunas nas anotações, com retorno à lista para texto aumentado. Editores principais limitados a uma largura de leitura confortável e ação de salvar centralizada.
- Progresso limitado a 900 dp; painéis modais limitados a 640 dp.
- Testes de navegação, rotação, seções, largura e biblioteca adicionados. Sem migração do banco, alteração de assinatura ou publicação na Play Store.

## Avaliação por fluxo

| Área | Pontos positivos observados | Pontos a revisar / prioridade |
| --- | --- | --- |
| Início | Guia inicial; atalhos Caderno; prazos próximos limitados; hábitos e continuidade | P1: o resumo semanal ainda precede os hábitos na ordem de leitura. Colocar hábitos primeiro, sobretudo no celular, respeitando a ideia de começar pelo que se deseja fazer. |
| Hábitos e cronômetro | Marcação de feito, foco, sessão manual, faixa persistente, ações rotuladas | P0: validar faixa do cronômetro e botões com tela estreita, texto ampliado, teclado e rotação. P1: testar muitos hábitos e oferecer “ver todos” se ocuparem toda a tela inicial. |
| Biblioteca | Busca tolerante a acentos, filtros múltiplos, ordenação, lista/estante, vazio com ação, leitura de ISBN e DOI opcionais | P1: manter seleção e posição de rolagem ao alternar orientação; evitar mostrar no painel um item que deixou de fazer parte da busca, ou sinalizar essa situação. Testar abertura, editar, arquivar e excluir em painel e rota. |
| Cadastro e edição | Tipo define campos; dados bibliográficos opcionais; dados recolhidos preservados; proteção de rascunho; botão de salvar com área segura | P0: validar teclado, voltar, texto grande e código de barras. P1: estender largura de leitura ao editor de metadados e à tela completa do cronômetro, ainda com margens fixas. |
| Coleções e produções | Acesso organizado por abas, visão de progresso e agrupamentos | P2: tirar proveito de tela larga com cartões em grade e leitura de detalhes; atualmente listas se estendem horizontalmente. |
| Anotações | Recentes/fixadas, filtros, lista/grade, Markdown e rascunhos; listas virtuais com Sliver | P1: verificar notas com títulos longos, checklists e sem títulos na grade, e o estado de edição durante rotação. P2: considerar lista/detalhe lado a lado (sem copiar a interface de outro produto). |
| Diário e cartões | Filtros, busca, criação a partir de trecho, revisão espaçada; cartões têm estado vazio após filtro | P1: diário exibe estado vazio apenas quando a lista original está vazia; quando a busca/filtro esconde todos os blocos, a tela fica sem explicação. P1: listas de diário e cartões são construídas de uma vez; avaliar ListView.builder/Slivers com centenas de entradas. P2: largura confortável e painel de leitura no tablet. |
| Referências | Consulta por ação explícita, busca, vínculos, vazio contextual; não enche automaticamente a biblioteca | P1: validar inclusão explícita e retorno ao painel no tablet; P2: avaliar reuso do painel em navegação entre referências. |
| Prazos | Hoje/7/30/90 dias/todos, resumo de atrasos, até três próximos no Início | P1: verificar estados sem prazo e muito atraso, preservar datas exatas sem transformar o Início em painel de cobrança. |
| Progresso | Mapa com rolagem horizontal e legenda; resumo, metas e atividades recentes | P1: testar fonte grande, leitor de tela, daltonismo e compreensão do mapa (quadrinhos pequenos não são alvos de toque de 48 dp). P2: considerar duas colunas ou maior aproveitamento dos 12 meses quando a largura permitir. |
| Importação/exportação | Backup ZIP separado do JSON, aviso de arquivo não criptografado, feedback fixo e prévia bibliográfica com duplicatas | P0: testar importação, restauração e cancelamento com arquivos grandes, teclado e orientação. P2: restringir largura de leitura dos blocos em tablets; preservar mensagem de resultado visível. |
| Ajuda, Sobre, privacidade | Orientação inicial, autoria/licença, contato e explicação do armazenamento local | P2: limitar largura de leitura e validar links externos; apresentar consulta bibliográfica online como ação opcional e explícita. |
| Identidade/acessibilidade | Tema claro/escuro, contraste maior, chips e ações com feedback, áreas mínimas nas ações compartilhadas | P0: testar TalkBack, escala de fonte 1,3/1,5/2, contraste em ambos os temas, botões com navegação Android de três teclas e gestos. Não há auditoria WCAG completa nem teste físico nesta revisão. |

P0 = bloqueador se houver perda de dados ou função inacessível; P1 = relevante antes da publicação ampla; P2 = evolução posterior. Itens P0 não são falhas reproduzidas, mas cenários críticos em aberto.

## Roteiro de teste manual

| Perfil | Testar |
| --- | --- |
| Celular 320–360 dp | Cadastro de prática/livro/artigo, teclado aberto, ações do cronômetro, anotações longas, botão salvar/concluir, filtros, navegação por três botões. |
| Celular 390–430 dp | Todos os quatro destinos; hábitos e prazos; compartilhar texto, link, ISBN e DOI; anotar e marcar checklist; busca e filtros; backup ZIP e intercâmbio. |
| Tablet 600–800 dp em retrato | Navegação lateral, grade de anotações, biblioteca em rota quando necessário, editor e modal, tema escuro. |
| Tablet 900–1280 dp em paisagem | Início em duas colunas, painel da biblioteca e detalhe, selecionar outros itens, referências, editar, arquivar, excluir, fechar, voltar; verificar preservação de estado. |
| Janela dividida / rotação | Alternar entre larguras, abrir teclado, manter rascunho/cronômetro, verificar que nenhum dado ou ação some. |
| Acessibilidade | Texto 130%, 150%, 200%, TalkBack, foco via teclado, tema escuro, contraste e rótulos de ações. |
| Volume de dados | Centenas de itens, sessões, cartões e anotações, listas de referências, backup real; medir tempo e fluidez. |

## Recomendação

Priorizar validação do APK Dev nos dispositivos antes de incorporar novas funcionalidades. Após essa validação, corrigir o vazio do diário, colocar hábitos antes do resumo semanal e revisar a continuidade da biblioteca ao redimensionar. Melhorias de grade/painéis adicionais são evoluções, não condição para a primeira versão pública. Continuar exclusivamente na branch de desenvolvimento até autorização para merge.
