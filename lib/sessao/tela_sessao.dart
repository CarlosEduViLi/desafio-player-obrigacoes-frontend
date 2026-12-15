import 'package:material_ui/material_ui.dart';

import '../acessos/solicitacoes_api.dart';
import '../acessos/tela_solicitacoes.dart';
import '../cadastros/cadastros_api.dart';
import '../cadastros/tela_cadastros.dart';
import 'mensagem_erro.dart';
import 'sessao_api.dart';

class TelaSessao extends StatelessWidget {
  const TelaSessao({
    required this.api,
    required this.sessao,
    required this.ocupado,
    required this.erro,
    required this.aoSair,
    super.key,
  });

  final SessaoApi api;
  final Sessao sessao;
  final bool ocupado;
  final String? erro;
  final Future<void> Function() aoSair;

  @override
  Widget build(BuildContext context) {
    final administrador = sessao.perfil == Perfil.administrador;
    final podeVerResponsaveis = sessao.perfil != Perfil.gestorEmpresa;
    final cadastros = CadastrosApi(api.api);
    final abas = [
      const Tab(text: 'Empresas', icon: Icon(Icons.business_outlined)),
      if (podeVerResponsaveis)
        const Tab(text: 'Responsáveis', icon: Icon(Icons.people_outline)),
      if (administrador)
        const Tab(text: 'Solicitações', icon: Icon(Icons.how_to_reg_outlined)),
    ];
    final erros = erro;
    return DefaultTabController(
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
          bottom: TabBar(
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
                  children: [
                    Text(
                      sessao.login,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(sessao.perfil.rotulo),
                  ],
                ),
              ),
              if (erros != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
                  child: MensagemErro(erros),
                ),
              Expanded(
                child: TabBarView(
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
                      TelaSolicitacoes(
                        api: SolicitacoesApi(api.api),
                        cadastros: cadastros,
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
}
