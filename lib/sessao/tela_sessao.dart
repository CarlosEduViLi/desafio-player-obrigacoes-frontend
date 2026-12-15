import 'package:material_ui/material_ui.dart';

import '../acessos/acessos_api.dart';
import '../acessos/tela_contas.dart';
import '../cadastros/cadastros_api.dart';
import '../cadastros/tela_cadastros.dart';
import '../obrigacoes/obrigacoes_api.dart';
import '../obrigacoes/tela_obrigacoes.dart';
import '../widgets/mensagem_erro.dart';
import 'dialogo_convite.dart';
import 'sessao_api.dart';

class TelaSessao extends StatelessWidget {
  const TelaSessao({
    required this.api,
    required this.sessao,
    required this.ocupado,
    required this.erro,
    required this.aoSair,
    required this.aoAtualizar,
    required this.aoResgatar,
    super.key,
  });

  final SessaoApi api;
  final Sessao sessao;
  final bool ocupado;
  final String? erro;
  final Future<void> Function() aoSair;
  final Future<void> Function() aoAtualizar;
  final ValueChanged<Sessao> aoResgatar;

  Future<void> _abrirConvite(BuildContext context) async {
    final nova = await showDialog<Sessao>(
      barrierDismissible: false,
      context: context,
      builder: (_) => DialogoConvite(api: api),
    );
    if (nova != null && context.mounted) {
      aoResgatar(nova);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Empresa vinculada à sua conta.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final administrador = sessao.perfil == Perfil.administrador;
    final semEmpresas = !administrador && sessao.empresaIds.isEmpty;
    final podeVerResponsaveis =
        administrador || (sessao.perfil == Perfil.funcionario && !semEmpresas);
    final cadastros = CadastrosApi(api.api);
    final abas = [
      const Tab(text: 'Empresas', icon: Icon(Icons.business_outlined)),
      if (podeVerResponsaveis)
        const Tab(text: 'Responsáveis', icon: Icon(Icons.people_outline)),
      if (administrador)
        const Tab(
          text: 'Contas e acessos',
          icon: Icon(Icons.manage_accounts_outlined),
        ),
      const Tab(text: 'Obrigações', icon: Icon(Icons.assignment_outlined)),
    ];
    final erros = erro;
    return DefaultTabController(
      key: ValueKey((sessao.perfil, sessao.empresaIds.join(','))),
      length: abas.length,
      child: Scaffold(
        appBar: AppBar(
          leading: const Icon(Icons.assignment_outlined),
          title: const Text('Gerenciamento de Obrigações'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
                onPressed: ocupado ? null : aoSair,
                icon: const Icon(Icons.logout),
                label: Text(ocupado ? 'Saindo…' : 'Sair'),
              ),
            ),
          ],
          bottom: semEmpresas
              ? null
              : TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: abas,
                ),
        ),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      sessao.login,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(sessao.perfil.rotulo),
                    if (!administrador && !semEmpresas) ...[
                      TextButton(
                        onPressed: () => _abrirConvite(context),
                        child: const Text('Usar convite'),
                      ),
                      TextButton(
                        onPressed: aoAtualizar,
                        child: const Text('Atualizar acesso'),
                      ),
                    ],
                  ],
                ),
              ),
              if (erros != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
                  child: MensagemErro(erros),
                ),
              Expanded(
                child: semEmpresas
                    ? _semEmpresas(context)
                    : TabBarView(
                        children: [
                          TelaCadastros(
                            tipo: TipoCadastro.empresa,
                            api: cadastros,
                            podeEditar: administrador,
                          ),
                          if (podeVerResponsaveis)
                            TelaCadastros(
                              tipo: TipoCadastro.responsavel,
                              api: cadastros,
                              podeEditar: administrador,
                            ),
                          if (administrador)
                            TelaContas(
                              api: AcessosApi(api.api),
                              cadastros: cadastros,
                            ),
                          TelaObrigacoes(
                            api: ObrigacoesApi(api.api),
                            cadastros: cadastros,
                            podeVerResponsaveis: podeVerResponsaveis,
                            podeEditar:
                                administrador ||
                                sessao.perfil == Perfil.funcionario,
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _semEmpresas(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sem empresas vinculadas',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'Use um convite do escritório para acessar os dados de uma empresa.',
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: () => _abrirConvite(context),
                  child: const Text('Usar convite'),
                ),
                TextButton(
                  onPressed: aoAtualizar,
                  child: const Text('Atualizar acesso'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
