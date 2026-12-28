# Decisões iniciais

1. Individual e local: sem User, autenticação, visibilidade ou tabelas sociais.
2. Unir Item + Registro no modelo Flutter, mantendo os códigos de status originais.
3. SQLite com Drift em isolate, UUIDs, FK habilitadas, sessões transacionais, migrations.
4. Riverpod para injeção de banco e repositórios; streams como fonte de verdade.
5. Começar por biblioteca e sessões; Leitner e ofensiva como regras puras.
6. O JSON Django mantém formato academic-tracker v1; não simular suporte até que o
   importador/backup estejam implementados e testados. O plano detalha o contrato.
7. Android a partir de scaffold Flutter padrão; pacote Android `org.lambdageo.cotidia` (identificador técnico legado, mantido após a transferência do projeto para preservar a compatibilidade das atualizações).
8. Sem chamada HTTP, SDK de anúncios ou telemetria. A meta geral é fixa na fase inicial.
