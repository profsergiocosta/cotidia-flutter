# Revisão de pré-lançamento — 0.24.2

Revisão de código dirigida aos fluxos de uso diário, sem alterar o projeto Django.

## Correções
- Compilação: corrigir os dois diagnósticos de análise estática da recuperação da notificação.
- Integridade: confirmar descarte de conteúdo não salvo nos editores de anotação, cartão e item, incluindo conteúdo compartilhado.
- UX: explicar o preenchimento da frente do cartão quando um texto longo chega no verso e indicar o campo obrigatório.
- Revisão: não contabilizar uma resposta quando o repositório a rejeita por duplicidade de instante.
- Cronômetro: proteger controles inferiores com SafeArea e margem de rolagem.

## Verificações de aceite em aparelho Android
- Instalar por cima da versão anterior (assinatura e dados preservados); criar backup ZIP antes.
- Iniciar cronômetro, abrir aplicativo externo, limpar a notificação, voltar ao Cotidia e restaurá-la; pausar, continuar e salvar sem duplicar sessão. Repetir com tela bloqueada e permissão de notificações desligada.
- Compartilhar texto ou URL para os três destinos; pressionar Voltar com alterações, continuar editando e descartar explicitamente; salvar conteúdo.
- Criar notas sem título, com Markdown, tópicos e coleção; abrir, editar e excluir pelo menu.
- Em tema claro e escuro, testar teclados abertos, navegação por gestos, tamanho de fonte aumentado e tela de 360dp; verificar contraste e botões.
- Exportar ZIP com capas, notas, cartões, sessões e coleções; importar em instalação de teste vazia e repetir a importação, conferindo contagens. Fazer também intercâmbio JSON Web em cópia de teste.
- Confirmar que o backup requer encerrar a sessão ativa e que a restauração é uma fusão que preserva dados existentes; backup não criptografado.

## Próximos refinamentos de UX (não implementados nesta revisão)
- Considerar recuperação automática de rascunhos após fechamento pelo sistema, além da confirmação de navegação.
- Melhorar mensagens de recuperação de permissões e estados vazios após testes reais.
- Revisitar a densidade visual, escalonamento de fontes e navegação por leitor de tela com testes em dispositivo.
