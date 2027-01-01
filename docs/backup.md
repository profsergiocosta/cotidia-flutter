---
layout: manual
title: "Backup e portabilidade"
permalink: /backup.html
---

# Backup e portabilidade

O Coti·dia guarda seus registros localmente. Não há sincronização automática ou conta na nuvem. Por isso, criar backups faz parte do cuidado com seu acervo.

## Criar backup completo

<div class="app-captures">
<figure class="app-capture">
  <img src="screenshots/backup.png" alt="Importação e exportação: backup ZIP, JSON e outros formatos." loading="lazy" width="1080" height="1920">
  <figcaption>Importação e exportação: backup ZIP, JSON e outros formatos.</figcaption>
</figure>
</div>



1. Encerre a sessão ativa e salve as anotações que estiver editando.
2. Abra **⋮ → Importar e exportar**.
3. Em **Backup completo**, escolha **Criar backup ZIP**.
4. Salve o arquivo em um local seguro fora do armazenamento privado do aplicativo.
5. Confira se o arquivo foi criado antes de trocar ou limpar o aparelho.

O ZIP reúne dados de estudo, anotações, cartões e agenda de revisão, coleções, produções, metas, capas e preferência de aparência. Você pode habilitar um lembrete semanal na tela inicial.

**Importante:** os arquivos exportados não são criptografados pelo aplicativo. Guarde-os em local privado, principalmente se incluírem informações pessoais.

## Restaurar

Abra a mesma tela e escolha **Restaurar ZIP**. Selecione o backup, confira a prévia e confirme. Dados e capas existentes são preservados; a restauração acrescenta registros e não pretende substituir toda a biblioteca. A aparência pode ser restaurada opcionalmente.

## Intercâmbio com outros aplicativos

| Formato | Uso |
|---|---|
| ZIP nativo | Backup completo do Android, incluindo capas. |
| JSON | Intercâmbio com Cotidia Web. Não inclui capas; a Web pode ignorar campos exclusivos do Android. |
| Anki / CSV | Importar e exportar cartões em texto simples; não inclui pacote .apkg, mídias ou agenda do Anki. |
| Markdown / ZIP | Importar anotações do Notion e Obsidian; exportar o caderno. |
| BibTeX / RIS | Importar bibliografia com prévia, seleção e deduplicação; exportar BibTeX para Zotero, JabRef ou LaTeX. |
| CSV de sessões | Exportar registros de estudo para planilhas. |
| iCalendar (.ics) | Exportar sessões para calendários. |

A importação apresenta uma prévia antes de salvar. Em BibTeX/RIS, confira título, autores e identificadores; filtre as obras, selecione o que deseja cadastrar e evite duplicatas. Anexos e referências citadas não viram itens automaticamente. A importação de Markdown/ZIP preserva texto e links, cria coleções a partir de pastas e não importa anexos, imagens nem tabelas CSV.

## Privacidade e exclusão

Você controla quais informações registra e exporta. Limpar os dados do aplicativo ou desinstalá-lo pode apagar todo o conteúdo local; cópias exportadas permanecem no destino escolhido. Consulte a [política de privacidade](privacidade.html).
