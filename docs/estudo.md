---
layout: manual
title: "Sessões de estudo"
permalink: /estudo.html
---

# Sessões de estudo

Uma sessão registra a data, o tempo dedicado a um item, onde você parou e uma anotação opcional.

## Estudar com cronômetro

1. Abra um item e toque em **Começar**.
2. Pause ou continue quando precisar. A faixa do cronômetro acompanha a navegação principal.
3. Use **Anotar** para guardar observações durante a sessão; confirme em **Guardar nota**.
4. Escolha **Encerrar e salvar**, confira os minutos, informe onde parou se aplicável e toque em **Salvar sessão**.

O cronômetro também oferece foco de 25 minutos e intervalo de 5 minutos. Ao terminar, o tempo permanece editável. Descartar encerra a sessão sem registrar tempo ou nota.

<div class="app-captures">
{% assign captura = site.static_files | where: "path", "/screenshots/cronometro.png" | first %}
{% if captura %}
<figure class="app-capture">
  <a href="screenshots/cronometro.png"><img src="screenshots/cronometro.png" alt="Sessão ativa no cronômetro." loading="lazy"></a>
  <figcaption>Sessão ativa no cronômetro.</figcaption>
</figure>
{% endif %}
</div>

## Estudar em outro aplicativo

Se o item tem uma URL, use **Começar e abrir link**. O Android encaminha o link ao navegador ou aplicativo associado. O cronômetro do Coti·dia continua ativo; não há monitoramento do que você faz no outro aplicativo.

## Notificações

Com a permissão do Android, uma notificação local silenciosa exibe a sessão ativa e oferece acesso ao cronômetro. Dispensá-la não interrompe a sessão. Reabra o Coti·dia e, na tela do cronômetro, use a opção de mostrar a notificação; se o Android bloquear o canal, abra as configurações indicadas.

O tempo é calculado a partir dos instantes gravados no banco. A notificação depende das configurações e do comportamento do sistema.

## Registrar depois

Se estudou sem o cronômetro, abra o material e escolha **Registrar sessão**. Informe data, duração, progresso e nota, conforme aplicável.

## Corrigir o histórico

No detalhe do material, escolha uma sessão para editar ou excluir. Também é possível consultar sessões pelo [histórico completo](progresso.html). Corrigir uma sessão atualiza as estatísticas de tempo, mas não altera o progresso atual do item automaticamente.
