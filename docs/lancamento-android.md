# Lançamento Android — 1.2.0 (candidata)

A versão de produção é gerada pelo workflow **Android release — APK e AAB assinados**. Ele não publica automaticamente um GitHub Release e não envia arquivos ao Google Play nem ao Zenodo.

## Variante Dev

Antes de preparar a release oficial, siga o [guia de desenvolvimento e distribuição Android](desenvolvimento.md). O APK Dev tem outro identificador e serve somente à validação lado a lado; não é o pacote de upload da Google Play. A versão oficial deve manter o identificador e a assinatura compatíveis com a versão já distribuída.

A candidata usa versionName 1.2.0 e versionCode 37. O workflow pode compilar na branch de paridade sem integrar nem publicar. A versão pública é 1.0.0 até aprovação.

## Artefatos

- `cotidia-1.2.0.apk`: instalação direta, em modo release, assinado com a chave atual.
- `cotidia-1.2.0.aab`: bundle de produção assinado com a chave atual, para conferência e preparação da futura submissão.
- `SHA256SUMS.txt`: hashes dos dois pacotes.
- `certificado-sha256.txt`: impressão digital pública do certificado.

O AAB definitivo de upload pode ser assinado com uma chave de upload separada depois de configurar o Play App Signing. Ao configurar o Google Play, importe a chave de assinatura existente para preservar a possibilidade de atualização entre canais. Não envie a chave privada por chat nem a publique.

## Checklist antes da publicação

- CI, análise, testes e verificações de assinatura concluídos.
- Validar atualização de 1.0.0 para 1.2.0 em aparelho real usando assinaturas compatíveis; criar backup ZIP antes.
- Conferir versão, permissões, backup/restauração e notificações na build release.
- Confirmar que o repositório está habilitado no Zenodo e `CITATION.cff` tem os metadados corretos.
- Criar release `v1.2.0` com o APK e hashes verificados; manter o AAB para a loja.
- Confirmar DOI do Zenodo e adicionar ao README/site.
- Atualizar o site com o botão de download da release pública.
- Preparar os testes obrigatórios no Google Play e revisar formulário de segurança dos dados.
