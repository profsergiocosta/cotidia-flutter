---
layout: manual
title: "Biblioteca"
permalink: /biblioteca.html
---

# Biblioteca

A biblioteca reúne o que você deseja estudar ou produzir: livros, artigos, capítulos, teses e dissertações, cursos, vídeos, palestras, podcasts, documentação, código, práticas e outros materiais.

## Cadastrar e editar materiais

1. Abra **Biblioteca → Itens** e toque em **+**.
2. Escolha primeiro o tipo. O formulário mostra o título e os campos pertinentes (ISBN para livros, DOI para artigos, metas para práticas), com detalhes bibliográficos opcionais.
3. Escolha o estado: **Quero fazer**, **Em andamento**, **Em espera** ou **Concluído**.
4. Se fizer sentido, informe a unidade e o total para acompanhar o progresso, como páginas ou aulas.
5. Salve.

É possível cadastrar um livro impresso somente pelo título, sem URL. A consulta bibliográfica online é opcional e só ocorre quando você solicita a busca.

No detalhe do item, o lápis permite alterar os dados; **Alterar capa** permite selecionar uma imagem do aparelho ou usar uma capa simbólica. As capas ficam no armazenamento local e entram no ZIP completo, não no JSON.

## Buscar, filtrar e visualizar

<div class="app-captures">
<figure class="app-capture">
  <img src="screenshots/biblioteca.png" alt="Lista de itens e barras de progresso." loading="lazy" width="1080" height="1920">
  <figcaption>Lista de itens e barras de progresso.</figcaption>
</figure>
<figure class="app-capture">
  <img src="screenshots/filtros.png" alt="Filtros múltiplos: Artigo e Livro selecionados." loading="lazy" width="1080" height="1920">
  <figcaption>Filtros múltiplos: Artigo e Livro selecionados.</figcaption>
</figure>
</div>



Busque por título, autoria, DOI, ISBN, tópicos ou URL. Toque no ícone de filtros para selecionar um ou mais tipos, estados, tópicos e coleções e depois **Aplicar filtros**. Por exemplo, escolha **Livro** e **Artigo** para visualizar ambos. Seleções dentro de um grupo são alternativas; os grupos e a pesquisa são combinados. Use o ícone de ordenação para ordenar por atualização, título, autor, cadastro ou última sessão.

Os filtros ativos aparecem abaixo da busca e podem ser removidos individualmente. **Limpar filtros** volta à biblioteca completa.

Alterne entre **Lista** e **Estante** pelos ícones próximos ao filtro. A estante destaca as capas.

## Acompanhar um item

Abra o material e use as abas **Resumo**, **Histórico** e **Referências** para consultar progresso, notas, sessões e obras citadas. A partir dele você pode começar a estudar, registrar uma sessão manualmente, abrir o caderno e associar o item a uma coleção.

Itens com link permitem abrir o endereço no navegador ou em outro aplicativo associado pelo Android. **Começar e abrir link** inicia o cronômetro antes de abrir o destino.

## Arquivar ou excluir

Arquivar retira o material da biblioteca ativa sem apagar suas sessões. Consulte **⋮ → Arquivados** para recuperá-lo.

A exclusão definitiva apaga o item, suas sessões e vínculos. Anotações e cartões permanecem sem o vínculo com o item. Prefira arquivar quando quiser preservar o histórico.

## Busca bibliográfica (1.2.0)

No editor, informe o ISBN ou DOI e toque em Buscar. Para livros, o ícone de câmera lê o ISBN-13 impresso no código de barras, sem conexão. Depois, toque em Buscar livro para consultar Open Library ou Google Books; para DOI, a fonte é Crossref. Confira a prévia e escolha usar os dados ou, quando disponível, usar dados e capa. Campos existentes e capas locais são preservados. A consulta é opcional, exige conexão e pode não encontrar todos os materiais. O cadastro manual continua disponível.

No Início, **Próximos prazos** aparece depois do Caderno, mostrando até três registros de hoje até os próximos sete dias. Prazos vencidos aparecem em um resumo separado. Em **Ver todos**, consulte a lista e filtre por hoje, próximos 7, 30 ou 90 dias, vencidos ou todos. Prazos distantes não ocupam a tela inicial. A lista se atualiza após edições e não aparece no Início quando não há prazos pendentes.

<div class="app-captures">
{% assign captura = site.static_files | where: "path", "/screenshots/item.png" | first %}
{% if captura %}
<figure class="app-capture">
  <a href="screenshots/item.png"><img src="screenshots/item.png" alt="Detalhe de um material de exemplo." loading="lazy"></a>
  <figcaption>Detalhe de um material de exemplo.</figcaption>
</figure>
{% endif %}
{% assign captura = site.static_files | where: "path", "/screenshots/historico.png" | first %}
{% if captura %}
<figure class="app-capture">
  <a href="screenshots/historico.png"><img src="screenshots/historico.png" alt="Histórico com sessões recentes e acesso aos registros anteriores." loading="lazy"></a>
  <figcaption>Histórico com sessões recentes e acesso aos registros anteriores.</figcaption>
</figure>
{% endif %}
</div>

### Histórico de um item

O detalhe mostra o total de sessões e tempo de estudo, com as cinco sessões mais recentes e notas resumidas. Acesse **Ver histórico completo** para consultar apenas as sessões desse item, filtrar por mês e carregar mais registros (40 por vez). Toque em uma sessão para conferir ou editar a nota completa. Nenhum registro é removido.

### Referências bibliográficas (1.2.0)

Ao usar os dados de um DOI, a lista de obras citadas que o Crossref disponibilizar é guardada no aparelho, sem cadastrar os artigos ou livros citados. No detalhe, toque em **Referências** para consultar a lista, filtrar por texto ou DOI e abrir as obras já cadastradas. **Buscar referências** atualiza somente quando você solicita; exige conexão. Muitas editoras não disponibilizam a lista.

Uma referência com DOI pode ser aberta no navegador ou adicionada individualmente pelo editor (com DOI preenchido; confirme os dados antes de salvar). Se o DOI já existir na biblioteca, o vínculo é automático. **Ligar obra** associa um item existente da biblioteca, inclusive sem DOI; o vínculo manual pode ser retirado sem apagar o item. **Citado por** mostra somente citações conhecidas na biblioteca local, não é uma busca global de citações.

Referências são incluídas no JSON e no ZIP do Flutter como extensão `_referencias`. A versão Django 0.7 não exporta/importa esse recurso no formato web; não conte com a preservação das referências em uma passagem pelo Django até que seja implementada a compatibilidade. Mantenha o backup original.

<div class="app-captures">
{% assign captura = site.static_files | where: "path", "/screenshots/referencias.png" | first %}
{% if captura %}
<figure class="app-capture">
  <a href="screenshots/referencias.png"><img src="screenshots/referencias.png" alt="Referências bibliográficas com vínculos e inclusão explícita." loading="lazy"></a>
  <figcaption>Referências bibliográficas com vínculos e inclusão explícita.</figcaption>
</figure>
{% endif %}
</div>

Para exemplos completos, veja [o leitor e o pesquisador](perfis-de-uso.html).

## Em tablets

Em telas suficientemente largas a biblioteca exibe a lista ou estante e o detalhe do item lado a lado. Selecione outro material sem sair da lista; feche o painel no botão de fechar. Em telas estreitas, o detalhe abre em sua própria tela. Os formulários mantêm uma largura confortável.
