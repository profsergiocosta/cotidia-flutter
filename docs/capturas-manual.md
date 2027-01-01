# Capturas reais — 1.2.0

O workflow [Capturas release mobile e tablet](../.github/workflows/capturas-release.yml) compila a entrada `tool/demo_main.dart` com banco em memória e acervo fictício. Usa o aplicativo real em um emulador Android 35, não uma imagem gerada por IA. A entrada demo não é incluída nos APK/AAB de distribuição.

| Perfil | Resolução PNG | Densidade simulada | Destino no manual |
| --- | --- | --- | --- |
| Celular (retrato) | 1080 × 1920 | 420 dpi | `docs/screenshots/` |
| Tablet compacto (retrato, 7″) | 1080 × 1920 | 240 dpi | `docs/screenshots/tablet-7/` |
| Tablet grande (paisagem, 10″) | 1920 × 1080 | 160 dpi | `docs/screenshots/tablet-10/` |

As resoluções representam perfis de layout, não fotografias dos aparelhos nem certificação de um modelo físico. A automação salva capturas PNG de Início, biblioteca, item, histórico, coleções, produções, anotações, cartões, revisão, progresso, backup e Sobre, além de filtros no celular. O cronômetro no celular é complementar. Os artefatos separados permitem conferir as telas e selecionar as imagens da ficha da loja.

Usar os PNG sem moldura nem dados pessoais. Conferir visualmente títulos, áreas seguras, proporção, contraste, rótulos e ausência de sobreposição. Para a Play Store, selecionar de 4 a 8 por perfil, priorizando Início, biblioteca, anotações e progresso; não publicar o APK de demonstração. O APK/AAB oficial não contém o acervo fictício de captura.

Após captura completa, a automação atualiza somente `docs/screenshots/` na branch `feature/paridade-academica`, sem sobrescrever commits concorrentes. Se a atualização automática não puder ocorrer, baixar os artefatos e anexar as imagens manualmente. Nenhuma publicação do Pages, release ou Google Play é feita por esse workflow.
