---
layout: manual
title: "Caderno e cartões"
permalink: /caderno.html
---

# Caderno e cartões

O Caderno organiza o conhecimento que você produz ao estudar. Ele tem três abas: **Diário**, **Anotações** e **Cartões**.

## Diário

O Diário reúne as notas das sessões. Procure uma nota ou filtre por tipo de material. Use **Criar cartão** para transformar uma ideia que vale lembrar em um exercício de revisão.

## Anotações livres

<div class="app-captures">
<figure class="app-capture">
  <img src="screenshots/anotacoes.png" alt="Anotações recentes e fixadas." loading="lazy" width="1080" height="1920">
  <figcaption>Anotações recentes e fixadas.</figcaption>
</figure>
</div>



1. Abra **Caderno → Anotações → Nova**.
2. Escreva a nota; o título é opcional e não é inventado pelo aplicativo.
3. Adicione tópicos e, se quiser, associe um item e uma coleção.
4. Use **Fixar anotação** para destacá-la e salve.

O editor oferece Markdown e prévia, com negrito, itálico, listas, checklists, citações, tabelas, links e código. Notas existentes abrem em modo leitura; toque em **Editar** para alterar. Imagens externas não são carregadas automaticamente.

As anotações recentes e fixadas aparecem primeiro; alterne entre lista e grade, ou agrupe por tópico. Busque e filtre por coleção, item de origem ou tópico. A grade se adapta à largura da tela e à escala do texto. Na leitura da anotação, toque na caixa de uma tarefa Markdown para marcá-la ou desmarcá-la; a mudança é salva localmente. A opção de recuperar rascunho protege edições não confirmadas, mas rascunhos não entram no backup: salve suas notas antes de exportar.

<div class="app-captures">
{% assign captura = site.static_files | where: "path", "/screenshots/checklist.png" | first %}
{% if captura %}
<figure class="app-capture">
  <a href="screenshots/checklist.png"><img src="screenshots/checklist.png" alt="Uma anotação com checklist interativa no modo leitura." loading="lazy"></a>
  <figcaption>Uma anotação com checklist interativa no modo leitura.</figcaption>
</figure>
{% endif %}
</div>

## Cartões de aprendizagem

Em **Caderno → Cartões → Novo**, escreva uma pergunta na frente e a resposta no verso. Acrescente exemplo, referência, tópicos e vínculos opcionais. Frente, verso e exemplo aceitam Markdown.

Exemplo:

- Frente: O que é uma função pura?
- Verso: Função cujo resultado depende apenas dos argumentos, sem efeitos colaterais observáveis.
- Tópico: Programação funcional.

Agrupe por tópico ou fonte, alterne para lista e filtre os cartões conforme a necessidade.

## Revisão espaçada

<div class="app-captures">
<figure class="app-capture">
  <img src="screenshots/cartoes.png" alt="Cartões organizados por tópicos." loading="lazy" width="1080" height="1920">
  <figcaption>Cartões organizados por tópicos.</figcaption>
</figure>
<figure class="app-capture">
  <img src="screenshots/revisao.png" alt="Uma pergunta na rodada de revisão." loading="lazy" width="1080" height="1920">
  <figcaption>Uma pergunta na rodada de revisão.</figcaption>
</figure>
</div>



Use **Revisar hoje** para responder aos cartões vencidos. Pense na resposta, toque em **Mostrar resposta** e escolha **Sabia** ou **Não sabia**. O sistema Leitner reorganiza a agenda conforme o desempenho. Cada rodada apresenta até 20 cartões; é possível encerrar antes do final.

A revisão pode registrar tempo na prática *Revisão de cartões*, que pode receber uma meta de hábito.

## Compartilhar conteúdo de outros aplicativos

No menu de compartilhamento ou seleção de texto do Android, escolha o destino **Cotidia — Cartão**, **Cotidia — Anotação** ou **Cotidia — Item**, quando oferecido pelo aplicativo de origem.

O destino Item recebe links HTTP/HTTPS, DOI, ISBN válido ou texto/título compartilhado. Identificadores preenchem o cadastro correspondente; a consulta online e a criação do item exigem confirmação. Cartão e Anotação recebem texto. O editor abre com um rascunho, para você revisar antes de salvar. Nenhum registro é criado automaticamente sem confirmação.
