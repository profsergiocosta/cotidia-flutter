---
layout: manual
title: "Celular e tablet"
permalink: /tablets.html
---

# Celular e tablet

A versão 1.2.0 adapta a interface à largura disponível e à escala de texto. Não é necessário instalar uma versão diferente: os dados e as funções são os mesmos.

- **Celular:** navegação inferior, telas compactas e detalhe do item em uma tela própria.
- **Tablet compacto:** navegação lateral quando a largura e altura permitem, anotações em grade e formulários centralizados.
- **Tablet em paisagem:** Início em duas colunas e Biblioteca com lista/estante e detalhe lado a lado quando há espaço. Em janelas menores o fluxo compacto volta automaticamente.

{% assign tablet7 = site.static_files | where: "path", "/screenshots/tablet-7/inicio.png" | first %}
{% assign tablet10 = site.static_files | where: "path", "/screenshots/tablet-10/item.png" | first %}
{% if tablet7 and tablet10 %}
<div class="app-captures">
<figure class="app-capture">
  <img src="screenshots/tablet-7/inicio.png" alt="Início em tablet compacto, com navegação lateral." loading="lazy" width="1080" height="1920">
  <figcaption>Tablet compacto em retrato.</figcaption>
</figure>
<figure class="app-capture app-capture-wide">
  <img src="screenshots/tablet-10/item.png" alt="Biblioteca com lista e detalhe lado a lado em tablet grande." loading="lazy" width="1920" height="1080">
  <figcaption>Biblioteca em tablet grande na horizontal.</figcaption>
</figure>
<figure class="app-capture app-capture-wide">
  <img src="screenshots/tablet-10/anotacoes.png" alt="Grade de anotações em tablet grande." loading="lazy" width="1920" height="1080">
  <figcaption>Grade de anotações em tela larga.</figcaption>
</figure>
</div>
{% else %}
Capturas reais dos perfis de celular e tablet foram geradas no GitHub Actions e incorporadas à documentação. Consulte a [origem dos lotes](capturas-manual.html).
{% endif %}

As capturas usam acervo fictício em emulador. A validação em aparelhos físicos, inclusive Lenovo Tab M9, permanece uma etapa de teste.

Compare com os [roteiros de uso](perfis-de-uso.html). Veja [Primeiros passos](primeiros-passos.html), [Biblioteca](biblioteca.html) e [Caderno](caderno.html).
