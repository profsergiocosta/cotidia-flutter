---
layout: manual
title: "Perfis e roteiros de uso"
permalink: /perfis-de-uso.html
---

# Como usar o Coti·dia no seu dia a dia

Não existe uma maneira única de estudar. Escolha o roteiro mais próximo da sua rotina e experimente os recursos de que precisa. Os perfis são exemplos de uso, não modos de funcionamento nem tipos de conta.

Este guia descreve a candidata 1.2.0. Algumas ações ainda não existem na versão pública 1.0.0. Os registros mostrados nas imagens são fictícios. Consulte as [notas da versão](release-1.2.0.html) e o [estado das capturas](capturas-manual.html).

- [Leitor: acompanhar livros e artigos](#leitor)
- [Aprendiz: cultivar uma prática](#aprendiz)
- [Estudante: anotar, organizar e revisar](#estudante)
- [Pesquisador: organizar bibliografia e produção científica](#pesquisador)
- [Produtor: desenvolver projetos e materiais](#produtor)

## Leitor {#leitor}

**Objetivo:** saber o que estou lendo, onde parei e quanto tenho avançado, sem transformar a leitura numa obrigação.

1. Em **Biblioteca → Itens → +**, escolha Livro ou Artigo. Informe o título ou, se tiver conexão, consulte o ISBN/DOI.
2. Para um livro impresso, toque na câmera ao lado do ISBN para ler o código de barras e solicite a busca; confira os dados antes de salvar. Para leitura manual, basta o título.
3. Informe o total de páginas quando souber. Abra o item e toque em **Começar**, ou use **Registrar sessão** depois de ler.
4. Ao salvar a sessão, informe onde parou e uma breve impressão, se desejar.
5. Veja o progresso em **Resumo** e as últimas sessões em **Histórico**. Use a biblioteca para filtrar livros e artigos ao mesmo tempo.
6. Se quiser uma rotina, configure **Hábitos e prazos → Meta do hábito** no detalhe.

<div class="app-captures">
<figure class="app-capture">
  <a href="screenshots/biblioteca.png"><img src="screenshots/biblioteca.png" alt="Biblioteca com materiais e barras de avanço." loading="lazy"></a>
  <figcaption>Biblioteca com materiais e barras de avanço.</figcaption>
</figure>
{% assign captura = site.static_files | where: "path", "/screenshots/item.png" | first %}
{% if captura %}
<figure class="app-capture">
  <a href="screenshots/item.png"><img src="screenshots/item.png" alt="Detalhe do material, com ações para estudar e registrar sessão." loading="lazy"></a>
  <figcaption>Detalhe do material, com ações para estudar e registrar sessão.</figcaption>
</figure>
{% endif %}
{% assign captura = site.static_files | where: "path", "/screenshots/historico.png" | first %}
{% if captura %}
<figure class="app-capture">
  <a href="screenshots/historico.png"><img src="screenshots/historico.png" alt="Histórico resumido: consulte sessões antigas quando precisar." loading="lazy"></a>
  <figcaption>Histórico resumido: consulte sessões antigas quando precisar.</figcaption>
</figure>
{% endif %}
</div>

**Exemplo:** ler 10 páginas por dia e registrar somente o tempo e a página final. Não é necessário criar um cartão ou uma coleção para cada livro.

[Manual da biblioteca](biblioteca.html) · [Sessões](estudo.html)

## Aprendiz contínuo {#aprendiz}

**Objetivo:** manter uma rotina de prática de inglês, desenho, programação, música ou outra habilidade, mesmo quando não existe um material com número de páginas.

1. Crie um item do tipo **Prática**, por exemplo “Inglês — prática diária”. DOI e ISBN não são necessários.
2. No detalhe, abra **Hábitos e prazos** e escolha uma meta de dias por semana (por exemplo, cinco dias).
3. Em **Início → Hábitos de hoje**, inicie a sessão ou marque como feito informando os minutos reais.
4. Registre uma descoberta no diário da sessão; use **Caderno → Anotações → Nova** para ideias independentes do histórico.
5. Em **Progresso**, observe sua constância. Ajuste a meta se a rotina mudar.

<div class="app-captures">
<figure class="app-capture">
  <a href="screenshots/inicio.png"><img src="screenshots/inicio.png" alt="Início: acompanhe hábitos e atividades do dia." loading="lazy"></a>
  <figcaption>Início: acompanhe hábitos e atividades do dia.</figcaption>
</figure>
{% assign captura = site.static_files | where: "path", "/screenshots/cronometro.png" | first %}
{% if captura %}
<figure class="app-capture">
  <a href="screenshots/cronometro.png"><img src="screenshots/cronometro.png" alt="Cronômetro de estudo com sessão ativa." loading="lazy"></a>
  <figcaption>Cronômetro de estudo com sessão ativa.</figcaption>
</figure>
{% endif %}
<figure class="app-capture">
  <a href="screenshots/progresso.png"><img src="screenshots/progresso.png" alt="Progresso: tempo registrado e constância." loading="lazy"></a>
  <figcaption>Progresso: tempo registrado e constância.</figcaption>
</figure>
</div>

**Exemplo:** praticar inglês 15 minutos, guardar uma expressão nova e, se fizer sentido, transformar a expressão em um cartão. Várias sessões no mesmo dia contam como um dia de hábito, sem perder os minutos registrados.

[Hábitos e progresso](progresso.html) · [Caderno](caderno.html)

## Estudante {#estudante}

**Objetivo:** organizar uma disciplina e conseguir recuperar o que aprendi, não apenas acumular materiais.

1. Em **Biblioteca → Coleções**, crie “Programação funcional” e adicione livros, cursos ou artigos da disciplina.
2. Estude um desses itens e registre a sessão com sua dúvida ou síntese. No **Caderno → Diário**, você encontra as notas das sessões.
3. Em **Anotações → Nova**, escreva uma nota livre vinculada à coleção ou ao item, se quiser. Use tópicos e fixe uma nota importante.
4. No editor, crie uma lista Markdown com `- [ ]` antes de cada tarefa. Salve. No modo leitura, toque na caixa para alterar o estado.
5. Crie um cartão com uma pergunta de um lado e uma resposta curta do outro. Prefira suas próprias palavras.
6. Em **Cartões → Revisar hoje**, tente responder antes de mostrar o verso. Marque **Sabia** ou **Não sabia**.
7. Se houver uma entrega, registre o prazo do item. O Início privilegia os próximos prazos, sem listar todos os compromissos futuros.

<div class="app-captures">
<figure class="app-capture">
  <a href="screenshots/colecoes.png"><img src="screenshots/colecoes.png" alt="Coleção com materiais de uma trilha de aprendizagem." loading="lazy"></a>
  <figcaption>Coleção com materiais de uma trilha de aprendizagem.</figcaption>
</figure>
<figure class="app-capture">
  <a href="screenshots/anotacoes.png"><img src="screenshots/anotacoes.png" alt="Caderno: notas recentes e fixadas, com organização por tópicos." loading="lazy"></a>
  <figcaption>Caderno: notas recentes e fixadas, com organização por tópicos.</figcaption>
</figure>
{% assign captura = site.static_files | where: "path", "/screenshots/checklist.png" | first %}
{% if captura %}
<figure class="app-capture">
  <a href="screenshots/checklist.png"><img src="screenshots/checklist.png" alt="Modo leitura de uma anotação Markdown com tarefas." loading="lazy"></a>
  <figcaption>Modo leitura de uma anotação Markdown com tarefas.</figcaption>
</figure>
{% endif %}
<figure class="app-capture">
  <a href="screenshots/revisao.png"><img src="screenshots/revisao.png" alt="Rodada de revisão: recupere a resposta antes de revelá-la." loading="lazy"></a>
  <figcaption>Rodada de revisão: recupere a resposta antes de revelá-la.</figcaption>
</figure>
</div>

**Exemplo de cartão:** “O que caracteriza uma função pura?” → “Seu resultado depende apenas dos argumentos e não produz efeitos colaterais observáveis.”

[Coleções](colecoes-producoes.html) · [Caderno e cartões](caderno.html)

## Pesquisador {#pesquisador}

**Objetivo:** reunir leituras acadêmicas, explorar referências e acompanhar as próprias produções sem duplicar toda a bibliografia.

1. Crie uma coleção por tema ou projeto; por exemplo, “Aprendizagem ativa”.
2. Em um novo item do tipo Artigo, cole o DOI e toque em **Buscar DOI**. A consulta ao Crossref requer internet; revise a prévia e salve. O aplicativo registra metadados, não baixa automaticamente o PDF ou a publicação.
3. Também é possível compartilhar um DOI ou link de outro aplicativo para **Cotidia — Item**, ou importar uma seleção de trabalhos em BibTeX/RIS pelo menu **Importar e exportar**.
4. No item, abra a aba **Referências** e a seção de mesmo nome. As obras citadas que estiverem disponíveis podem ser consultadas e atualizadas por **Buscar referências**. Não se tornam itens da biblioteca automaticamente.
5. Para estudar uma obra citada, use **Adicionar** quando houver DOI, confira o editor e salve. Para relacionar um material já registrado, use **Ligar obra**. **Citado por** consulta somente os vínculos presentes no acervo local.
6. Registre sessões, anote ideias e conecte os achados à coleção ou ao item.
7. Em **Biblioteca → Produções**, crie seu manuscrito ou marque um item como **Minha produção**. Acompanhe a etapa de trabalho e os prazos. Em **⋮ → Meu nome como autor**, confira sugestões de obras próprias.
8. Exporte BibTeX para seu gerenciador de referências ou LaTeX e mantenha o backup ZIP completo para preservar os vínculos e o histórico.

<div class="app-captures">
{% assign captura = site.static_files | where: "path", "/screenshots/referencias.png" | first %}
{% if captura %}
<figure class="app-capture">
  <a href="screenshots/referencias.png"><img src="screenshots/referencias.png" alt="Referências do acervo fictício: uma obra ligada e outra disponível para inclusão." loading="lazy"></a>
  <figcaption>Referências do acervo fictício: uma obra ligada e outra disponível para inclusão.</figcaption>
</figure>
{% endif %}
<figure class="app-capture">
  <a href="screenshots/producoes.png"><img src="screenshots/producoes.png" alt="Produções: acompanhe o trabalho em diferentes etapas." loading="lazy"></a>
  <figcaption>Produções: acompanhe o trabalho em diferentes etapas.</figcaption>
</figure>
<figure class="app-capture">
  <a href="screenshots/backup.png"><img src="screenshots/backup.png" alt="Portabilidade: intercâmbio bibliográfico e backup local." loading="lazy"></a>
  <figcaption>Portabilidade: intercâmbio bibliográfico e backup local.</figcaption>
</figure>
</div>

**Limites importantes:** DOI não garante acesso ao texto completo nem lista de referências. O Coti·dia não é uma base de citações global, gerenciador de PDFs ou substituto de um gerenciador bibliográfico especializado. O pesquisador controla o que entra na biblioteca. Anexos não são importados pelo BibTeX/RIS.

[Biblioteca e referências](biblioteca.html) · [Produções](colecoes-producoes.html) · [Importação e exportação](backup.html)

## Produtor {#produtor}

**Objetivo:** acompanhar um livro em elaboração, uma aula, documentação, artigo ou projeto de software.

1. Em **Biblioteca → Produções**, cadastre uma produção própria no tipo apropriado; não é necessário preencher identificadores bibliográficos inexistentes.
2. Indique a etapa, por exemplo **Planejada** ou **Em produção**, e reúna os materiais que dão suporte ao projeto em uma coleção.
3. Crie uma anotação livre de planejamento, com ideias e checklist. Fixe a nota para encontrá-la rapidamente.
4. Registre sessões de trabalho no item da produção. Se houver uma entrega, defina seu prazo.
5. Quando terminar, altere a etapa para **Concluída** ou **Publicada**, conforme o caso. Confira o tempo de produção em Progresso.

<div class="app-captures">
<figure class="app-capture">
  <a href="screenshots/producoes.png"><img src="screenshots/producoes.png" alt="Produções pessoais agrupadas por etapa." loading="lazy"></a>
  <figcaption>Produções pessoais agrupadas por etapa.</figcaption>
</figure>
<figure class="app-capture">
  <a href="screenshots/anotacoes.png"><img src="screenshots/anotacoes.png" alt="Anotações e ideias que apoiam o trabalho." loading="lazy"></a>
  <figcaption>Anotações e ideias que apoiam o trabalho.</figcaption>
</figure>
</div>

**Exemplo:** preparar um tutorial, registrar sessões de escrita e experimentação e marcar os exemplos que já foram testados. O aplicativo acompanha o processo; a redação ou os arquivos do projeto podem continuar nas ferramentas que você já utiliza.

## Em qualquer perfil

- Comece com poucos itens e use somente os recursos que ajudam sua rotina.
- As funções de registro, reflexão e revisão operam offline; buscas bibliográficas e links externos são opcionais e dependem de conexão.
- Faça [backups ZIP](backup.html) regularmente. Se instalar Dev e oficial lado a lado, são bancos independentes: não pressuponha sincronização entre eles.
- Veja como a [interface se adapta a celulares e tablets](tablets.html).
- Se estiver no teste fechado, envie dúvidas e sugestões para [devsergiocosta@gmail.com](mailto:devsergiocosta@gmail.com). Informe o modelo, versão Android, versão do app e o roteiro que tentou executar. Não envie informações pessoais ou seu acervo sem necessidade.
