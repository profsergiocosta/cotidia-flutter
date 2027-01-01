# Cotidia — Plano técnico de migração para Flutter offline

**Documento de arquitetura e roteiro de implementação · 27/12/2026**
Origem (endereço atual, após transferência para o perfil pessoal): [profsergiocosta/cotidia](https://github.com/profsergiocosta/cotidia), branch `main`, consultada em leitura.
Escopo: Android primeiro, aplicativo individual, livre, sem infraestrutura própria.

## 1. Resumo executivo

O Cotidia deve continuar sendo um diário e organizador de aprendizagem pessoal, não uma rede social. A arquitetura proposta é Flutter/Dart + Drift/SQLite + Riverpod. A mudança elimina servidor, autenticação, autorização multiusuário, catálogo compartilhado, desafios entre amigos, feed, seguidores, notificações push, filas offline de sincronização, moderação e administração web. O usuário abre a aplicação e começa a estudar imediatamente.

O produto preserva biblioteca de recursos de estudo, organização em coleções e seções, cronômetro e sessões, tópicos, anotações, consultas entre recursos, cartões, Leitner, hábitos, metas, prazos, estatísticas e portabilidade. Consultas bibliográficas externas e capas são opcionais. Não haverá sincronização automática entre dispositivos na primeira versão, nem Firebase, Django embarcado, API REST, WebView ou servidor HTTP local.

**Recomendação original (já implementada):** criar um repositório separado `profsergiocosta/cotidia-flutter`, com a licença e atribuições do projeto original preservadas. Não criar ou modificar repositórios nesta etapa. A versão Django continua disponível para quem desejar hospedá-la. O acesso ao código permitiu examinar os models e módulos centrais, não executar os testes nem auditar todas as rotas ou dependências.

## 2. Evidências e diferença entre documentação e código

A análise utilizou o [README](https://github.com/profsergiocosta/cotidia), a [árvore tracker](https://github.com/profsergiocosta/cotidia/tree/main/tracker) e os arquivos [models.py](https://github.com/profsergiocosta/cotidia/blob/main/tracker/models.py), [portabilidade.py](https://github.com/profsergiocosta/cotidia/blob/main/tracker/portabilidade.py), [servicos.py](https://github.com/profsergiocosta/cotidia/blob/main/tracker/servicos.py), [estudo.py](https://github.com/profsergiocosta/cotidia/blob/main/tracker/estudo.py), [cartoes.py](https://github.com/profsergiocosta/cotidia/blob/main/tracker/cartoes.py), [revisao.py](https://github.com/profsergiocosta/cotidia/blob/main/tracker/revisao.py) e [colecoes.py](https://github.com/profsergiocosta/cotidia/blob/main/tracker/colecoes.py). O último commit mostrado no arquivo models.py foi `f0301f7577609c9c9f9f5c95be87bb56d4f7ddfd`, de 25/12/2026, referente ao ADR 0133; não é necessariamente o HEAD do repositório.

Constatações que afetam o planejamento:

- `Item` contém os dados bibliográficos do catálogo; `Registro` representa a relação pessoal com o recurso. A unicidade atual é usuário + item.
- Tese e dissertação são um único tipo no código, com `grau` mestrado/doutorado. Prática é um tipo sem conclusão obrigatória.
- O README ainda descreve trilhas/projetos e situações próprias; os models atuais, após ADR 0059, têm coleção sem tipo e entrada com nota contextual, não um campo de situação. Arquivos antigos são convertidos.
- O código mais recente também contém `Referencia`, `Consulta`, marcos de seção, marca Produzindo, prática especial Revisão de cartões e fila de envios de revisão (ADR 0133). A PWA atual oferece algum uso sem rede, mas não substitui um banco local autônomo.
- O backup JSON v1 não contém todos os campos/tabelas. Não se deve prometer restauração integral do banco Django a partir dele.
- O repositório é AGPL-3.0. Preservar avisos de autoria e licença nos arquivos adaptados e documentar a origem das regras e testes.

## 3. Inventário dos models Django e destino

Nomes Flutter abaixo são propostas, não classes já existentes. Identificadores e enums em português ajudam a manter a correspondência com o original.

| Model Django | Relações e responsabilidade | Destino Flutter |
|---|---|---|
| User (Django) | dono dos dados | Remover integralmente |
| Autor | criador opcional, chave única, ORCID | Autores; sem criado_por |
| Veiculo | categoria, chave única, site | Veiculos; sem criado_por |
| Item | onde/editora -> Veiculo, DOI/ISBN únicos, metadados, capa | Itens; unir Registro na primeira versão |
| Autoria | Item N:M Autor, com ordem | Autorias; FK item/autor, ordem |
| Referencia | origem Item, alvo Item opcional, DOI/texto, ordem/origem | Referencias; manter grafo bibliográfico local |
| Topico | nome único, várias relações N:M | Topicos |
| Registro | User + Item, status, notas, avaliação, progresso, meta semanal, prazo, arquivado, produção | Campos incorporados em Itens; sem usuário/visibilidade |
| Desafio | proponente/convidado e registros opcionais | Remover |
| Indicacao | de/para User, item e estado | Remover |
| Seguir | seguidor/seguido | Remover |
| Colecao | User e registros via Entrada | Colecoes, sem usuário/visibilidade |
| Secao | Colecao 1:N; nome, ordem, ate | Secoes |
| Entrada | Colecao N:M Registro, seção opcional, posição e nota | EntradasColecao, usando itemId |
| Consulta | de Registro, para Registro opcional ou link solto, nota | Consultas; preservar separadamente das referências |
| Sessao | N:1 Registro; data, minutos, nota, posição, início | Sessoes, FK itemId |
| Cronometro | User 1:1; Registro, início, pausa, foco, nota | CronometroAtivo (singleton) |
| Assinatura | endpoint/chaves Web Push, usuário | Remover; avisos agendados no Android |
| MetaEstudo | singleton por User (dias/minutos) | MetaGeral (singleton) |
| MetaRecorte | por tipo ou coleção, dias/minutos | MetasRecorte (FK coleção ou tipo explícito) |
| Cartao | Registro opcional, N:M Topico, chave, frente/verso/contexto, Leitner | Cartoes e CartaoTopicos |
| MetaAnual | ano + tipo + quantidade | MetasAnuais |
| Perfil | preferências, interesses, visões, autoria, controle social, registro_revisao | Preferencias; reter só preferências pessoais, interesses, revisão e (se desejado) autor próprio |
| AceiteTermo | histórico de aceite de turma/conta | Remover |
| EnvioRevisao | chave de envio idempotente da PWA, usuário | Remover fila remota; usar transação e identificador de operação local |

Enums observados: TipoItem, Status, Visibilidade, CategoriaVeiculo, Grau, Medida, TipoMeta. Visibilidade deixa de existir no domínio novo. Enums de desafio, indicação e constância pública também deixam de existir.

### 3.1. Por que unir Item e Registro?

No Django, diversos usuários registram a mesma obra de catálogo. No Flutter cada instalação tem um único dono, portanto a relação Item:Registro dos itens da biblioteca é 1:1. Unir reduz joins, duplicação de identificadores, interfaces e complexidade de exclusão. A entidade Itens passa a ser recurso pessoal com metadados e acompanhamento. Preserva-se a normalização para autores, veículos, tópicos e coleções.

**Exceção:** referências bibliográficas a obras não presentes na biblioteca precisam continuar existindo sem criar falsos registros de estudo. Recomenda-se `Referencias` com alvo opcional e DOI/texto; quando o recurso citado for cadastrado, religa-se. Se futuramente houver exigência de catálogo local com muitos recursos não registrados, voltar à separação Obras/Registros será justificável. Não é necessária no MVP.

### 3.2. Matriz de funcionalidades

| Funcionalidade | Prioridade | Observação |
|---|---|---|
| Cadastro manual, edição, status, avaliação, tópicos, arquivamento | MVP | Funciona em modo avião desde o primeiro acesso |
| Busca e filtros, lista, estante | MVP | Capas locais ou geradas; tabela/kanban depois |
| Coleções, seções, ordem, nota contextual, prazos | MVP | Sem distinção rígida trilha/projeto |
| Cronômetro, lançar/editar/excluir sessão | MVP | Recuperação após encerramento do processo |
| Anotações Markdown e diário de sessões | MVP | Sem HTML executável e imagens remotas automáticas |
| Cartões, tópicos, rodada Leitner | MVP | Revisão sem rede |
| Metas semanais, hábitos, ofensiva, calendário | MVP | Resultados derivados de sessões |
| Importação v1, backup nativo, restauração | MVP | Testar antes de liberar para usuários |
| Integração revisão como prática/sessão diária | MVP completo | Evitar contagem dupla |
| Prazos, previsão, metas por recorte/anuais, gráficos | v1.1 | Manter dados desde o MVP, completar visualização depois |
| Referências e consultas, Produzindo e autoria pessoal | v1.1 | Não confundir bibliografia com atividade social |
| ISBN/DOI/oEmbed/capas oficiais | v1.1 | Acesso opcional por ação explícita |
| Markdown, BibTeX, RIS, Anki, CSV, ICS (exportar) | MVP Markdown/CSV; demais v1.1 | Reimplementar formatos existentes |
| Importar outros apps (BibTeX, RIS, Anki) | v1.2 | Parser com limites e testes |
| Compartilhar texto de outro app para criar cartão | v1.2 | Android Sharesheet, sem backend |
| Espelho Obsidian, desktop multiplataforma | Futuro | Não reproduzir sincronização de SQLite por nuvem |
| Feed, pessoas, amigos, ranking, indicações, desafios, perfil público, avaliações agregadas, turmas/admin/MCP remoto | Fora do escopo | Remover, não ocultar por flag |

## 4. Arquitetura de destino

```mermaid
flowchart TD
  UI["Flutter: telas e widgets"] --> RP["Riverpod: providers e controllers"]
  RP --> S["Serviços de domínio Dart"]
  RP --> R["Repositórios locais"]
  S --> R
  R --> DAO["Drift DAOs"]
  DAO --> DB[("SQLite privado")]
  S --> AND["Android: notificações, arquivos, compartilhamento"]
  S -. "sob demanda, opcional" .-> API["Crossref / Open Library"]
```

A UI nunca depende de uma chamada externa. Domínio contém funções puras (ex.: calcular ofensiva, atualizar cartão), orquestração e invariantes; repositórios encapsulam queries/mutações. Drift é o único estado persistente; Riverpod injeta instâncias e propaga resultados reativos, sem espelhar manualmente o banco. Evitar abstrações com uma interface e um use case para cada CRUD; introduzi-las quando houver mudança real de implementação, integração ou testes.

### 4.1. Dependências

- `flutter_riverpod`, `drift`, `drift_dev` e `build_runner`; versões compatíveis fixadas em pubspec.lock. Drift nativo em isolate com NativeDatabase.createInBackground; verificar requisitos da versão adotada (nas versões >= 2.32 o suporte nativo não requer o pacote antigo sqlite3_flutter_libs).
- `path_provider`, `path`, `uuid`, `intl`, `go_router` ou Navigator para menu simples.
- Renderizador Markdown mantido e com HTML/imagens remotas desativados; biblioteca de gráficos somente quando necessário.
- `file_picker` ou plugin que implemente Storage Access Framework para abrir/criar documentos; confirmar suporte de escrita por URI no Android.
- `flutter_local_notifications` e timezone quando houver agendamento; não depender de permissões exatas para o correto funcionamento do relógio.
- `http` opcional para metadados. Sem chaves obrigatórias, sem analytics, sem serviços de crash reporting por padrão.
- Testar e fixar versões no início do desenvolvimento, não assumir que todo plugin é estável/compatível com futuro target SDK.

## 5. Esquema lógico Dart/Drift

PKs propostas: UUID texto, gerados uma vez e persistidos. Menor custo de portabilidade e restauração que IDs autoincrementais entre instalações. Sem user_id. Datas civis `YYYY-MM-DD` texto com comparação lexicográfica; instantes UTC em DateTime Drift (configurar precisão e converter explicitamente). Campos opcionais ausentes são NULL, distinguir zero de ausência. Enum persistido como string estável do legado, nunca por índice. Normalizar strings e validar URLs com esquema HTTP(S).

| Tabela | Campos principais, chaves e restrições |
|---|---|
| itens | id PK; tipo, grau, titulo, ano, doi UNIQUE nullable, isbn UNIQUE nullable, paginasTotal, url, ondeId/editoraId FK nullable, tituloObra, volume, numero, paginas, edicao, capaLocal, corCapa, referenciasBuscadasEm; status, avaliacao nullable 0..5, notas, posicao, total, medida, iniciadoEm, concluidoEm, metaSemanal nullable 1..7, terminarAte, arquivado, producao, criadoEm, atualizadoEm |
| autores | id PK, nome, sobrenome, chave UNIQUE, orcid, criadoEm |
| veiculos | id PK, nome, categoria, chave UNIQUE, site, criadoEm |
| autorias | itemId FK, autorId FK, ordem; PK composta itemId/autorId; índice itemId/ordem |
| referencias | id PK, itemId FK, alvoId FK nullable, doi, texto, ordem, origem (crossref/manual), criadoEm; CHECK alvoId != itemId quando não nulo |
| topicos | id PK, nome UNIQUE; decidir normalização compatível com o legado |
| item_topicos | itemId FK, topicoId FK; PK composta |
| colecoes | id PK, nome, descricao, criadoEm, atualizadoEm; evitar nomes ambíguos na importação |
| secoes | id PK, colecaoId FK, nome, ordem, ate; índice coleção/ordem |
| entradas_colecao | id PK, colecaoId FK, secaoId FK nullable, itemId FK, ordem, nota, adicionadaEm; UNIQUE coleção/item; validar que seção pertence à mesma coleção na transação |
| consultas | id PK, deItemId FK, paraItemId FK nullable, url, titulo, nota, criadaEm; impedir auto-consulta; destino ou URL obrigatórios; índice único parcial para par de itens; links deduplicados por origem/URL na importação |
| sessoes | id PK, itemId FK, data civil, minutos, nota, posicao nullable, inicioUtc nullable, criadaEm; índice (itemId,data), data |
| cronometro_ativo | id=1 PK singleton, itemId FK, inicioOriginalUtc, inicioTrechoUtc nullable, segundosAcumulados, pausadoEm nullable, focoMinutos nullable, nota, operationId UNIQUE; rescrever estado em cada ação |
| meta_geral | id=1 PK, tipo dias/minutos, valor (default 4) |
| metas_recorte | id PK, tipoItem nullable ou colecaoId FK nullable (exclusão mútua), tipo, valor, criadoEm; unicidade parcial de cada recorte |
| metas_anuais | id PK, ano, tipoItem (''=geral), quantidade; UNIQUE ano/tipoItem |
| cartoes | id PK, itemId FK nullable, frente, verso, exemplo, referencia, chave UNIQUE, criadoEm, atualizadoEm, revisadoEm, caixa 0..6, proximaRevisao civil nullable |
| cartao_topicos | cartaoId FK, topicoId FK; PK composta |
| preferencias | id=1 PK, interesses, nome opcional, visoesJSON, ocultarProximosPassos, avisarCronometro, registroRevisaoId nullable, autorProprioId nullable, tema e lembretes |
| importacoes | id PK, hashArquivo UNIQUE opcional, formato, versao, importadoEm, resumo |
| origens_importadas | origemId, entidade, chaveEstavel, idLocal; unicidade origem/entidade/chave quando houver origem confiável |

Proposta inicial de 19 tabelas de produto e duas auxiliares de importação (21 no total, contando as linhas acima). Não é necessário implementar todas no primeiro incremento. Respeitar FK: ao excluir item, excluir sessões e junções dependentes, preservar cartões com itemId nulo; excluir coleção não exclui itens; excluir seção deixa suas entradas sem seção; alvo de referência excluído fica nulo; autor referenciado não deve ser excluído sem desligar a autoria; veículo pode ficar nulo. Excluir consulta nos dois sentidos se o item for excluído, como no original. Metas de coleção devem ser removidas junto da coleção. Limpar ponteiros de preferências quando seus alvos forem removidos. Preferir arquivamento à exclusão e confirmação explícita para histórico.

Ativar `PRAGMA foreign_keys=ON` em cada conexão, testar FK e índices. Migrações Drift versionadas: schemaVersion começa em 1, snapshots de esquema no Git e testes de upgrade. Mutações compostas em transações. Backups por snapshot consistente, não copiar SQLite em uso ignorando WAL.

### 5.1. Exemplo de Drift (recorte ilustrativo, não compilado)

```dart
import 'package:drift/drift.dart';

class Itens extends Table {
  TextColumn get id => text()();
  TextColumn get titulo => text().withLength(min: 1, max: 500)();
  TextColumn get tipo => text().withDefault(const Constant('outro'))();
  TextColumn get status =>
      text().withDefault(const Constant('quero_estudar'))();
  TextColumn get notas => text().withDefault(const Constant(''))();
  TextColumn get doi => text().nullable().unique()();
  TextColumn get isbn => text().nullable().unique()();
  IntColumn get posicao => integer().nullable()();
  IntColumn get total => integer().nullable()();
  TextColumn get medida => text().withDefault(const Constant(''))();
  BoolColumn get arquivado => boolean().withDefault(const Constant(false))();
  DateTimeColumn get criadoEm => dateTime()();
  DateTimeColumn get atualizadoEm => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

class Sessoes extends Table {
  TextColumn get id => text()();
  TextColumn get itemId =>
      text().references(Itens, #id, onDelete: KeyAction.cascade)();
  TextColumn get data => text().withLength(min: 10, max: 10)();
  IntColumn get minutos => integer()();
  TextColumn get nota => text().withDefault(const Constant(''))();
  IntColumn get posicao => integer().nullable()();
  DateTimeColumn get inicioUtc => dateTime().nullable()();
  DateTimeColumn get criadaEm => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}
```

As demais colunas, CHECK e índices devem ser acrescentados antes da implementação. Limites de datas e estados ficam na camada de domínio e, quando possível, também nas constraints. Necessário compatibilizar sessões legadas de até 1440 min (o importador Django aceita), embora o lançamento normal limite 720.

## 6. Regras de negócio que precisam ser portadas

### 6.1. Biblioteca e progresso (servicos.py, models.py)

- Tipos estáveis: artigo, livro, capitulo, tese, curso, video, palestra, podcast, documentacao, repositorio, pratica, outro. Grau separado para tese. Enums de status: quero_estudar, estudando, pausado, concluido.
- Rótulos visuais neutros Quero fazer / Em andamento / Em espera / Concluído. `pausado` é status do item, distinto de pausa do cronômetro.
- Primeira transição para status diferente de quero_estudar preenche início se ausente. Concluir preenche data e posição = total quando informado. Reabrir limpa conclusão. Não inventar datas na importação só por usar o serviço CRUD.
- Total positivo, progresso dentro do total e não negativo. Percentual força total 100. Total inexistente => percentual desconhecido; sem posição e com total => 0%. Exibição conforme medida: padrão por tipo (páginas, aulas, minutos, seções etc.), Kindle, capítulos/unidades. Livro web sem ISBN, total de páginas ou domínio de catálogo usa capítulos. Cuidado com arredondamento Python: ties-to-even vs round do Dart.
- Datas de início/conclusão não futuras e conclusão >= início; prazo pode permanecer vencido, novo prazo passado rejeitado no serviço atual. Meta por item de 1 a 7 dias. Arquivar é independente do status, histórico e relações. Produzindo é um marcador; concluído vira Produzido.
- Deduplicar DOI normalizado e ISBN-13 normalizado; URLs e títulos exigem cautela. Preservar ordenação de autores e chaves derivadas (normalizacao.py a conferir em detalhe). Referências de DOI sem alvo são ligadas a itens cadastrados depois. Não excluir dados se completar metadados falhar.

### 6.2. Sessões e cronômetro (estudo.py)

- Sessão lançada à mão de 1..720 minutos, data não futura, nota de até 2000 caracteres. Início UTC pode estar ausente. Registrar sessão move quero_estudar para estudando, atualiza a posição quando informada e guarda a data mais antiga de início.
- Edição de sessão muda horário nominal se mudar dia (perde horário original). Atualiza posição do registro quando informada e modificada, conforme lógica existente. Excluir sessão não recalcula automaticamente a posição do recurso; documentar.
- Apenas um cronômetro ativo. Estados: inexistente -> rodando -> pausado -> rodando; salvar ou descartar. Foco 25 min, pausa 5 min; blocos adicionais somam 25. Fora do foco, avisar após 2 h como possível esquecimento; confirmar minutos antes de salvar.
- Persistir instantes e segundos ativos na base, não incrementar contador no widget como fonte de verdade. Timer visual apenas atualiza UI. Ao pausar, acumular delta; retomar cria novo início de trecho. Persistir nota enquanto digita (debounce + flush em ações). Ao reabrir após processo morto, reconstruir pelo banco, tratar relógio retrocedendo e pedir revisão de duração quando incongruente.
- Salvar sessão e avançar o item + remover cronômetro em uma transação; operationId protege contra dois toques e callbacks repetidos. O singleton deve ser global, não depender da tela. Usar notificação local quando permitido; não prometer avisos pontuais se o sistema bloquear. Force-stop pode cancelar notificações; reconstruir ao reabrir. Não manter serviço em primeiro plano por padrão; avaliar se ações na notificação o exigem. Testar tela apagada, Doze, permissão negada, reinício e interrupção.

### 6.3. Hábitos, metas e estatísticas (estudo.py)

- Semana segunda a domingo; dias distintos com sessão contam uma vez. Meta geral default 4 dias; alternativa minutos por semana. Validar dias 1..7 e minutos até 10080. Metas por tipo ou coleção: até 5 recortes além da geral, e metas por item. Evitar dupla contagem no total geral quando item pertence a várias coleções; estatísticas por coleção são recortes, não parcelas mutuamente exclusivas.
- Ofensiva é de **semanas**, não dias. Semana atual incompleta não quebra sequência; só incrementa quando atinge meta. Maior ofensiva conforme horizonte original (104 semanas).
- Força do hábito: média móvel exponencial com peso 0,25 da razão semanal (cap em 1), iniciada do zero, horizonte de 26 semanas segundo função original; semana corrente só entra quando cumprida. Rótulos >=70 firme, >=40 em formação, demais começando.
- Gerar calendário 365 dias, semana atual, minutos por item/tópico/coleção e histórico de sessões usando SQL agregado. Meta anual por ano e tipo, quantidade 1..1000, ano 2000..2100. Conclusões no ano contam para a meta.
- Previsão de ritmo usa pelo menos 3 sessões com posição e intervalo de 7 dias conforme constantes do código; copiar algoritmo integral e casos de teste antes de implementar. Prazos de item e seção, destacar vencidos e próximos. Manter o mesmo comportamento de histórico versus meta atual; só criar metas com vigência histórica se explicitamente desejado.

### 6.4. Cartões (cartoes.py) e revisão como hábito (revisao.py)

- Frente obrigatória, verso e contexto opcionais, item de origem opcional, tópicos, referência textual. Chave única: lower + espaços normalizados, até 500 caracteres. Campo frente no model 1000, importador v1 limita 500 (validar divergência). Não apagar cartões ao apagar item.
- Leitner: caixa 0 nova ou falha; acerto incrementa até 6 e agenda hoje + [1,3,7,16,35,60][caixa-1]. Erro volta caixa 0 e vence hoje. Resposta mais antiga/igual à última é ignorada quando timestamp fornecido. Filtros por item/tópico/texto, rodadas de até 20; vencidos primeiro por data, novos por criação. Revisão antecipada opção explícita; persistir caixa e próxima data após cada resposta.
- Criar prática especial Revisão de cartões no primeiro registro de tempo. Somar minutos a uma sessão diária (não lançar manualmente, mas permitir editar a sessão existente). Tempo ativo mínimo 30s, teto por rodada 7200s; arredondar ao minuto, teto 720min/dia. Não contar tempo em duplicidade enquanto outro cronômetro está rodando; se pausado, permitir. Nota automática com contagem distinta de cartões do dia e até cinco tópicos, respeitar nota editada. Para falha/reabertura, persistir operação de fechamento de rodada e idempotência local; não recriar fila de rede.
- Revisar com relógio injetável: cálculos por data civil local, sem somar exatamente 24h a instantes UTC em vez de dias civis.

### 6.5. Coleções, consultas, referências

- Uma coleção tem vários recursos e um recurso pode estar em várias coleções. Entrada pertence a no máximo uma seção da mesma coleção e leva nota contextual própria; garantir identidade e ordenação transacional.
- Seção tem marco de conclusão opcional. Ordenar primeiro entradas sem seção (compatibilidade com código), depois seções e entradas ordenadas. Mudar seção/reordenar não altera o item nem o histórico. Progresso de seção/coleção deriva dos estados dos itens; copiar cálculo exato de colecoes.py no incremento correspondente.
- `Referencia` é ligação bibliográfica entre obras (origem manual ou Crossref, alvo opcional), `Consulta` é a ligação pessoal de estudo (recurso ou link). Preservar ambos. Não copiar serviços dependentes de visibilidade ou catálogo público.
- Manter páginas locais de autores/veículos e autoria do usuário como filtro bibliográfico apenas se úteis. Não replicar perfil público.

## 7. Riverpod e estrutura feature-first

```
lib/
  main.dart
  app/
    app.dart
    router.dart
    theme.dart
  core/
    database/
      app_database.dart
      tables/
      daos/
      migrations/
    domain/
      local_date.dart
      clock.dart
      validation.dart
    platform/
      notifications.dart
      documents.dart
    providers.dart
  features/
    inicio/
      presentation/
    biblioteca/
      domain/          # enums, regras de progresso e identidade bibliográfica
      data/            # repositório e mapeamento de queries
      presentation/   # telas, filtros e controller
    colecoes/
    estudo/            # timer, sessões, diário
    cartoes/           # Leitner, rodadas, exportação
    progresso/         # consultas agregadas, metas, hábitos, gráficos
    referencias/
    portabilidade/     # codecs v1/nativo, plano de importação
    configuracoes/
test/
  domain/
  database/
  migrations/
  import/
    fixtures/
  widgets/
integration_test/
docs/
  adr/
  arquitetura.md
  formatos/
```

Providers sugeridos:
- databaseProvider (instância única, fecha ao encerrar container); bibliotecaRepositoryProvider; estudoRepositoryProvider; cartaoRepositoryProvider.
- bibliotecaProvider(filtro) / colecoesProvider / agendaHojeProvider: StreamProvider consumindo watch() do Drift; invalidar por troca de data e retorno ao primeiro plano.
- timerProvider: controlador singleton (AsyncNotifier ou Notifier), persistência delegada a serviço e stream de cronômetro; relógio visual isolado para não reconstruir toda a árvore.
- revisaoController: estado da rodada e eventos de resposta; serviço transacional grava antes de exibir próximo cartão.
- importacaoController: lê/valida, exibe plano/avisos, confirma transação, mostra resumo.
- progressProvider(recorte,periodo): SQL agregado reativo, nunca carregar todas as sessões apenas para calcular gráfico.

Exemplo de composição:
```dart
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final bibliotecaRepositoryProvider = Provider<BibliotecaRepository>((ref) {
  return BibliotecaRepository(ref.watch(appDatabaseProvider));
});

final itensProvider = StreamProvider<List<ItemResumo>>((ref) {
  return ref.watch(bibliotecaRepositoryProvider).observarItens();
});
```
Trecho conceitual: classes serão definidas depois; não código executado ou compilado nesta análise.

## 8. Portabilidade de dados: ponto crítico da migração

### 8.1. Contrato real Django v1 (portabilidade.py, ADR 0018 e 0042)

Marcador `formato: "academic-tracker"`, `versao: 1` (não alterar retroativamente para cotidia). Limite atual 5 MiB e 20 mil elementos por lista genérica, com limites menores por campo/entidade. O arquivo tem `exportado_em`, `usuario`, `escopo` (tudo/colecoes), `perfil`, `meta`, `metas_recorte`, `seguindo`, `itens`, `registros`, `sessoes`, `colecoes`, `consultas`, `cartoes`.

```json
{
  "formato": "academic-tracker",
  "versao": 1,
  "exportado_em": "2026-12-27T12:00:00-03:00",
  "usuario": "exemplo",
  "escopo": "tudo",
  "perfil": null,
  "meta": {"tipo": "dias", "valor": 4},
  "metas_recorte": [],
  "seguindo": [],
  "itens": [
    {"ref": "i1", "titulo": "Introdução a RDF", "tipo": "livro",
     "autores": [], "ano": 2025, "paginas_total": 120}
  ],
  "registros": [
    {"item": "i1", "status": "estudando", "topicos": ["RDF"],
     "total": 120, "posicao": 30, "medida": "paginas",
     "notas": "Rever triplas.", "visibilidade": "privado"}
  ],
  "sessoes": [
    {"item": "i1", "data": "2026-12-26", "minutos": 25,
     "nota": "Introdução", "posicao": 30, "inicio": null}
  ],
  "colecoes": [
    {"nome": "Web semântica", "descricao": "", "secoes": [
      {"nome": "Fundamentos", "ordem": 0, "ate": null}
    ], "entradas": [
      {"item": "i1", "secao": "Fundamentos", "ordem": 0, "nota": "Primeira leitura"}
    ]}
  ],
  "consultas": [],
  "cartoes": [
    {"frente": "O que é uma tripla RDF?", "verso": "Sujeito, predicado e objeto.",
     "exemplo": "", "referencia": "", "item": "i1", "topicos": ["RDF"],
     "caixa": 2, "proxima_revisao": "2026-12-29"}
  ]
}
```
Exemplo sintético ilustrativo; não exportação real. Refs i1, i2... são locais ao arquivo, nunca IDs estáveis entre backups. `itens` guarda autores ordenados com nome/sobrenome/orcid e veículos como objetos nome/categoria; registros têm acompanhamento, tópicos e timestamps. Sessão aponta para ref de item; coleção resolve seção pelo nome; consultas usam de/para refs ou URL. Cartão pode não ter item. A caixa e próxima revisão entram apenas em exportação completa e quando há próxima revisão.

### 8.2. Mapeamento e perdas

| Campo/tabela | Política de migração |
|---|---|
| itens + registros | unir, cruzando item.ref e registro.item; preservar metadata, posição, status, notas |
| autores, onde, editora, topicos | normalizar e criar/reutilizar; preservar ORCID quando disponível |
| sessoes | manter data, minutos, nota, posição e início; mapear por ref |
| colecoes, secoes, entradas | reconstituir por nome e referência; preservar ordem e marco |
| consultas | mapear ambas as pontas ou link HTTP(S); ignorar auto-consulta com aviso |
| cartoes | criar por chave normalizada; conservar Leitner se presente; origens opcionais |
| meta, metas_recorte | manter quando disponíveis; recorte coleção por nome |
| perfil | importar nome/interesses se desejado, como preferências; não criar login |
| usuario, seguindo, visibilidade, visibilidade_padrao, bio pública | conjunto social não será importado; somente contar ignorados na prévia |
| legado dissertacao | tese + grau mestrado |
| legado abandonado | pausado + arquivado |
| legado situacao = em_uso/descartada | nota contextual com indicação da situação, conforme importador antigo |

O exportador v1 consultado **não inclui** metas anuais, referências bibliográficas, produção, cronômetro ativo, vínculo explícito da prática de revisão, revisado_em dos cartões, capa/cor de capa, timestamps de criação dos cartões e sessões, preferências completas. Site de veículo também não é exportado. Portanto, oferecer relatório de perdas e recomendação de guardar o backup integral Django; não supor que um JSON permite recuperar esses dados. Reconhecer a prática Revisão de cartões por título/tipo apenas como candidato com confirmação, pois não há identificador. Importar caixa/data sem inventar revisão anterior. Exportação parcial de coleções não inclui perfil, meta e agenda dos cartões; importador não deve zerar dados existentes.

### 8.3. Pipeline

1. Usuário escolhe arquivo pelo seletor de documentos. Limitar bytes antes de decodificar. UTF-8, JSON estrito, validar envelope/versionamento, tipos, refs duplicadas/órfãs, limites por entidade e links HTTP(S); datas ISO validáveis. Não executar código nem baixar links automaticamente.
2. Decodificar DTOs LegacyV1 e construir plano totalmente local (sem gravar) com novos, existentes, conflitos, ignorados e avisos. Se houver dados incompatíveis, abortar ou pedir resolução explícita. Se item referenciado não tiver registro, criar acompanhamento padrão, como importador antigo.
3. Deduplicação: ISBN-13 normalizado, DOI normalizado, URL quando seguro, depois título sem diferenciar caixa + metadados/autor. Nunca mesclar identificadores bibliográficos contraditórios em silêncio. No v1, coleção pelo nome sem diferenciar caixa, seção pelo nome dentro da coleção; cartões pela chave de frente. Sessões legadas usam identidade registro/data/minutos/nota no Django (perde distinção entre sessões iguais). Proposta: usar essa identidade como candidato, considerar posição/início e multiplicidade do lote, preservar sessões distintas quando possível; mostrar ambiguidade no plano. Hash de arquivo evita reprocessar cópia exata, mas não resolve exportações sucessivas.
4. Confirmar => repetir/verificar plano contra a versão atual dos dados e aplicar em uma única transação: autores/veículos/tópicos, recursos, coleções/seções, entradas, sessões, consultas, cartões, metas. Não atualizar existentes por padrão; evitar serviço de sessão que sobrescreve progresso importado. Preencher preferências/metas só quando não configuradas; não sobrescrever automaticamente a meta default em instalação usada. Preview não altera o banco. Erro provoca rollback.
5. Sumário pós-importação, incluindo incompatibilidades, conflitos e campos sociais descartados. Testar importação repetida, parcial e de backups com registros sem identificadores. Exportar o formato nativo antes de manutenção.

### 8.4. Formato de backup nativo

Manter leitor v1 indefinidamente enquanto necessário. Propor novo envelope `formato: "cotidia-offline", versao: 1` separado de `schemaVersion` do banco, com UUIDs, objetos de todas as entidades pessoais e metadados da aplicação (sem token). Preservar metas anuais, produção, referências, agenda completa dos cartões, preferências e sessões. Exportar backup consistente e legível via SAF; usar JSON e opcionalmente ZIP com manifest e capas em evolução posterior (limites de tamanho/ZIP traversal, nunca executar). Registrar timezone/versão. Definir schema JSON documentado.

Backup nativo permite restaurar em banco vazio (modo preferencial) e mesclar em instalação existente (UUID, não sobrescrever, relatório de conflito). Cronômetro ativo: excluir do backup padrão com aviso, ou incluir snapshot identificado e pedir confirmação antes de recuperar. Definir política explícita; não duplicar sessões após restaurar. Oferecer exportação `academic-tracker` v1 como compatibilidade opcional para retorno ao Django, informando perdas; não afirmar reversibilidade perfeita. Não usar arquivo SQLite do servidor como formato público.

## 9. UX Android e armazenamento

Barra inferior: Início | Biblioteca | Cartões | Progresso; configurações acessíveis no topo. Biblioteca alterna Itens e Coleções. Detalhe de item: Estudo | Anotações | Cartões | Detalhes (referências/consultas quando disponíveis). Início mostra hábitos pendentes/feitos, prazos, cartões para revisão, continuar e semana. Cronômetro ativo em faixa persistente. Priorizar lista, estante, modo escuro e telas vazias com ações claras; não reproduzir menus sociais. Usar strings pt-BR e sem login/boas-vindas obrigatórias. Acessibilidade: TalkBack, escala de fontes, contraste e alvos de toque.

Base SQLite em diretório interno privado do app, dados não enviados a servidor. Android pode realizar backup automático: decidir/configurar regras para excluir dados pessoais do Auto Backup se a promessa for armazenamento exclusivamente local; informar ao usuário. SQLite não é criptografado por padrão; a proteção depende do sandbox e bloqueio do dispositivo. Opcionalmente criptografia local futura. Backup manual sempre fora do sandbox pela escolha do usuário (SAF); desinstalação pode apagar a base. Avisar e exportar antes da exclusão/reinstalação. Backup em Drive/Dropbox só se a pessoa escolher o arquivo; não sincronização automática ou banco aberto em pasta compartilhada. Capas offline em cache local, fallback cor/título.

## 10. Implementação incremental (estimativas de esforço indicativas)

Estimativa de planejamento, não prazo contratado: 12–20 semanas de trabalho solo parcial para MVP completo, variando muito conforme experiência Flutter e qualidade dos testes; paridade avançada acrescenta 4–8 semanas ou mais. Dividir em PRs e entregas verificáveis. Não bloquear por design completo.

| Fase | Trabalho | Critério de aceite |
|---|---|---|
| 0 — Congelar contrato (1 semana) | Fixar commit referência, ADR, inventário das rotas e testes Python; gerar fixtures sintéticas exportadas da versão Django (v1 completo/parcial/antigo), verificar regras não lidas integralmente | Fixtures aprovadas, matriz de dados e lacunas definida |
| 1 — Fundação (1–2 sem) | Flutter Android, CI, tema, roteamento, Drift schema, FK, providers, relógio injetável, migração e exportação nativa mínima | Instalar APK sem conexão, gravar/ler depois de reiniciar |
| 2 — Biblioteca (2–3 sem) | Itens, autores, veículos, tópicos, busca/filtros, listas, status, progresso, notas; protótipo importador v1 | Criar/editar e importar livros/artigos/práticas; testes de status, FK e compatibilidade |
| 3 — Coleções e portabilidade (2–3 sem) | Coleções e seções, ordem, notas, prazos; importação completa dos dados suportados com prévia/rollback; exportação nativa | Importação repetida não duplica; restauração conserva relações; casos ambíguos explícitos |
| 4 — Estudo (2–3 sem) | Sessões, cronômetro, foco, diário, Android lifecycle e notificações | Primeiro plano, tela apagada e processo morto; sem perda/duplicação ao salvar |
| 5 — Cartões (2–3 sem) | CRUD, filtros, Leitner, prática de revisão, importação/exportação cartão, gestão de rodadas | Casos dos seis intervalos, falha, filtros, repetição e ausência de contagem dupla |
| 6 — Progresso e beta (2–4 sem) | Hoje, meta geral, hábitos/ofensiva/calendário, acabamento, testes e APK | Fluxo completo em modo avião; teste em dispositivos Android reais; exportar/restaurar backup |
| 7 — Paridade incremental | Metas recortadas/anuais, gráficos, previsões, referências/consultas, exportadores avançados, compartilhamento, metadados opcionais | Uma entrega por funcionalidade, sem regressões offline |

Ordem importante: preparar o contrato de importação antes do CRUD e ter importador completo e backup antes de distribuir. Criar tabelas de dados de funções futuras ou importer staging com aviso (nunca perder dados silenciosamente). Se esforço for menor, cortar metadados externos/estante elaborada e gráficos primeiro, não persistência/backup, cronômetro e revisão.

## 11. Testes e qualidade

- Unitários: normalização DOI/ISBN/autores/tópicos; transições, datas, percentuais, força e ofensiva, Leitner, previsões e metas. Fixar relógio/datas; bordas segunda/domingo, ano bissexto, virada de ano, fuso alterado, nota vazia.
- Golden tests de paridade baseados nos testes Python e fixtures do original; comparar resultados esperados, não comparar interfaces pixel a pixel. Testar arredondamento 0.5 (Python/Dart).
- Drift in-memory e arquivo real: FK, índices, CASCADE/SET NULL, constraint única, atomicidade, migrações e recuperação após falhas, backup consistente. Testar com muitas sessões/itens/cartões (até 20k entidades), filtros paginados, medição de latência e memória em telefone modesto.
- Importador: JSON inválido, excesso de tamanho, refs inválidas/duplicadas, antigos dissertacao/abandonado, parcial, dados ausentes, unicode, links inválidos, conflitos DOI/ISBN, sessão idêntica legítima, mesmo backup duas vezes, rollback após falha intermediária, exportação/restore nativo.
- Integração Android: instalar APK, modo avião do primeiro acesso até uso completo, permissões negadas, desligar tela, voltar do background, matar processo, retomar cronômetro, mover datas, app upgrade, arquivo em SAF, compartilhar para outro app, desinstalar/reinstalar e restaurar arquivo externo, acessibilidade.
- CI: format --set-exit-if-changed, flutter analyze, flutter test, geração Drift, verificar código gerado, build APK debug/release em pipeline separado, dependency review. Evitar segredos e dados reais em fixtures.

## 12. Distribuição e manutenção

Repositório futuro com README pt-BR, licença, manual, ADRs e instruções reproduzíveis. GitHub Releases com APK assinado e checksum; manter chave de assinatura segura, backup dela e versão monotônica para upgrades. Considerar F-Droid após conferir seus critérios vigentes. Play Store opcional, não requisito (verificar custos, conta, SDK alvo e exigências quando publicar). Sem backend pago ou conta de usuário. Não incluir telemetria obrigatória, SDKs de anúncios ou analytics. Manter release estável disponível mesmo se desenvolvimento for pausado.

## 13. Riscos e decisões pendentes

| Risco | Resposta |
|---|---|
| JSON v1 incompleto e sem IDs persistentes | Documentar perda, preservar backups do original, fixtures, versão nativa |
| Cronômetro em segundo plano | Persistência de estado, operação idempotente, recuperação e testes Android |
| Rescrita grande | Fatias verticais; reaproveitar regras e testes, não refazer todo recurso web |
| Mudança de schema | Migrações versionadas, backups, testes de upgrades |
| Acesso à rede opcional vira dependência | Fluxo manual sempre disponível, timeout e fallback |
| Perda do telefone/desinstalação | Backup externo explícito, lembretes locais e teste restore |
| Importação de dados inconsistentes | Prévia, validação e atomicidade; nenhuma sobrescrita silenciosa |
| Deriva de comportamento | ADRs e definição de casos de paridade com código original |
| Distribuição e assinatura | Chave e documentação de release, políticas Android atualizadas no lançamento |

Decisões propostas sem confirmação explícita: unir Item/Registro; UUIDs; arquitetura feature-first; nome das tabelas em português; não sincronizar; backup nativo separado; separar exportação v1 compatível; priorizar lista antes de kanban; retirar bio pública e preservar avaliação pessoal; manter produção e bibliografia locais; não armazenar PDF/ebook completo (o app registra recursos de estudo, não é leitor de livros). A análise não verificou todos os detalhes de normalizacao.py, isbn.py, crossref.py, diario.py, exportadores, tests e ADRs; confirmar esses itens na fase 0. Os exemplos Dart são propostas, não testados. Nenhuma alteração no repositório original foi feita.

## Referências técnicas

- Drift Native: https://drift.simonbinder.eu/platforms/vm/
- Drift migrations: https://drift.simonbinder.eu/migrations/
- Riverpod providers: https://docs-v2.riverpod.dev/docs/concepts/providers
- Flutter architectural guidance: https://docs.flutter.dev/app-architecture
- Android Storage Access Framework: https://developer.android.com/training/data-storage/shared/documents-files
- Código fonte e documentação: https://github.com/profsergiocosta/cotidia

**Próxima ação recomendada:** executar a fase 0: obter checkout somente leitura de um commit fixo, gerar fixtures de exportação reais com dados fictícios, portar testes das regras e formalizar três ADRs — arquitetura local, união Item/Registro e contrato de portabilidade. Só depois criar o projeto Flutter.

## Evolução 1.1.0 — branch feature/bibliografia-prazos

Implementação de busca ISBN/DOI sob demanda, leitor de ISBN-13 com câmera e processamento local (modelo ML Kit embarcado), prévia de metadados e capa opcional, mais painel de prazos. Preserva a release 1.0.0, banco e contrato de backup. Validação em aparelho real: permissões/negação, modo avião, consultas a livros e artigos, capa e exportação/importação. Atualizar declarações da Play Console antes da próxima release para refletir acesso opcional aos serviços bibliográficos. Sem PR ou merge até decisão do mantenedor.
