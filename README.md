# Coti·dia — Estudo de todo dia

**Um espaço para aprender, produzir e crescer, um dia de cada vez.**

Livre, offline e privado.

Cotidia é um projeto pessoal de [Sérgio Souza Costa](https://github.com/profsergiocosta),
voltado à aprendizagem contínua, à organização dos estudos, à produção pessoal e à formação de hábitos.
É um software livre, licenciado sob a GNU AGPL-3.0. Contato: [devsergiocosta@gmail.com](mailto:devsergiocosta@gmail.com).
Consulte a [política de privacidade](docs/privacidade.md), também disponível offline no aplicativo.

**[Downloads — APK Android 1.2.0](https://profsergiocosta.github.io/cotidia-flutter/downloads.html)** · [Vídeo demonstrativo](https://profsergiocosta.github.io/cotidia-flutter/videos/cotidia-demo.mp4)

**[Manual do usuário](https://profsergiocosta.github.io/cotidia-flutter/)** · [Roteiros ilustrados da versão 1.2.0](docs/perfis-de-uso.md) · [Documentação da versão web](https://profsergiocosta.github.io/cotidia/)

Esta é a versão Android offline, desenvolvida em Flutter, Dart, Drift/SQLite e Riverpod.
Não exige conta, servidor, anúncios ou serviços de terceiros para funcionar.
A [versão web original](https://github.com/profsergiocosta/cotidia), desenvolvida em Django,
permanece em um repositório separado.

## Por que mais um aplicativo?

O Coti·dia nasceu para atender às necessidades de um usuário em particular: seu
próprio desenvolvedor.

Ao longo dos anos, experimentei diversas ferramentas para organizar meus estudos,
anotações e projetos. Antes do Notion, utilizei o Trello, o Airtable — que me
fascinou pelas possibilidades de organização — e o Dropbox Paper.

Quando conheci o Notion, encontrei uma ferramenta que reunia a organização
estruturada do Airtable com a liberdade de escrita do Dropbox Paper. Sua
flexibilidade era impressionante. Com o tempo, porém, percebi que essa mesma
flexibilidade também tornava mais complexa a organização do dia a dia. A
experiência no celular não atendia plenamente às minhas necessidades, e os
dados permaneciam dependentes de um serviço externo.

Para quem deseja somente acompanhar a leitura de livros, existem boas aplicações
especializadas. Mas, como professor, pesquisador e desenvolvedor, estudo muito
além dos livros: leio artigos científicos, acompanho cursos, consulto
documentações, exploro tecnologias e desenvolvo projetos. Mais do que consumir
conhecimento, também preciso produzir: escrever artigos, preparar aulas,
desenvolver software e compartilhar o que aprendo.

Foi dessa necessidade que surgiu o Coti·dia. A proposta não é substituir o Notion
nem competir com todas as ferramentas de produtividade, mas oferecer um espaço
mais simples e intencional para a aprendizagem e a produção pessoal, pensado
para o uso cotidiano no celular, sem depender de um servidor.

O Coti·dia não nasceu para agradar a todos. Nasceu para atender às minhas próprias
necessidades. Quero simplesmente compartilhar algo que me é útil e que, talvez,
também seja útil para outras pessoas.

## Variante Dev (Android)

Consulte o [guia de desenvolvimento e distribuição Android](docs/desenvolvimento.md) para o fluxo de branches, assinatura, instalação lado a lado e preparação da versão oficial.

O CI de `feature/paridade-academica` gera o **Coti·dia Dev**, com `applicationId` `org.lambdageo.cotidia.dev`, ícone âmbar e armazenamento separado. Instala ao lado do aplicativo oficial sem atualizá-lo. Baixe o artefato `cotidia-dev-1.2.0-release-assinado` do workflow APK Dev release assinado (chave permanente existente). Não publique esse APK na Play Console. Se não houver assinatura permanente, a compilação debug pode exigir instalação nova em futuros builds; exporte o ZIP antes de desinstalar somente o Dev.

Para testar localmente:

```bash
COTIDIA_VARIANTE=dev bash scripts/bootstrap.sh
flutter run --dart-define=COTIDIA_DEV=true
```

Para retornar ao identificador de distribuição, execute `bash scripts/bootstrap.sh` sem a variável. O bootstrap mantém o namespace Kotlin e altera somente o ID de instalação e a identidade visual. A compilação oficial não usa a variante Dev.

## Versão 1.2.0

A próxima versão consolida os avanços da 1.1.0 e a paridade acadêmica com a Web: consulta bibliográfica opcional por ISBN/DOI, câmera para ISBN-13, referências e consultas vinculadas, cadastro por tipo, prazos, histórico paginado, importação BibTeX/RIS, checklists Markdown interativas e filtros aprimorados. O layout se adapta a celular e tablet, com navegação lateral e biblioteca em dois painéis em telas largas.

Consulte as [notas da versão](docs/release-1.2.0.md), o [CHANGELOG](CHANGELOG.md) e a [revisão de UX](docs/revisao-ux-mobile-tablet.md). A versão pública 1.2.0 (build 38) está disponível no [GitHub Releases](https://github.com/profsergiocosta/cotidia-flutter/releases/tag/v1.2.0). A distribuição pela Google Play permanece em teste fechado.

## Funcionalidades atuais

- Biblioteca de livros, artigos, cursos e práticas, com busca, filtros, progresso, Lista e Estante.
- Capas personalizadas armazenadas no aparelho.
- Coleções com seções, prazos, notas de contexto e progresso.
- Minhas produções, com sugestões por autoria e etapas independentes do estudo.
- Cronômetro, foco de 25 minutos, notificações e registro de sessões.
- Hábitos, metas semanais, ofensiva e calendário de constância.
- Caderno com diário, anotações livres em Markdown, cartões e revisão espaçada Leitner.
- Importação e exportação JSON compatíveis com a Web; intercâmbio de cartões com Anki e CSV, importação e exportação Markdown para Notion e Obsidian.
- Compartilhamento de texto de outros aplicativos para criação de cartões.
- Links de estudo que podem abrir aplicativos externos associados.
- Temas claro, escuro e sistema, com preferência local.

A versão 1.0.0 é o primeiro lançamento público. Antes de desinstalar ou atualizar, exporte
um backup completo ZIP, que inclui também as capas personalizadas.

## Executar

Veja também o [guia de desenvolvimento](docs/desenvolvimento.md) e o [histórico de versões](CHANGELOG.md).

Requisitos: Flutter estável com Dart >= 3.10, Android SDK (para rodar/gerar APK),
Python 3 e Bash (Linux/macOS/WSL). Não há dependência de backend.

```bash
bash scripts/bootstrap.sh
flutter analyze
flutter test
flutter run
```

Para gerar APK debug: `flutter build apk --debug`. O bootstrap copia apenas a pasta
Android de um projeto Flutter temporário, gera os arquivos Drift e baixa as dependências.
A estrutura Android ainda não foi gerada neste ambiente. Depois da primeira execução,
versione a pasta Android e o pubspec.lock antes da próxima release. O CI também
gera o projeto Android e o APK para validar o código.

O aplicativo, quando instalado, não precisa de Internet; as ferramentas de desenvolvimento
precisam de rede para obter dependências. Banco em diretório privado da aplicação.
O manifesto gerado desativa Android Auto Backup; a exportação manual JSON está disponível
em Mais opções > Importar e exportar. Desinstalar pode apagar dados. Não há criptografia
adicional do SQLite.

## Estrutura

- lib/app: tema, navegação e providers
- lib/core/database: tabelas Drift e abertura local
- lib/features/biblioteca: cadastro, acompanhamento e regras de progresso
- lib/features/estudo: registro de sessões
- lib/features/cartoes: algoritmo Leitner
- lib/features/progresso: ofensiva semanal
- test: testes de regras e banco
- docs: plano de migração e decisões

O aplicativo prioriza a experiência móvel e não replica todas as funcionalidades da Web.
Ver [plano de migração](docs/plano-migracao.md).

## Validação

O [GitHub Actions](https://github.com/profsergiocosta/cotidia-flutter/actions) executa a geração Drift,
a análise estática, os testes e a compilação do APK. A assinatura de teste permanente utiliza os
segredos COTIDIA_TEST_KEYSTORE e COTIDIA_TEST_PASSWORD, quando configurados pelo mantenedor.
As versões de teste devem ser validadas também em um aparelho Android.

Os itens abaixo registram a evolução das funcionalidades por versão; limitações mencionadas
nas versões antigas podem ter sido resolvidas em versões posteriores.

### Cronômetro (0.2.0)

No detalhe de um item, use **Começar** ou **Foco 25'**. A faixa fixa
acompanha a sessão na navegação principal e nos detalhes: pause, continue,
anote ou encerre. Toque no tempo para abrir as opções de foco (mais 25
minutos ou intervalo de 5 minutos). Encerrar permite corrigir a duração e
informar onde parou; salvar registra a sessão e atualiza o progresso.
Notas são persistidas ao tocar em **Guardar nota**.

O estado fica no SQLite e a duração é recalculada pelos instantes
persistidos, mesmo quando o processo é encerrado. A migração do banco da
versão 1 para 2 mantém os dados anteriores. Esta versão ainda não emite
notificações de fim de foco quando o app está em segundo plano.

### Hábitos (0.3.0)

Defina a meta de 1 a 7 dias por semana no detalhe de qualquer item.
A tela inicial reúne os hábitos ativos, primeiro os pendentes e depois os
feitos hoje. O atalho **Feito** registra uma sessão real com duração
confirmada (sugere a última duração ou 10 minutos). Sessões manuais e do
cronômetro também contam, uma vez por dia. Remover a meta mantém o histórico.
A força do hábito usa as regras do Cotidia Django (média exponencial,
peso de 25%, semana corrente só entra quando cumprida). O painel Progresso
resume as metas cumpridas, no ritmo e fora do ritmo.

### Caderno e cartões (0.4.0)

O Caderno possui Diário (notas das sessões com filtros por tipo e texto)
e Cartões (frente, verso, exemplo, referência, fonte e tópicos).
É possível criar cartões a partir das notas e no detalhe de um item.
A revisão Leitner seleciona até 20 cartões vencidos ou novos por rodada.
As respostas são persistidas imediatamente. Uma rodada encerrada com
30 segundos ou mais registra o tempo ativo em uma única sessão diária
da prática "Revisão de cartões", sem duplicar um cronômetro em andamento.
Apenas o tempo de rodadas encerradas é registrado; matar o processo durante
a rodada preserva as respostas já salvas, mas pode perder o tempo da rodada.
Exportação/importação de cartões, edição de sessões e renderização Markdown
ainda não estão incluídas. A migração de banco 2 → 3 preserva os dados existentes.

### Portabilidade Web (0.5.0)

O ícone de importação/exportação no topo abre o seletor de arquivos Android.
O JSON usa exatamente o identificador `academic-tracker`, versão 1 do
Cotidia Web (limite 5 MB). A prévia executa a importação em transação e
reverte tudo; a confirmação reaplica a operação, preservando registros
existentes e deduplicando itens, sessões e cartões. Biblioteca, sessões,
notas, hábitos e agenda Leitner são operacionais. Metadados bibliográficos,
coleções, consultas e metas gerais/por recorte do arquivo Web são preservados
localmente para reexportação, mas não têm todas as telas ou regras locais.
Perfil e relações sociais não são importados; visibilidade exportada é
privada. O cronômetro ativo não entra no arquivo. Exportações Android
contêm campos opcionais adicionais ignorados pelo importador Django.
A compatibilidade foi baseada no contrato de tracker/portabilidade.py;
a execução real de importação na instalação Web ainda deve ser testada.

### Identidade e UX (0.6.0)

Paleta azul/turquesa e marca inspiradas no Cotidia Web, modo escuro,
início centrado nos hábitos de hoje com início rápido de estudo,
hábitos feitos recolhíveis, filtros por tipo e status, cartões de revisão
mais amplos e ícone Android próprio. Ver [avaliação de UX](docs/ux-identidade.md).
O esquema de dados e o formato JSON permanecem os mesmos.

### Notificação do cronômetro (0.7.0)

No Android, uma sessão ativa gera uma notificação local silenciosa,
com tempo nativo crescente e atalho para os controles. Pausar congela
a contagem e salvar/descartar remove a notificação. O banco SQLite
continua sendo a fonte de verdade. No Android 13+ a permissão é solicitada
na primeira sessão; pode ser alterada pelos controles do cronômetro.
O sistema permite ocultar notificações e pode removê-las no force-stop
ou reinício; ao reabrir, o app restaura o estado persistido. Não há
serviço em primeiro plano, nem alarme automático de fim de foco.

### Integrações locais (0.8.0)

- Selecione texto em outro aplicativo Android e use **Compartilhar → Cotidia**
  (ou o menu de seleção, quando disponível). Abre um cartão editável, sem salvar
  automaticamente. Trechos de até 500 caracteres entram na frente; até 5.000
  entram no verso. No diário, selecione um trecho e escolha **Criar cartão**.
- Anki: importar notas exportadas em texto simples (TSV/CSV, diretivas Anki,
  HTML convertido em texto e cloze simples), exportar cartões em texto
  compatível com o importador do Anki. Não suporta `.apkg`, mídias ou agenda Anki.
- CSV de cartões: colunas Frente/Verso (também Front/Back),
  Exemplo, Referência, Tópicos e Origem. A origem de texto vira contexto
  ao importar; não cria automaticamente itens na biblioteca.
- Markdown: exportação do caderno (itens, notas, sessões e cartões) para
  Notion/Obsidian. Não é sincronização de cofre ou API.
- O ZIP é o formato de backup integral; o JSON continua sendo o formato de intercâmbio com a Web; importações de cartões
  usam a mesma prévia transacional e deduplicação. Não é necessário servidor.

### Constância e contraste (0.9.0)

- Início: semana em sete quadrinhos no topo, seguindo a identidade do Web;
  verde indica meta cumprida, ciano indica dias de estudo antes da meta.
- Progresso: calendário horizontal dos últimos 365 dias, com semanas em
  colunas e intensidade por minutos (0, até 30, até 60, até 120, mais de 120).
  O detalhe do item apresenta somente suas sessões dos últimos 183 dias.
  O calendário inicia no período recente; toque em um bloco para ver o dia.
- Ajustes de contraste do tema escuro e dos botões de início rápido.
  A ação Novo item fica na barra superior para não cobrir o calendário.
- Nenhuma alteração no banco nem no formato do backup.

### Links de estudo (0.10.0)

O endereço existente de cada item (HTTP/HTTPS) aparece como botão no detalhe,
no cronômetro expandido e como ícone na faixa de sessão ativa. A opção
**Começar e abrir link** inicia a sessão antes de enviar o endereço ao Android.
O Android abre um app associado ao domínio (se configurado) ou o navegador
padrão; por exemplo, um link do Duolingo pode abrir o app instalado.
O cronômetro local e sua notificação continuam ativos. Abertura é sempre
explícita, sem WebView, autenticação, sincronização ou requisição de rede pelo
Cotidia. Se não houver app capaz de abrir o endereço, o usuário recebe aviso.
Nenhuma alteração no banco ou no backup.

### Biblioteca Android e identidade visual (0.12.0)

Lista (padrão) e Estante têm busca e filtros por tipo e estado. A preferência
é salva separadamente para itens ativos e arquivados; preferências antigas
Tabela/Kanban voltam automaticamente para Lista. Para alterar o estado, use
a edição do item. O banco SQLite e o formato JSON Web permanecem compatíveis.

No detalhe do item, **Alterar capa** permite escolher JPG, PNG ou WebP locais
(até 12 MB), redimensionados para no máximo 480 × 640 pixels. As imagens são
armazenadas na pasta privada do aplicativo por ID do item, com alternativa
simbólica quando ausentes. Não há serviço de imagens na internet. Capas
personalizadas não são incluídas no JSON; desinstalar o app as remove.
O backup completo ZIP inclui as imagens locais.

O tema claro/escuro segue o sistema, com hierarquia tipográfica mais compacta,
superfícies próprias, cartões e progressos consistentes. Menu Mais opções
centraliza importação/exportação, arquivados e informações.

### Aparência (0.12.1)

Em **Mais opções > Aparência**, selecione Claro, Escuro ou Seguir o sistema (padrão).
A escolha é aplicada imediatamente, persistida no armazenamento privado e não modifica os dados de estudo ou o JSON Web.

### Coleções (0.13.0)

Na Biblioteca, a aba Coleções permite criar, editar e excluir coleções, adicionar ou remover materiais, organizar seções com data opcional e alterar notas e ordem dentro da seção. Excluir uma coleção não exclui os itens da biblioteca. O progresso exclui práticas e arquivados, como na Web. Coleções importadas anteriormente aparecem automaticamente: o repositório usa a tabela Drift DadosWeb existente e atualiza a mesma representação, inclusive para o backup JSON Web v1. Não há migração de esquema. Metas por coleção, filtros de progresso e exportação específica ainda não têm interface própria.

### Minhas produções (0.14.0)

Na Biblioteca, a aba Produções reúne obras próprias. Em Mais opções > Meu nome como autor, informe o nome completo; os autores preservados pelo JSON Web são comparados pelo nome completo, sem distinção de maiúsculas ou acentos. A sugestão exige confirmação, não altera status, notas, sessões ou progresso. Itens sem autores podem ser marcados manualmente no detalhe; também é possível criar uma nova produção. Etapas: a definir, planejada, em produção, em espera, concluída ou publicada; independentes do estado de estudo. A etapa de obras sugeridas começa a definir, porque o exportador Web não inclui essa informação. A tela Progresso distingue minutos da semana por marcação atual do item, não pela intenção original de cada sessão. O nome e as etapas são guardados na tabela DadosWeb e exportados em campos opcionais do backup Android v1; não há alteração de esquema nem dependência de servidor. A Web pode ignorar esses campos adicionais. O nome é opcional e pode ser apagado nas configurações.

### Metas, prazos e histórico (0.15.0)
- Meta geral de dias ou minutos semanais, editável no resumo. O valor Web já importado passa a ser usado na ofensiva; padrão quatro dias sem preferência.
- Até cinco metas por tipo de item ou coleção, e metas anuais por tipo/ano. Metas anuais via campo opcional do JSON Android.
- Prazo do item, dias restantes e ritmo diário aproximado (quando há total). Não muda o progresso.
- Progresso > Histórico permite abrir sessões por data ou todas; também no detalhe do item. Editar/remover corrige as estatísticas, não reescreve o estado ou posição atual do item.
- Exclusão definitiva do item com confirmação: sessões e vínculos são removidos, cartões ficam sem item; cronômetro ativo e prática automática de revisão protegidos. Preferir arquivar para manter histórico.
- Sem migração do esquema. As metas usam os dados extras existentes.

### Caderno aberto e formatos de intercâmbio (0.16.0)
- Caderno: Diário, Anotações e Cartões. Anotações livres têm título, texto Markdown, tópicos, fixação, busca e associação opcional a item e coleção. Cartões também podem ser vinculados diretamente a uma coleção (um vínculo opcional por cartão/anotação). No detalhe da coleção acesse suas anotações e cartões.
- Anotações: importar um arquivo Markdown/TXT UTF-8 como rascunho editável, exportar as notas do recorte exibido, criar cartão com o texto ou trecho selecionado. Desde 0.19.0, a prévia e a leitura usam um renderizador Markdown completo (GFM).
- JSON Android v1: campos adicionais opcionais para anotações livres e coleção de cartões; referências por nome da coleção e ID/ref de item. Importar não sobrescreve dados existentes. A Web ignora os campos extras, portanto guarde o backup Android original para restaurá-los.
- BibTeX: bibliografia toda ou de uma coleção (exceto práticas), usando autores, DOI, ISBN e metadados já cadastrados. CSV das sessões com proteção básica contra fórmulas de planilha; iCalendar com duração e horário real quando disponível, eventos de dia inteiro quando ausente. Esses três formatos são exportação, não importação ou sincronização.
- Migração 4 → 5: nova tabela de anotações e coluna opcional de coleção em cartões. Excluir uma coleção desvincula anotações e cartões; excluir um item desvincula anotações e cartões. Sem serviço externo.
- Limite do JSON Web: 5 MB. O ZIP completo admite JSON de até 50 MB e até 128 MB no conjunto.


### Backup completo local (0.17.0)

Em Importação e exportação, escolha **Criar backup ZIP**. O arquivo contém `cotidia.json` (JSON aberto v1 com extensões nativas), `manifesto.json` (versão, aparência e SHA-256 dos dados e imagens) e `capas/*.png`. O ZIP é independente de servidor e pode ser aberto com ferramentas comuns. Todos os dados de estudo, produções, metas, coleções, cartões, rodadas de revisão, anotações e capas personalizadas são incluídos. Encerre o cronômetro antes de criar o backup. Para restaurar, uma prévia mostra os novos registros; a fusão conserva os registros e imagens existentes. A aparência pode ser restaurada opcionalmente. O arquivo não é criptografado. Guarde-o fora do aparelho em local privado. O JSON Web permanece separado e não carrega imagens. O ZIP tem limite de 128 MB, 50 MB para o JSON e 12 MB por imagem; não são extraídos caminhos fornecidos pelo arquivo.


### Notion e Obsidian — páginas Markdown (0.18.0)

Em Importação e exportação > Notion e Obsidian, importe um arquivo `.md` ou um ZIP de páginas Markdown (no Notion, escolha Markdown e CSV e inclua subpáginas). Cada página vira uma anotação livre; as pastas viram coleções, com hierarquia representada no nome (`Projeto / Subpasta`). O conteúdo Markdown, inclusive links, listas e checklists, é preservado como texto. Arquivos anexos, imagens, HTML e tabelas CSV não são importados nessa modalidade e são informados na prévia. Se a exportação do Notion contiver um ZIP interno, extraia-o antes da importação. Páginas idênticas no mesmo caminho não duplicam; edições importadas viram novas anotações, sem sobrescrever as existentes. O limite é 128 MB por ZIP, 50.000 caracteres por página e 20 mil páginas. A opção Exportar caderno mantém o intercâmbio em Markdown; o backup ZIP nativo continua separado. Anki continua voltado a cartões, e CSV de cartões permanece uma opção genérica.


### Leitura e edição Markdown (0.19.0)

Anotações existentes abrem em modo leitura; Editar permite alterar o texto original, com botão de prévia e barra de formatação (títulos, negrito, itálico, listas, checklists, citações, código e links). O renderizador local usa GitHub Flavored Markdown: títulos, ênfase, listas, tabelas, código e links. A lista mostra um resumo textual do Markdown. É possível selecionar texto e criar cartão. Apenas links HTTP/HTTPS são abertos explicitamente pelo usuário; imagens e anexos permanecem como referências, sem download ou leitura automática de arquivos. O banco e os formatos de backup continuam inalterados.


### Hábitos e cartões (0.20.0)

O resumo semanal indica metas atingidas, ainda possíveis e não atingíveis nesta semana. Toque para ver cada hábito com dias realizados, restantes até a meta e disponíveis até domingo. Considera hábitos ativos, sem itens arquivados ou concluídos, como na tela Início. Os cartões exibem Markdown na frente, verso e exemplo, tanto na prévia do editor quanto na revisão. A lista exibe resumo textual. O conteúdo original, os dados e as regras de revisão permanecem intactos; imagens externas não são carregadas automaticamente.


### Compartilhamento para o caderno (0.21.0)

Ao compartilhar ou selecionar um texto pelo Android e escolher Cotidia, selecione **Novo cartão** ou **Nova anotação**. O rascunho é editável, com vínculo opcional a item e coleção; nada é salvo sem confirmação. Cartões aceitam até 5.000 caracteres e anotações até 50.000, sem truncar silenciosamente. Textos maiores que o limite do cartão podem ser guardados como anotação.


### Destinos Android separados (0.22.0)

O menu nativo oferece **Cotidia — Cartão** e **Cotidia — Anotação**, tanto para compartilhamento de texto quanto para a ação de texto selecionado, quando suportada pelo aplicativo de origem. Cada opção abre diretamente o editor correspondente, sem salvar automaticamente. O Android pode agrupar os destinos do mesmo app. Caso o trecho exceda o limite de um cartão, o seletor permite escolher uma anotação.


### Caderno agrupado (0.23.0)

Cartões abrem por tópico, com contagem e revisão dos vencidos de cada grupo (até 20 por rodada, como antes). Também podem ser agrupados por fonte ou exibidos em lista. Anotações abrem por tópico e permitem alternar para lista. Toque no grupo para consultar seus registros; novos registros criados ali recebem o tópico (ou fonte) automaticamente. Um registro com vários tópicos aparece em cada grupo, mas conta apenas uma vez no total geral, sem duplicar dados. A categoria Sem tópico mantém acessíveis os registros ainda não classificados. Busca, filtros e backup continuam compatíveis; nenhuma alteração no esquema do banco.


### Captura de links e anotações sem título (0.24.0)

Compartilhar como Cotidia — Anotação abre o texto com o título vazio. É possível salvar sem título se houver conteúdo; o resumo é exibido apenas na lista. O backup mantém o título vazio. A migração da versão 5 para 6 do SQLite preserva as anotações. Cotidia — Item recebe links HTTP/HTTPS e abre o editor da biblioteca com URL e título editáveis, usando o assunto compartilhado ou o domínio, sem consulta à rede e sem salvar automaticamente. Os editores de anotações, cartões, sessões e itens têm área segura inferior e botão Salvar fixo; excluir anotação/cartão/sessão está no menu de mais opções, com confirmação.


### Recuperação da notificação (0.24.1)

Dispensar a notificação não interrompe a sessão: o tempo continua calculado a partir do SQLite. Ao retornar ao app, a notificação é sincronizada novamente. Na tela Cronômetro, Mostrar notificação solicita sua reexibição sem reiniciar a sessão; se o Android bloquear a permissão ou o canal, Configurar abre os ajustes. O app não tenta forçar a notificação imediatamente após uma dispensa enquanto estiver em segundo plano.


### Revisão de estabilidade e usabilidade (0.24.2)
Os editores de itens, cartões e anotações pedem confirmação antes de descartar conteúdo não salvo, inclusive ao receber texto de outro aplicativo. Cartões recebidos no verso explicam como preencher a frente; uma resposta rejeitada pela agenda não é contabilizada na rodada. O cronômetro expandido respeita a área de navegação inferior do Android. Sem alteração no banco, nas chaves de assinatura ou nos formatos de intercâmbio.


### Confiabilidade e UX (0.25.0)
- A restauração usa IDs locais para distinguir itens homônimos, mantendo seus vínculos e capas. O ZIP nativo aceita URLs longas e outros valores de progresso que já eram válidos no banco local; o intercâmbio com a Web continua sujeito aos limites do sistema de destino.
- O editor de sessões confirma o descarte de mudanças. O atalho de revisão da tela inicial seleciona Cartões na aba Caderno, sem abrir outra tela. A mensagem de exclusão esclarece que anotações e cartões ficam sem vínculo com o item.
- Anotações novas e em edição têm um rascunho local privado, salvo após uma breve pausa na digitação e ao sair para segundo plano. Ao reabrir o editor, escolha recuperar ou descartar o rascunho anterior. Existe um rascunho para a criação de uma nova nota e um por nota existente. Salvar ou descartar limpa o rascunho correspondente. Rascunhos não são registros confirmados e não entram no ZIP: salve a anotação antes de exportar.
- Sugestões de tópicos de anotações e cartões aparecem ao focar o campo. O backup ZIP registra a última exportação bem-sucedida; um lembrete semanal opcional aparece na tela inicial, sem notificações nem servidor. Essa preferência é local ao aparelho.
- Mantém o esquema SQLite v6 e a assinatura de teste permanente. Ajustes de acessibilidade incluem área segura da portabilidade, anúncio do resultado das operações e teste de fonte ampliada no editor de sessão.

### Histórico de estudo (0.25.1)
Progresso mostra somente os cinco dias mais recentes com atividade. Toque em qualquer dia para abrir suas sessões ou em Ver histórico completo para consultar todos os registros, agrupados por mês e ano, com filtros de mês e item (incluindo arquivados). A tela carrega 40 sessões por vez, permite carregar mais e exibe durações em horas e minutos. Não remove dados e não altera o esquema SQLite nem os formatos de intercâmbio.

### Área segura dos painéis inferiores (0.25.2)
Os painéis modais de capas, filtros da biblioteca, compartilhamento, hábitos e coleções respeitam a área de navegação do sistema, sem encobrir botões. Mantém o esquema SQLite v6 e a assinatura de teste permanente.

### Filtros múltiplos da biblioteca (0.25.3)
Selecione vários tipos e estados simultaneamente, com cor de destaque e marca de seleção. As opções de um grupo são alternativas (OU); tipo, estado e busca se combinam (E). Cada opção ativa pode ser removida individualmente; a lista de filtros ativos é horizontal para não ocupar toda a tela. Sem mudança no banco de dados.

### Primeiros passos e ajuda (0.26.0)
Em uma instalação nova e vazia, Início oferece quatro etapas interativas: item, sessão, hábito e caderno. As etapas refletem os registros reais; o guia desaparece ao concluir ou dispensar. Instalações com dados preexistentes e restaurações ZIP/JSON não precisam do guia. Mais opções > Ajuda permite consultar as etapas e as orientações de backup novamente. Preferência local, sem alteração no SQLite.


### Identidade e privacidade (0.26.1)
Mais opções > Sobre o Cotidia reúne identidade, autoria, versão, contato, código-fonte e licenças. A política de privacidade é acessível offline pelo menu principal e pela tela Sobre. Nenhuma coleta de dados ou dependência de rede foi adicionada. O banco SQLite e os formatos de backup permanecem inalterados.


### Primeira versão pública (1.0.0)
Preparação do APK e AAB de produção com assinatura permanente, mantendo o identificador Android e o banco SQLite. O arquivo `CITATION.cff` prepara a citação acadêmica e o arquivamento no Zenodo. Consulte as instruções de lançamento antes de publicar.

### Consultas de estudo

No detalhe de um item, abra **Consultas de estudo** para registrar um link avulso ou ligar um item da biblioteca. A seção **Consultado ao estudar** mostra os vínculos recebidos. As consultas são pessoais, funcionam offline e não criam itens automaticamente. Use **Adicionar à biblioteca** para converter explicitamente um link; as notas e os vínculos fazem parte do JSON/ZIP compatível com o Django.

### Tópicos e filtros da biblioteca

No cadastro/edição do item, adicione tópicos ou escolha sugestões existentes. Os tópicos aparecem no detalhe e são preservados no formato JSON/ZIP. O painel **Filtrar biblioteca** permite selecionar vários tipos, estados, tópicos e coleções: basta corresponder a uma opção de cada grupo selecionado. Sem seleção, o grupo não restringe a busca.
