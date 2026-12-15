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
    final gestor = sessao.perfil == Perfil.gestorEmpresa;
    final podeGerenciar = administrador || gestor;
    final semEmpresas = !administrador && sessao.empresaIds.isEmpty;
    final podeVerResponsaveis = administrador || !semEmpresas;
    final largura = MediaQuery.sizeOf(context).width;
    final escritorio = largura >= 1000;
    final compacto = largura < 520;
    final cadastros = CadastrosApi(api.api);
    final secoes = [
      (
        titulo: 'Empresas',
        icone: Icons.business_outlined,
        pagina: TelaCadastros(
          tipo: TipoCadastro.empresa,
          api: cadastros,
          podeEditar: podeGerenciar,
          podeCriar: administrador,
        ),
      ),
      if (podeVerResponsaveis)
        (
          titulo: 'Responsáveis',
          icone: Icons.people_outline,
          pagina: TelaCadastros(
            key: const ValueKey(TipoCadastro.responsavel),
            tipo: TipoCadastro.responsavel,
            api: cadastros,
            podeEditar: podeGerenciar,
          ),
        ),
      if (administrador)
        (
          titulo: 'Contas e acessos',
          icone: Icons.manage_accounts_outlined,
          pagina: TelaContas(api: AcessosApi(api.api), cadastros: cadastros),
        ),
      (
        titulo: 'Obrigações',
        icone: Icons.assignment_outlined,
        pagina: TelaObrigacoes(
          api: ObrigacoesApi(api.api),
          cadastros: cadastros,
          podeVerResponsaveis: podeVerResponsaveis,
          podeEditar: podeGerenciar,
          podeEnviarAnexos: true,
        ),
      ),
    ];
    return DefaultTabController(
      key: ValueKey((sessao.perfil, sessao.empresaIds.join(','))),
      length: secoes.length,
      child: Scaffold(
        appBar: escritorio && !semEmpresas
            ? null
            : AppBar(
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Gerenciamento de Obrigações',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    DefaultTextStyle.merge(
                      style: Theme.of(context).textTheme.labelMedium!,
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              sessao.login,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const Text(' · '),
                          Flexible(
                            child: Text(
                              sessao.perfil.rotulo,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                actions: [
                  if (compacto)
                    IconButton(
                      tooltip: 'Sair',
                      onPressed: ocupado ? null : aoSair,
                      icon: const Icon(Icons.logout),
                    )
                  else
                    TextButton.icon(
                      onPressed: ocupado ? null : aoSair,
                      icon: const Icon(Icons.logout),
                      label: Text(ocupado ? 'Saindo…' : 'Sair'),
                    ),
                  const SizedBox(width: 8),
                ],
                bottom: semEmpresas
                    ? null
                    : TabBar(
                        isScrollable: compacto,
                        tabAlignment: compacto
                            ? TabAlignment.start
                            : TabAlignment.fill,
                        labelPadding: EdgeInsets.symmetric(
                          horizontal: compacto ? 6 : 12,
                        ),
                        labelStyle: compacto
                            ? const TextStyle(fontSize: 12)
                            : null,
                        tabs: [
                          for (final secao in secoes)
                            Tab(
                              text: secao.titulo,
                              icon: Icon(secao.icone, size: 19),
                            ),
                        ],
                      ),
              ),
        body: SafeArea(
          child: Row(
            children: [
              if (escritorio && !semEmpresas)
                Builder(
                  builder: (context) => _Navegacao(
                    controle: DefaultTabController.of(context),
                    destinos: [
                      for (final secao in secoes)
                        (titulo: secao.titulo, icone: secao.icone),
                    ],
                    sessao: sessao,
                    aoSair: ocupado ? null : aoSair,
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!administrador && !semEmpresas)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            TextButton.icon(
                              onPressed: () => _abrirConvite(context),
                              icon: const Icon(Icons.vpn_key_outlined),
                              label: const Text('Usar convite'),
                            ),
                            TextButton(
                              onPressed: aoAtualizar,
                              child: const Text('Atualizar acesso'),
                            ),
                          ],
                        ),
                      ),
                    if (erro case final mensagem?)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: MensagemErro(mensagem),
                      ),
                    Expanded(
                      child: semEmpresas
                          ? _semEmpresas(context)
                          : TabBarView(
                              physics: escritorio
                                  ? const NeverScrollableScrollPhysics()
                                  : null,
                              children: [
                                for (final secao in secoes) secao.pagina,
                              ],
                            ),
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
            Text(
              sessao.perfil == Perfil.funcionario
                  ? 'Peça ao administrador para associar sua conta ao cadastro de responsável e liberar as empresas em que você atua.'
                  : 'Use um convite do escritório ou solicite ao administrador acesso às empresas que você gerencia.',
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

typedef _Destino = ({String titulo, IconData icone});

class _Navegacao extends StatelessWidget {
  const _Navegacao({
    required this.controle,
    required this.destinos,
    required this.sessao,
    required this.aoSair,
  });

  final TabController controle;
  final List<_Destino> destinos;
  final Sessao sessao;
  final VoidCallback? aoSair;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    const fundo = Color(0xFF142D25);
    const destaque = Color(0xFFC8EBCB);
    const texto = Color(0xFFF1F7F3);
    final corpo = tema.textTheme.bodyMedium;
    return SizedBox(
      width: 238,
      child: ColoredBox(
        color: fundo,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 24, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: destaque,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.assignment_outlined,
                        size: 21,
                        color: fundo,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Gerenciamento de obrigações',
                        style: tema.textTheme.titleSmall?.copyWith(
                          color: texto,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    ListenableBuilder(
                      listenable: controle,
                      builder: (context, _) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (indice, destino) in destinos.indexed)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 5),
                              child: Semantics(
                                selected: controle.index == indice,
                                child: TextButton.icon(
                                  onPressed: () => controle.animateTo(indice),
                                  style: TextButton.styleFrom(
                                    alignment: Alignment.centerLeft,
                                    minimumSize: const Size(0, 46),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    foregroundColor: controle.index == indice
                                        ? destaque
                                        : texto,
                                    backgroundColor: controle.index == indice
                                        ? const Color(0xFF29463A)
                                        : null,
                                  ),
                                  icon: Icon(destino.icone, size: 20),
                                  label: Text(destino.titulo),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: Color(0xFF375447)),
              ListTile(
                contentPadding: const EdgeInsets.only(left: 4),
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFF29463A),
                  child: Icon(Icons.person_outline, color: destaque, size: 20),
                ),
                title: Text(
                  sessao.login,
                  overflow: TextOverflow.ellipsis,
                  style: corpo?.copyWith(
                    color: texto,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  sessao.perfil.rotulo,
                  overflow: TextOverflow.ellipsis,
                  style: tema.textTheme.labelMedium?.copyWith(color: destaque),
                ),
                trailing: IconButton(
                  tooltip: 'Sair',
                  onPressed: aoSair,
                  color: texto,
                  icon: const Icon(Icons.logout, size: 20),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
