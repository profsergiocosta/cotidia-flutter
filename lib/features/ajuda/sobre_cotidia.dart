// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../core/ui/identidade.dart';
import '../../core/ui/mensagem_cotidia.dart';
import '../../core/ui/versao_cotidia.dart';
import '../biblioteca/link_item.dart';

class SobreCotidiaScreen extends StatefulWidget {
  const SobreCotidiaScreen({super.key});

  @override
  State<SobreCotidiaScreen> createState() => _SobreCotidiaScreenState();
}

class _SobreCotidiaScreenState extends State<SobreCotidiaScreen> {
  late final Future<String?> _versao = lerVersaoCotidia();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Sobre o Cotidia')),
      body: SafeArea(top: false, child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(child: Padding(padding: const EdgeInsets.all(24), child: Column(
            children: [
              const SizedBox(width: 56, height: 56,
                child: FittedBox(child: MarcaCotidia(somenteSimbolo: true))),
              const SizedBox(height: 16),
              Text(nomeCotidia, style: tema.textTheme.headlineMedium,
                textAlign: TextAlign.center),
              Text('Estudo de todo dia', style: tema.textTheme.titleMedium,
                textAlign: TextAlign.center),
              const SizedBox(height: 16),
              Text(mensagemCotidia, style: tema.textTheme.bodyLarge,
                textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Text(compromissoCotidia, style: tema.textTheme.titleSmall?.copyWith(
                color: tema.colorScheme.primary), textAlign: TextAlign.center),
              const SizedBox(height: 8),
              FutureBuilder<String?>(future: _versao, builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Text('Consultando versão…');
                }
                final versao = snapshot.data;
                return Text(versao == null ? 'Versão indisponível' : 'Versão $versao');
              }),
              if (cotidiaDev) const Text('Desenvolvimento — dados separados da versão oficial.'),
            ],
          ))),
          const SizedBox(height: 12),
          Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const ListTile(leading: Icon(Icons.person_outline),
              title: Text('Desenvolvido por'), subtitle: Text('Sérgio Souza Costa')),
            const ListTile(leading: Icon(Icons.email_outlined),
              title: Text('Contato'), subtitle: SelectableText(contatoCotidia)),
            ListTile(leading: const Icon(Icons.code),
              title: const Text('Código-fonte'),
              subtitle: const Text('Software livre — GNU AGPL-3.0'),
              trailing: const Icon(Icons.open_in_new),
              onTap: () => abrirLinkItem(context,
                Uri.parse('https://github.com/profsergiocosta/cotidia-flutter'))),
          ])),
          const SizedBox(height: 12),
          Card(child: Column(children: [
            ListTile(leading: const Icon(Icons.shield_outlined),
              title: const Text('Política de privacidade'),
              subtitle: const Text('Seus dados ficam com você. Leia sem internet.'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const PrivacidadeCotidiaScreen()))),
            ListTile(leading: const Icon(Icons.description_outlined),
              title: const Text('Licenças de terceiros'),
              onTap: () async {
                final versao = await _versao;
                if (!context.mounted) return;
                showLicensePage(context: context, applicationName: 'Cotidia',
                  applicationVersion: versao);
              }),
          ])),
        ],
      )),
    );
  }
}

const politicaAtualizadaEm = '1 de janeiro de 2027';
const _secoes = <(String, String)>[
  ("1. Dados e funcionamento offline",
    "O Coti·dia é um aplicativo de organização do aprendizado e da produção pessoal. Não exige cadastro, conta ou servidor. O aplicativo não coleta nem transmite dados pessoais ao desenvolvedor, não contém anúncios e não utiliza ferramentas de análise de uso ou rastreamento."),
  ("2. Informações armazenadas no aparelho",
    "Os materiais da biblioteca, coleções, produções, sessões de estudo, hábitos, metas, anotações, cartões, capas, preferências e nome de autor opcional são armazenados localmente para oferecer as funcionalidades do aplicativo. O banco de dados utiliza o armazenamento privado do Android; não há criptografia adicional implementada pelo aplicativo. Você decide quais informações registrar."),
  ("3. Permissões e compartilhamento",
    "O aplicativo utiliza notificações locais para o cronômetro, quando autorizadas. O seletor de arquivos do Android permite escolher imagens e importar ou exportar arquivos por iniciativa do usuário. Textos e links compartilhados de outros aplicativos são recebidos para criar registros editáveis. Nenhum desses conteúdos é enviado ao desenvolvedor. A leitura de ISBN pela câmera é realizada localmente, sem envio das imagens. Ao solicitar uma busca bibliográfica, o ISBN ou DOI é enviado por HTTPS aos serviços Open Library, Google Books ou Crossref, conforme a consulta. Esses serviços podem receber o endereço IP e dados técnicos da conexão, segundo suas políticas. Baixar uma capa é opcional; a imagem fica armazenada no aparelho. Nenhuma busca é necessária para o cadastro manual."),
  ("4. Backup e portabilidade",
    "Você pode exportar seus registros manualmente em formatos abertos, incluindo JSON e o backup completo ZIP. O aplicativo não sincroniza dados automaticamente com um servidor. Os arquivos exportados não são criptografados pelo aplicativo. Guarde-os em local privado; se escolher um provedor de nuvem ou compartilhar um arquivo, o destino será de sua escolha e terá suas próprias regras de privacidade."),
  ("5. Links externos e Google Play",
    "O aplicativo pode abrir links externos no navegador ou aplicativo escolhido pelo Android, somente por ação do usuário. Esses serviços possuem políticas próprias. O Google Play e o Android podem tratar informações relacionadas à instalação, atualização e diagnóstico conforme suas configurações e políticas; esse tratamento é distinto do armazenamento local do Coti·dia."),
  ("6. Controle e exclusão dos dados",
    "Você pode consultar, editar e excluir seus registros pelas funcionalidades do aplicativo. Limpar os dados do aplicativo nas configurações do Android ou desinstalá-lo remove os dados locais do aplicativo. Arquivos exportados e cópias externas não são removidos automaticamente; exclua-os separadamente quando desejar. Faça um backup antes de remover dados que deseja preservar."),
  ("7. Contato e alterações",
    "Responsável pelo aplicativo: Sérgio Souza Costa. Para dúvidas, solicitações ou informações sobre privacidade, escreva para devsergiocosta@gmail.com. Caso entre em contato, as informações que você enviar voluntariamente serão utilizadas para atender à sua solicitação. Mudanças nesta política serão divulgadas na política pública e na versão atualizada do aplicativo."),
];

class PrivacidadeCotidiaScreen extends StatelessWidget {
  const PrivacidadeCotidiaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Política de privacidade')),
      body: SafeArea(top: false, child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Coti·dia — Estudo de todo dia', style: tema.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text('Atualizada em $politicaAtualizadaEm', style: tema.textTheme.bodySmall),
          for (final (titulo, corpo) in _secoes) ...[
            const SizedBox(height: 24),
            Text(titulo, style: tema.textTheme.titleMedium),
            const SizedBox(height: 8),
            SelectableText(corpo, style: tema.textTheme.bodyLarge),
          ],
        ],
      )),
    );
  }
}
