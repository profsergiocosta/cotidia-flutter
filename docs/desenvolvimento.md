# Desenvolvimento e distribuição Android

## Estratégia: uma base de código, duas identidades de instalação

O Coti·dia Dev permite ao mantenedor validar funcionalidades em um aparelho real sem
substituir o aplicativo instalado pela Google Play (inclusive enquanto participa do
teste fechado). Não é um segundo repositório nem uma edição com funcionalidade diferente:
é a mesma base Flutter compilada com outra identidade Android.

| | Coti·dia oficial | Coti·dia Dev |
| --- | --- | --- |
| Identificador (`applicationId`) | `org.lambdageo.cotidia` | `org.lambdageo.cotidia.dev` |
| Namespace Kotlin | `org.lambdageo.cotidia` | `org.lambdageo.cotidia` |
| Identidade visual | Ícone azul, nome Cotidia | Ícone âmbar, nome Coti·dia Dev |
| Flag Dart | `COTIDIA_DEV=false` (padrão) | `COTIDIA_DEV=true` |
| Armazenamento | Privado da aplicação oficial | Privado e independente |
| Distribuição | Google Play / release oficial | Artefatos de teste do GitHub Actions |

O Android distingue os aplicativos pelo `applicationId`, **não pela assinatura** nem
pelo nome visível. O namespace Kotlin permanece igual para reutilizar a integração
nativa (inclusive atividades de compartilhamento). O banco SQLite, capas e
preferências ficam isolados pelo armazenamento privado do Android. O manifesto
mantém o Android Auto Backup desabilitado.

## Fluxo de trabalho

1. Manter a versão estável em `main` e desenvolver na branch de funcionalidade
   (atualmente `feature/paridade-academica`, versão 1.2.0).
2. Manter o [CHANGELOG](../CHANGELOG.md) atualizado com as funcionalidades e correções.
3. A cada push, o workflow [Flutter CI](../.github/workflows/ci.yml) executa o bootstrap,
   gera os arquivos Drift, analisa o código, roda os testes e compila um APK debug.
   Em `main`, a variante do CI é oficial; na branch atual, é Dev. O script usa
   `aapt dump badging` para conferir o identificador real do APK.
4. Com a assinatura permanente disponível, o CI assina e disponibiliza
   `cotidia-dev-<versão>-teste-assinado`. No GitHub, abrir **Actions → Flutter CI →
   execução bem-sucedida → Artifacts**, baixar o ZIP e extraí-lo. Instalar o APK no
   aparelho e conferir o nome Dev. A versão da Google Play não será substituída.
5. Validar no celular, registrar defeitos e corrigir na branch; repetir a geração Dev
   quantas vezes necessário. Não abrir PR, integrar à main, criar tag/release ou
   enviar à Google Play antes da autorização do mantenedor.
6. Após a validação, preparar e verificar os artefatos oficiais conforme
   [Lançamento Android](lancamento-android.md).

A configuração atual do CI dispara automaticamente em pushes a `main`,
`feature/bibliografia-prazos` e `feature/paridade-academica`; para outra branch, incluir a branch no gatilho e na
condição de assinatura se for necessário gerar APK permanente por push.

## Compilar localmente

Requisitos: Flutter estável conforme o CI (3.50.4 neste momento), Android SDK, Python 3 e Bash.

```bash
COTIDIA_VARIANTE=dev bash scripts/bootstrap.sh
flutter analyze
flutter test
flutter run --dart-define=COTIDIA_DEV=true
# Ou gerar um APK de depuração local:
flutter build apk --debug --dart-define=COTIDIA_DEV=true
```

O bootstrap reconfigura o projeto Android gerado e pode alternar variantes.
Sempre execute-o novamente antes de mudar de identidade. Para voltar à oficial:

```bash
COTIDIA_VARIANTE=oficial bash scripts/bootstrap.sh
flutter run --dart-define=COTIDIA_DEV=false
```

