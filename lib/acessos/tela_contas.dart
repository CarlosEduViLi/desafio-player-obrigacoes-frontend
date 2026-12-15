import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api_cliente.dart';
import '../cadastros/cadastros_api.dart';
import '../sessao/mensagem_erro.dart';
import '../sessao/sessao_api.dart';
import 'acessos_api.dart';

typedef _Dados = ({List<ContaAcesso> contas, List<Cadastro> empresas});

class TelaContas extends StatefulWidget {
  const TelaContas({super.key, required this.api, required this.cadastros});

  final AcessosApi api;
  final CadastrosApi cadastros;

  @override
  State<TelaContas> createState() => _TelaContasState();
}

class _TelaContasState extends State<TelaContas> {
  late Future<_Dados> _dados = _carregar();
  String? _erro;
  bool _alterando = false;

  Future<_Dados> _carregar() async => (
    contas: await widget.api.listar(),
    empresas: await widget.cadastros.listar(TipoCadastro.empresa),
  );

  void _atualizar() {
    final dados = _carregar();
    setState(() {
      _erro = null;
      _dados = dados;
    });
  }

  Future<void> _abrir(
    _Acao acao,
    List<Cadastro> empresas, [
    ContaAcesso? conta,
  ]) async {
    final resultado = await showDialog<Object>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _FormularioAcesso(
        api: widget.api,
        acao: acao,
        empresas: empresas,
        conta: conta,
      ),
    );
    if (!mounted || resultado == null) return;
    if (resultado is ConviteGerado) {
      await _mostrarConvite(resultado);
    } else {
      _atualizar();
    }
  }

  Future<void> _mostrarConvite(ConviteGerado convite) {
    final data = MaterialLocalizations.of(context)
        .formatShortDate(convite.expiraEm);
    final hora = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(convite.expiraEm));
    return showDialog<void>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: const Text('Convite gerado'),
        content: SizedBox(
          width: 410,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Uso único. Válido até $data às $hora.'),
              const SizedBox(height: 16),
              SelectableText(
                convite.codigo,
                style: const TextStyle(fontFamily: 'monospace'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogo).pop(),
            child: const Text('Fechar'),
          ),
          FilledButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: convite.codigo));
              if (dialogo.mounted) Navigator.of(dialogo).pop();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Convite copiado.')),
                );
              }
            },
            child: const Text('Copiar convite'),
          ),
        ],
      ),
    );
  }

  Future<void> _mudarSituacao(ContaAcesso conta) async {
    if (_alterando) return;
    final ativa = !conta.ativa;
    final rotulo = ativa ? 'Reativar' : 'Inativar';
    final confirmada = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: Text('$rotulo conta'),
        content: Text(
          ativa
              ? 'Liberar novo login para ${conta.login}?'
              : 'Encerrar as sessões de ${conta.login} e bloquear novos logins?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogo).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogo).pop(true),
            child: Text(rotulo),
          ),
        ],
      ),
    );
    if (!mounted || confirmada != true || _alterando) return;
    setState(() => _alterando = true);
    try {
      await widget.api.mudarSituacao(conta.id, ativa);
      if (mounted) _atualizar();
    } on ApiException catch (erro) {
      if (mounted) setState(() => _erro = erro.mensagem);
    } finally {
      if (mounted) setState(() => _alterando = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_Dados>(
    future: _dados,
    builder: (context, resultado) {
      final dados = resultado.data;
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16,
                    runSpacing: 12,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Contas e acessos',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          IconButton(
                            tooltip: 'Atualizar contas',
                            onPressed: _atualizar,
                            icon: const Icon(Icons.refresh),
                          ),
                          OutlinedButton(
                            onPressed: dados == null
                                ? null
                                : () =>
                                      _abrir(_Acao.criarConta, dados.empresas),
                            child: const Text('Nova conta'),
                          ),
                          FilledButton.icon(
                            onPressed: dados == null
                                ? null
                                : () => _abrir(
                                    _Acao.gerarConvite,
                                    dados.empresas,
                                  ),
                            icon: const Icon(Icons.link),
                            label: const Text('Gerar convite'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (_erro case final String mensagem) MensagemErro(mensagem),
                  if (resultado.connectionState == ConnectionState.waiting)
                    const LinearProgressIndicator(
                      semanticsLabel: 'Carregando contas',
                    )
                  else if (resultado.error case final ApiException erro)
                    MensagemErro(erro.mensagem)
                  else if (dados == null)
                    const MensagemErro('Não foi possível carregar as contas.')
                  else if (dados.contas.isEmpty)
                    const Text(
                      'Nenhuma conta de funcionário ou gestor cadastrada.',
                    )
                  else
                    for (final conta in dados.contas)
                      _cartao(conta, dados.empresas),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );

  Widget _cartao(ContaAcesso conta, List<Cadastro> empresas) {
    final nomes = empresas
        .where((empresa) => conta.empresaIds.contains(empresa.id))
        .map((empresa) => empresa.nome);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card.outlined(
        semanticContainer: false,
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(conta.login, style: Theme.of(context).textTheme.titleMedium),
              Text(
                '${conta.perfil.rotulo} · ${conta.ativa ? 'Ativa' : 'Inativa'}',
              ),
              const SizedBox(height: 6),
              Text(
                nomes.isEmpty ? 'Sem empresas vinculadas' : nomes.join(', '),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () => _abrir(_Acao.vincular, empresas, conta),
                    child: const Text('Editar vínculos'),
                  ),
                  TextButton(
                    onPressed: _alterando ? null : () => _mudarSituacao(conta),
                    child: Text(conta.ativa ? 'Inativar' : 'Reativar'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _Acao { criarConta, vincular, gerarConvite }

class _FormularioAcesso extends StatefulWidget {
  const _FormularioAcesso({
    required this.api,
    required this.acao,
    required this.empresas,
    required this.conta,
  });

  final AcessosApi api;
  final _Acao acao;
  final List<Cadastro> empresas;
  final ContaAcesso? conta;

  @override
  State<_FormularioAcesso> createState() => _FormularioAcessoState();
}

class _FormularioAcessoState extends State<_FormularioAcesso> {
  static final _loginValido = RegExp(r'^[A-Za-z0-9._-]{3,100}$');
  final _formulario = GlobalKey<FormState>();
  final _login = TextEditingController();
  final _senha = TextEditingController();
  late final Set<int> _vinculos = {...?widget.conta?.empresaIds};
  Perfil _perfil = Perfil.funcionario;
  int? _empresa;
  bool _salvando = false;
  String? _erro;

  @override
  void dispose() {
    _login.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_salvando || !_formulario.currentState!.validate()) return;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      Object resultado = true;
      switch (widget.acao) {
        case _Acao.criarConta:
          await widget.api.criarConta(_login.text.trim(), _senha.text, _perfil);
        case _Acao.vincular:
          await widget.api.mudarEmpresas(widget.conta!.id, _vinculos);
        case _Acao.gerarConvite:
          resultado = await widget.api.gerarConvite(_empresa!, _perfil);
      }
      if (mounted) Navigator.of(context).pop(resultado);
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
    final ativas = widget.empresas
        .where((empresa) => empresa.situacao == Situacao.ativo)
        .toList();
    final titulo = switch (widget.acao) {
      _Acao.criarConta => 'Nova conta',
      _Acao.vincular => 'Vínculos de ${widget.conta!.login}',
      _Acao.gerarConvite => 'Gerar convite',
    };
    return AlertDialog(
      scrollable: true,
      title: Text(titulo),
      content: SizedBox(
        width: 410,
        child: Form(
          key: _formulario,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.acao != _Acao.vincular) ...[
                DropdownButtonFormField<Perfil>(
                  initialValue: _perfil,
                  onChanged: _salvando
                      ? null
                      : (perfil) => setState(() => _perfil = perfil!),
                  decoration: const InputDecoration(labelText: 'Perfil'),
                  items: [
                    for (final perfil in [
                      Perfil.funcionario,
                      Perfil.gestorEmpresa,
                    ])
                      DropdownMenuItem(
                        value: perfil,
                        child: Text(perfil.rotulo),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              if (widget.acao == _Acao.criarConta) ...[
                TextFormField(
                  controller: _login,
                  readOnly: _salvando,
                  decoration: const InputDecoration(labelText: 'Login'),
                  validator: (texto) =>
                      _loginValido.hasMatch(texto?.trim() ?? '') ? null : 'Use de 3 a 100 letras, números, pontos, hífens ou sublinhados.',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _senha,
                  readOnly: _salvando,
                  obscureText: true,
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: 'Senha'),
                  validator: (texto) {
                    final valor = texto ?? '';
                    return valor.runes.length >= 12 &&
                            utf8.encode(valor).length <= 72
                        ? null
                        : 'Use pelo menos 12 caracteres e até 72 bytes.';
                  },
                ),
              ],
              if (widget.acao == _Acao.gerarConvite)
                if (ativas.isEmpty)
                  const Text(
                    'Cadastre ou ative uma empresa para gerar um convite.',
                  )
                else
                  DropdownButtonFormField<int>(
                    initialValue: _empresa,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Empresa'),
                    onChanged: _salvando
                        ? null
                        : (empresa) => setState(() => _empresa = empresa),
                    validator: (empresa) =>
                        empresa == null ? 'Escolha a empresa.' : null,
                    items: [
                      for (final empresa in ativas)
                        DropdownMenuItem(
                          value: empresa.id,
                          child: Text(empresa.nome),
                        ),
                    ],
                  ),
              if (widget.acao == _Acao.vincular) ...[
                Text(
                  widget.conta!.perfil == Perfil.gestorEmpresa
                      ? 'Selecione uma empresa para o gestor.'
                      : 'Selecione as empresas autorizadas.',
                ),
                for (final empresa in widget.empresas)
                  if (empresa.situacao == Situacao.ativo ||
                      _vinculos.contains(empresa.id))
                    CheckboxListTile(
                      value: _vinculos.contains(empresa.id),
                      contentPadding: EdgeInsets.zero,
                      title: Text(empresa.nome),
                      subtitle: empresa.situacao == Situacao.inativo
                          ? const Text('Empresa inativa')
                          : null,
                      onChanged: _salvando
                          ? null
                          : (valor) =>
                                _selecionarEmpresa(empresa.id, valor ?? false),
                    ),
              ],
              if (_erro case final String mensagem) ...[
                const SizedBox(height: 12),
                MensagemErro(mensagem),
              ],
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
          onPressed:
              _salvando || widget.acao == _Acao.gerarConvite && ativas.isEmpty
              ? null
              : _salvar,
          child: Text(
            widget.acao == _Acao.gerarConvite ? 'Gerar código' : 'Salvar',
          ),
        ),
      ],
    );
  }

  void _selecionarEmpresa(int id, bool selecionada) {
    setState(() {
      if (selecionada) {
        if (widget.conta!.perfil == Perfil.gestorEmpresa) _vinculos.clear();
        _vinculos.add(id);
      } else {
        _vinculos.remove(id);
      }
    });
  }
}
