# Coti·dia — Estudo de todo dia

Aplicativo Android pessoal de aprendizagem. Flutter, Dart, Drift/SQLite e Riverpod.
Sem conta, servidor, feed social, anúncios ou serviços de terceiros necessários à operação.

Reimplementação do [Cotidia original](https://github.com/LambdaGeo/cotidia), da LambdaGeo,
preservando o propósito e as regras de negócio pessoais. Licença GNU AGPL-3.0.
O projeto Django permanece separado.

## Estado atual (0.1.0 — fundação)

- Cadastro e edição de itens, notas em texto, tipos e status, pesquisa, filtros, arquivamento.
- Identificadores DOI e ISBN, progresso e datas automáticas.
- Registro manual de sessões com atualização transacional do item.
- Início e Progresso: dias da semana, meta padrão de 4 dias, minutos e ofensiva semanal.
- Tabelas Drift iniciais (itens, sessões, cartões); regra Leitner independente de interface.
- Testes de domínio e integração do banco, preparados para execução.
- Ainda **não** há importação JSON, exportação/backup, edição de sessões, cronômetro, cartões na UI, autores/tópicos/coleções ou notificações. Não usar esta versão preliminar como único armazenamento de dados importantes.

## Executar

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
O manifesto gerado desativa Android Auto Backup; a exportação manual ainda é pendente.
Desinstalar pode apagar dados. Não há criptografia adicional do SQLite.

## Estrutura

- lib/app: tema, navegação e providers
- lib/core/database: tabelas Drift e abertura local
- lib/features/biblioteca: cadastro, acompanhamento e regras de progresso
- lib/features/estudo: registro de sessões
- lib/features/cartoes: algoritmo Leitner
- lib/features/progresso: ofensiva semanal
- test: testes de regras e banco
- docs: plano de migração e decisões

Próxima etapa: contratos/fixtures JSON do Django, portabilidade, catálogo local normalizado
(autores, veículos, tópicos), coleções e cronômetro. A UI é inicial e não replica toda a web.
Ver [plano de migração](docs/plano-migracao.md).

## Validação

O código inicial foi produzido em ambiente sem Flutter/Dart SDK; analyze, geração Drift,
testes e build APK ainda não foram executados. O workflow CI foi preparado para fazê-lo.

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
- Notion: CSV de cartões com colunas Frente/Verso (também Front/Back),
  Exemplo, Referência, Tópicos e Origem. A origem de texto vira contexto
  ao importar; não cria automaticamente itens na biblioteca.
- Markdown: exportação do caderno (itens, notas, sessões e cartões) para
  Notion/Obsidian. Não é sincronização de cofre ou API.
- O JSON continua sendo o formato de backup integral; importações de cartões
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
Um backup completo com imagens fica para uma próxima etapa.

O tema claro/escuro segue o sistema, com hierarquia tipográfica mais compacta,
superfícies próprias, cartões e progressos consistentes. Menu Mais opções
centraliza importação/exportação, arquivados e informações.