**Atenção:** um APK debug compilado localmente normalmente usa o certificado debug
da máquina, possivelmente diferente do APK Dev assinado pelo CI. Para atualizar uma
instalação Dev existente com dados, prefira o artefato `teste-assinado` do CI.
Não desinstale o aplicativo oficial para instalar o Dev.

## Assinatura e continuidade das atualizações

Nenhuma chave nova foi criada para introduzir o Dev. A configuração atual reutiliza
o keystore permanente existente: `COTIDIA_TEST_KEYSTORE` (PKCS#12 em Base64) e
`COTIDIA_TEST_PASSWORD`, mantidos nos GitHub Actions Secrets. O alias é
`cotidia-test`. Apesar do nome histórico dos secrets, o workflow atual de
[release](../.github/workflows/release.yml) também utiliza esse keystore para os
artefatos oficiais. A separação dos dois aplicativos é feita pelo identificador,
não por chaves diferentes.

O CI decodifica a chave para um arquivo temporário com acesso restrito,
assina o APK com `apksigner`, verifica o certificado e remove o arquivo ao terminar.
A chave e senha nunca devem entrar no Git, no APK, na documentação ou no chat.
Apenas nomes dos secrets e impressões digitais públicas podem ser registrados.

Uma atualização exige o mesmo identificador, uma assinatura compatível e um
`versionCode` que não seja inferior ao instalado. Para a Google Play, use sempre um
`versionCode` novo e superior ao já enviado. Se os secrets estiverem ausentes, o CI
pode produzir um artefato debug sem a assinatura permanente; este não é recomendado
para atualizar uma instalação Dev anterior.

Com Play App Signing, a chave que assina o aplicativo distribuído ao aparelho
pode distinguir-se da chave de upload do AAB. Confira as impressões digitais em
**Play Console → App integrity** antes de tentar atualização entre canais;
não tente substituir uma instalação oficial da loja por um APK com certificado diferente.

## Dados e validação

- Os dois aplicativos podem coexistir, mas não sincronizam automaticamente.
- Para copiar os registros da oficial para a Dev, exporte um backup ZIP e importe-o
  no Dev, conferindo a prévia. Guarde o ZIP original fora do aparelho em local privado.
- A atualização do APK Dev assinado preserva os dados existentes quando as condições
  de atualização são satisfeitas. Faça backup antes de testes de migração;
  desinstalar limpa os dados privados da respectiva aplicação.
- Testar instalação lado a lado, atualização sobre o Dev anterior, cronômetro e
  notificações, compartilhamento (selecionar o destino correto), biblioteca,
  importação/restauração ZIP e as novas funcionalidades. Verificar funcionamento
  offline, modo escuro e área segura do Android.

## Da variante Dev para a versão oficial

A variante Dev é exclusivamente de desenvolvimento: **não enviar seu APK à Play
Console**. Após aprovação, usar o mesmo código validado com
`COTIDIA_VARIANTE=oficial`, sem flag Dev, mantendo o identificador oficial.
O workflow de release produz APK e AAB em modo release, verifica assinatura,
identificador, versão, ausência de debuggable e hashes. Ele é acionado manualmente
ou por mudanças relevantes na main; não envia automaticamente os arquivos à loja.

Antes de atualizar o teste fechado, conferir assinatura de upload, versionName,
versionCode, permissões, política de privacidade, segurança de dados e notas da
versão. Enviar o AAB oficial à mesma faixa de teste fechado, conservar a lista de
testadores e registrar feedback real e correções. A produção pública é uma etapa
separada, após validação e autorização. Consultar os
[requisitos atuais do Google Play](https://support.google.com/googleplay/android-developer/answer/14151465?hl=pt-BR)
para o teste fechado antes de solicitar acesso à produção.

**Referências internas:** [Changelog](../CHANGELOG.md) ·
[Workflow de CI](../.github/workflows/ci.yml) ·
[Bootstrap](../scripts/bootstrap.sh) · [Lançamento Android](lancamento-android.md).

### Branch de paridade acadêmica (1.2.0)

A branch `feature/paridade-academica` parte da 1.1.0, preservando `feature/bibliografia-prazos` para estabilização. A CI de desenvolvimento gera a variante Dev, com o mesmo identificador e a chave permanente já configurada. Não alterar `main`, criar tag de release ou publicar na Play Console até validação explícita. Como as duas branches Dev compartilham identificador e armazenamento, não são instaláveis lado a lado; faça backup antes de trocar a versão.

### APK Dev otimizado (release) e preparação da versão 1.2.0

Além da CI debug, o workflow [APK Dev release assinado](../.github/workflows/dev-release.yml) gera um APK universal otimizado, não depurável, com o mesmo identificador e certificado permanente. Verifica versão, ABI ARM de 32/64 bits, assinatura e hash, e testa a instalação em emuladores Android 12L e 13. Isso não comprova a instalação no Lenovo Tab M9 físico; o teste no aparelho permanece necessário.

O pacote oficial é produzido pelo [workflow de release](../.github/workflows/release.yml), também disparado por mudanças relevantes na branch de paridade. O APK/AAB ficam nos artefatos de CI: esse workflow não faz submissão, tag ou publicação automática. O release público 1.2.0 foi autorizado e publicado a partir do artefato validado do build 38; o AAB continua no CI para envio ao teste fechado. O versionCode 38 supera o 37 da primeira candidata 1.2.0, o 34 da 1.0.0 e o 36 das builds Dev anteriores. A tela Sobre consulta a versão e o build reais do pacote Android, sem duplicar o valor em constantes Dart.

Se o instalador mostrar "App wasn't installed", confira o arquivo extraído e o certificado; com um computador e depuração USB, use `adb install -r cotidia-dev-1.2.0-release-assinado.apk` para obter o código de erro. Não desinstale nem apague os dados antes de criar backup.

A automação [Capturas release mobile e tablet](../.github/workflows/capturas-release.yml) usa o executável de demonstração, banco em memória e três resoluções. Veja [roteiro de capturas](capturas-manual.md) e [revisão UX](revisao-ux-mobile-tablet.md).

## Fila de evolução — Flutter 1.2.0

Melhorias propostas pelo desenvolvedor para implementar e validar na branch de paridade acadêmica. Não são funcionalidades já entregues.

- [ ] **Cadastro adaptado ao tipo de item (CI aprovado; aguarda validação em dispositivo).** Ao criar um item, escolher primeiro o tipo; mostrar somente campos relevantes (ISBN/câmera para livros, DOI para artigos, metas para práticas etc.). Manter título, estado, tópicos e notas; dados avançados opcionais em seção expansível. Permitir mudar o tipo sem apagar automaticamente metadados existentes. Preservar o fluxo de compartilhamento e de cadastro a partir de referências, com tipo inicial sugerido.
- [ ] **Checklist Markdown interativo nas anotações (CI aprovado; aguarda validação em dispositivo).** Na leitura de uma anotação, tocar na caixa para alternar `- [ ]` e `- [x]`, sem abrir o editor; salvar imediatamente no banco local, mantendo o restante do Markdown intacto, inclusive listas aninhadas, e não interpretar caixas em blocos de código. Permitir desmarcar; preservar o estado ao reabrir e no backup JSON/ZIP. Validar no modo claro/escuro, com toques acessíveis e tratamento de erro sem perder alterações. Manter o editor Markdown como alternativa.
- [ ] **Metadados bibliográficos completos (implementado; aguarda validação em dispositivo).** Integrar a edição manual ao cadastro adaptado, sem sobrescrever automaticamente campos preenchidos por consulta externa.
- [ ] **Importação BibTeX e RIS (implementada; aguarda validação em dispositivo).** Prévia, seleção e deduplicação antes de criar itens.
- [ ] **Portabilidade de referências entre Flutter e Django.** Conferir intercâmbio e preservar vínculos manuais.

Prioridade: estabilizar tópicos e filtros, então implementar cadastro/metadados e checklists; avançar para os formatos bibliográficos e a portabilidade. Continuar sem PR ou merge na main até autorização.
