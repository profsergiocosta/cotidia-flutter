# Cotidia Android — avaliação e direção de UX (0.6.0)

Referência: vídeo de demonstração fornecido pelo proprietário do Cotidia Web,
e captura do APK Android anterior. Avaliação heurística, não teste de usuários.

| Critério | Web original | Flutter 0.5 | Direção 0.6 |
| --- | --- | --- | --- |
| Identidade | Azul, turquesa, verdes, mosaico | Material verde genérico | Paleta e marca do Cotidia, adaptadas a Android, modo escuro |
| Hierarquia | Hábitos do dia, diário, retomada | Resumo semanal antes da ação | Hoje → hábitos → Caderno → continuar → semana |
| Eficiência | Iniciar diretamente da lista | Abrir item antes do cronômetro | Ação direta em hábito/continuar, mantendo timer global e opção Feito |
| Densidade | Linhas compactas | Muitos cards com repetição | Agrupar hábitos pendentes; concluídos recolhíveis |
| Descoberta | Filtros tipo/status, fonte | Busca e filtro tipo | Busca, tipo e status; ícones por tipo e progresso visível |
| Cartões | Frente/verso, foco no conteúdo | Cartão pequeno | Área de revisão mais ampla e resposta por toque ou botão |
| Acessibilidade | Depende do navegador | Material nativo | Controles nomeados, contraste do botão principal, texto responsivo, teclado e modo escuro |
| Estado vazio | Informações do contexto | Texto solto | Mensagem útil e ação direta |
| Privacidade | Social integrado | Offline | Quatro destinos, backup acessível, nenhuma conta |

## Identidade visual

- Azul principal #1464B9: ações primárias, navegação.
- Turquesa #008A9A: indicadores e progresso, não usado como texto pequeno.
- Fundo #F3F6F8, superfície branca; tema escuro azul-marinho.
- Marca geométrica de nove células, inspirada no símbolo do Web.
- Escala tipográfica 26/22/19/16; 16 px de margem em listas, cards de raio 12.
- Representações por tipo de item, não capas bibliográficas falsas.
- Ações com alvos de toque, rótulos e tooltips; preservar suporte ao texto ampliado.

## Validação

Testes automatizados de identidade, contraste do par de cores primário e
componentes em tela de 320 px com texto ampliado. Não substituem validação
visual em aparelho, TalkBack nem avaliação de usabilidade com usuários.
Não houve mudança de esquema do SQLite nem de formato de portabilidade.
