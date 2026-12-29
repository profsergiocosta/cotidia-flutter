---
layout: manual
title: "Arquitetura e contribuição"
permalink: /projeto.html
---

# Arquitetura e contribuição

O Coti·dia Android é mantido separadamente da versão web original. O objetivo é preservar o fluxo pessoal de aprendizagem e produção, sem dependência de infraestrutura.

## Tecnologias

- Flutter e Dart: interface e lógica do aplicativo.
- Drift e SQLite: armazenamento local dos dados.
- Riverpod: gerenciamento de estado e injeção de dependências.
- Android: seletor de arquivos, compartilhamento, abertura de links e notificações locais.

O banco, capas e preferências ficam no armazenamento privado do aplicativo. Não há backend, autenticação, publicidade ou ferramentas de rastreamento no aplicativo.

## Executar a partir do código

Consulte o [README do repositório](https://github.com/profsergiocosta/cotidia-flutter#executar) para os requisitos e comandos atualizados. O bootstrap gera a estrutura Android, baixa as dependências e gera o código Drift. O GitHub Actions executa análise estática, testes e compilação.

## Documentação técnica

- [Plano de migração para Flutter offline](https://github.com/profsergiocosta/cotidia-flutter/blob/main/docs/plano-migracao.md)
- [Evolução por versão](https://github.com/profsergiocosta/cotidia-flutter#validação)
- [Documentação da versão web](https://profsergiocosta.github.io/cotidia/)

## Contribuição

<div class="app-captures">
<figure class="app-capture">
  <img src="screenshots/sobre.png" alt="Tela Sobre com versão, autoria e privacidade." loading="lazy" width="1080" height="2400">
  <figcaption>Tela Sobre com versão, autoria e privacidade.</figcaption>
</figure>
</div>



Encontrou um problema? Abra uma [issue](https://github.com/profsergiocosta/cotidia-flutter/issues) com a versão do aplicativo, modelo do aparelho, versão do Android, passos para reproduzir o problema e o resultado esperado. Se anexar imagens ou dados, remova informações pessoais antes.

O projeto é software livre sob a [GNU AGPL-3.0](https://github.com/profsergiocosta/cotidia-flutter/blob/main/LICENSE). Desenvolvido por Sérgio Souza Costa. Contato: [devsergiocosta@gmail.com](mailto:devsergiocosta@gmail.com).
