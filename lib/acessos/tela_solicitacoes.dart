import 'package:material_ui/material_ui.dart';

import '../api/api_cliente.dart';
import '../cadastros/cadastros_api.dart';
import '../sessao/mensagem_erro.dart';
import '../sessao/sessao_api.dart';
import 'solicitacoes_api.dart';

class TelaSolicitacoes extends StatefulWidget {
  const TelaSolicitacoes({
    super.key,
    required this.api,
    required this.cadastros,
  });

  final SolicitacoesApi api;
  final CadastrosApi cadastros;

  @override
  State<TelaSolicitacoes> createState() => _TelaSolicitacoesState();
}

class _TelaSolicitacoesState extends State<TelaSolicitacoes> {
  late Future<List<Solicitacao>> _lista = widget.api.listar();
  String? _erro;

  void _atualizar() {
    setState(() {
      _erro = null;
      _lista = widget.api.listar();
    });
  }

  Future<void> _aprovar(Solicitacao solicitacao) async {
    final aprovada = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AprovarAcesso(
        solicitacao: solicitacao,
        api: widget.api,
        cadastros: widget.cadastros,
      ),
    );
    if (!mounted || aprovada != true) return;
    _atualizar();
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Acesso aprovado.')));
  }

  Future<void> _recusar(Solicitacao solicitacao) async {
    final confirmada = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Recusar solicitação'),
        content: Text('Recusar a solicitação de ${solicitacao.login}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Recusar'),
          ),
        ],
      ),
    );
    if (!mounted || confirmada != true) return;
    try {
      await widget.api.recusar(solicitacao.id);
      if (!mounted) return;
      _atualizar();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Solicitação recusada.')));
    } on ApiException catch (erro) {
      if (mounted) setState(() => _erro = erro.mensagem);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Solicitacao>>(
      future: _lista,
      builder: (context, dados) => ListView(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Solicitações de acesso',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Atualizar solicitações',
                        onPressed:
                            dados.connectionState == ConnectionState.waiting
                            ? null
                            : _atualizar,
                        icon: const Icon(Icons.refresh),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (_erro case final String mensagem) ...[
                    MensagemErro(mensagem),
                    const SizedBox(height: 12),
                  ],
                  if (dados.connectionState == ConnectionState.waiting)
                    const LinearProgressIndicator(
                      semanticsLabel: 'Carregando solicitações',
                    )
                  else if (dados.error case final ApiException erro)
                    MensagemErro(erro.mensagem)
                  else if (dados.hasError)
                    const MensagemErro(
                      'Não foi possível carregar as solicitações.',
                    )
                  else if (dados.data?.isEmpty ?? true)
                    const Card.outlined(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text('Nenhuma solicitação pendente.'),
                      ),
                    )
                  else
                    for (final solicitacao in dados.data!)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card.outlined(
                          semanticContainer: false,
                          margin: EdgeInsets.zero,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  solicitacao.login,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(solicitacao.perfil.rotulo),
                                if (solicitacao.empresaInformada.isNotEmpty)
                                  Text(
                                    'Empresa informada: ${solicitacao.empresaInformada}',
                                  ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    FilledButton(
                                      onPressed: () => _aprovar(solicitacao),
                                      child: const Text('Revisar e aprovar'),
                                    ),
                                    TextButton(
                                      onPressed: () => _recusar(solicitacao),
                                      child: const Text('Recusar'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AprovarAcesso extends StatefulWidget {
  const _AprovarAcesso({
    required this.solicitacao,
    required this.api,
    required this.cadastros,
  });

  final Solicitacao solicitacao;
  final SolicitacoesApi api;
  final CadastrosApi cadastros;

  @override
  State<_AprovarAcesso> createState() => _AprovarAcessoState();
}

class _AprovarAcessoState extends State<_AprovarAcesso> {
  late final _empresas = widget.cadastros
      .listar(TipoCadastro.empresa)
      .then(
        (lista) => lista
            .where((empresa) => empresa.situacao == Situacao.ativo)
            .toList(),
      );
  final Set<int> _selecionadas = {};
  bool _salvando = false;
  String? _erro;

  bool get _gestor => widget.solicitacao.perfil == Perfil.gestorEmpresa;

  void _selecionar(int id, bool checked) {
    setState(() {
      if (checked) {
        if (_gestor) _selecionadas.clear();
        _selecionadas.add(id);
      } else {
        _selecionadas.remove(id);
      }
    });
  }

  Future<void> _aprovar() async {
    if (_salvando || _selecionadas.isEmpty) return;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      await widget.api.aprovar(widget.solicitacao.id, _selecionadas);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (erro) {
      if (mounted) {
        setState(() {
          _salvando = false;
          _erro = erro.mensagem;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text('Aprovar ${widget.solicitacao.login}'),
      content: SizedBox(
        width: 410,
        child: FutureBuilder<List<Cadastro>>(
          future: _empresas,
          builder: (context, dados) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _gestor
                    ? 'Selecione a empresa do gestor.'
                    : 'Selecione as empresas autorizadas.',
              ),
              if (widget.solicitacao.empresaInformada.isNotEmpty)
                Text(
                  'Empresa informada: ${widget.solicitacao.empresaInformada}',
                ),
              const SizedBox(height: 12),
              if (dados.connectionState == ConnectionState.waiting)
                const LinearProgressIndicator(
                  semanticsLabel: 'Carregando empresas',
                )
              else if (dados.error case final ApiException erro)
                MensagemErro(erro.mensagem)
              else if (dados.hasError)
                const MensagemErro('Não foi possível carregar as empresas.')
              else if (dados.data?.isEmpty ?? true)
                const Text(
                  'Cadastre ou ative uma empresa para liberar o acesso.',
                )
              else
                for (final empresa in dados.data!)
                  CheckboxListTile(
                    value: _selecionadas.contains(empresa.id),
                    onChanged: _salvando
                        ? null
                        : (valor) => _selecionar(empresa.id, valor ?? false),
                    title: Text(empresa.nome),
                    contentPadding: EdgeInsets.zero,
                  ),
              if (_erro case final String mensagem) MensagemErro(mensagem),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _salvando ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _salvando || _selecionadas.isEmpty ? null : _aprovar,
          child: Text(_salvando ? 'Aprovando…' : 'Aprovar acesso'),
        ),
      ],
    );
  }
}
