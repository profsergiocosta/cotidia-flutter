---
layout: manual
title: "Origem e estado das capturas"
permalink: /capturas-manual.html
---

# Capturas reais — 1.2.0

{% assign lote = site.static_files | where: 'path', '/screenshots/capturas-1.2.0.txt' | first %}
{% if lote %}
O lote básico da versão foi gerado nos três perfis. Veja o [registro de geração](screenshots/capturas-1.2.0.txt). Capturas complementares aparecem apenas quando disponíveis. A revisão visual e os testes em aparelhos físicos continuam necessários.
{% else %}
**Atualização da 1.2.0:** 15 capturas de celular (1080 × 1920), incluindo histórico com sessões, cronômetro, referências e checklist, e 12 de cada perfil de tablet, já estão no repositório. A imagem Sobre anterior é histórica e não confirma o número do build 38. Os tablets ainda usam o lote anterior da 1.2.0. Veja a [origem dos lotes](screenshots/capturas-parciais-1.2.0.txt).
{% endif %}


O workflow [Capturas release mobile e tablet](../.github/workflows/capturas-release.yml) compila a entrada `tool/demo_main.dart` com banco em memória e acervo fictício. Usa o aplicativo real em emuladores Android API 33 e 35, não uma imagem gerada por IA. A entrada demo não é incluída nos APK/AAB de distribuição.

| Perfil | Resolução PNG | Densidade simulada | Destino no manual |
| --- | --- | --- | --- |
| Celular (retrato) | 1080 × 1920 | 420 dpi | `docs/screenshots/` |
| Tablet compacto (retrato, 7″) | 1080 × 1920 | 240 dpi | `docs/screenshots/tablet-7/` |
| Tablet grande (paisagem, 10″) | 1920 × 1080 | 160 dpi | `docs/screenshots/tablet-10/` |

As resoluções representam perfis de layout, não fotografias dos aparelhos nem certificação de um modelo físico. A automação salva capturas PNG de Início, biblioteca, item, histórico, coleções, produções, anotações, cartões, revisão, progresso, backup e Sobre, além de filtros no celular. O cronômetro, as referências abertas e a checklist na anotação são capturas complementares; qualquer falta fica registrada no log da execução e não é substituída por imagem simulada. Os artefatos separados permitem conferir as telas e selecionar as imagens da ficha da loja.

Usar os PNG sem moldura nem dados pessoais. Conferir visualmente títulos, áreas seguras, proporção, contraste, rótulos e ausência de sobreposição. Para a Play Store, selecionar de 4 a 8 por perfil, priorizando Início, biblioteca, anotações e progresso; não publicar o APK de demonstração. O APK/AAB oficial não contém o acervo fictício de captura.

Após captura completa, a automação atualiza somente `docs/screenshots/` na branch `feature/paridade-academica`, sem sobrescrever commits concorrentes. Se a atualização automática não puder ocorrer, baixar os artefatos e anexar as imagens manualmente. Nenhuma publicação do Pages, release ou Google Play é feita por esse workflow.
