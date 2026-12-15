import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api_cliente.dart';
import '../cadastros/cadastros_api.dart';
import '../sessao/sessao_api.dart';
import '../validacao/validacao_texto.dart';
import '../widgets/mensagem_erro.dart';
import '../widgets/campo_busca.dart';
import '../widgets/card_registro.dart';
import '../widgets/estado_vazio.dart';
import '../widgets/pagina_lista.dart';
import '../widgets/selo_registro.dart';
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
  final _busca = TextEditingController();

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  String? _erro;
  bool _alterando = false;

  Future<_Dados> _carregar() async => (
    contas: await widget.api.listar(),
    empresas: await widget.cadastros.listar(TipoCadastro.empresa),
  );

  void _atualizar() {
    final dados = _carregar();
    dados.ignore();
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

  Future<void> _vincularResponsavel(ContaAcesso conta) async {
    try {
      final pessoas = await widget.cadastros.listar(TipoCadastro.responsavel);
      if (!mounted) return;
      int? selecionado = conta.responsavelId;
      final confirmar = await showDialog<bool>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, atualizar) => AlertDialog(
            title: Text('Responsável de ${conta.login}'),
            content: SizedBox(
              width: 410,
              child: DropdownButtonFormField<int>(
                initialValue: selecionado,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Responsável'),
                items: [
                  const DropdownMenuItem<int>(
                    value: null,
                    child: Text('Sem responsável (bloqueia acesso)'),
                  ),
                  for (final pessoa in pessoas)
                    DropdownMenuItem(
                      value: pessoa.id,
                      child: Text(pessoa.nome),
                    ),
                ],
                onChanged: (id) => atualizar(() => selecionado = id),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Salvar'),
              ),
            ],
          ),
        ),
      );
      if (!mounted || confirmar != true) return;
      await widget.api.vincularResponsavel(conta.id, selecionado);
      if (mounted) _atualizar();
    } on ApiException catch (erro) {
      if (mounted) setState(() => _erro = erro.mensagem);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_Dados>(
    future: _dados,
    builder: (context, resultado) {
      final dados = resultado.data;
      final carregando = resultado.connectionState == ConnectionState.waiting;
      final consulta = normalizarBusca(_busca.text);
      final contas =
          dados?.contas
              .where((conta) => normalizarBusca(conta.login).contains(consulta))
              .toList() ??
          [];
      return PaginaLista(
        titulo: 'Contas e acessos',
        descricao: 'Gerencie convites, contas e as empresas liberadas para cada pessoa.',
        acoes: [
          IconButton.outlined(
            tooltip: 'Atualizar contas',
            onPressed: carregando ? null : _atualizar,
            icon: const Icon(Icons.refresh),
          ),
          OutlinedButton(
            onPressed: dados == null || carregando
                ? null
                : () => _abrir(_Acao.criarConta, dados.empresas),
            child: const Text('Nova conta'),
          ),
          FilledButton.icon(
            onPressed: dados == null || carregando
                ? null
                : () => _abrir(_Acao.gerarConvite, dados.empresas),
            icon: const Icon(Icons.link),
            label: const Text('Gerar convite'),
          ),
        ],
        conteudo: [
          if (_erro case final mensagem?) ...[
            MensagemErro(mensagem),
            const SizedBox(height: 12),
          ],
          if (carregando)
            const LinearProgressIndicator(semanticsLabel: 'Carregando contas')
          else if (dados == null) ...[
            MensagemErro(
              resultado.error is ApiException
                  ? (resultado.error as ApiException).mensagem
                  : 'Não foi possível carregar as contas.',
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                onPressed: _atualizar,
                child: const Text('Tentar novamente'),
              ),
            ),
          ] else if (dados.contas.isEmpty)
            const EstadoVazio(
              'Nenhuma conta de funcionário ou gestor cadastrada.',
            )
          else ...[
            CampoBusca(
              rotulo: 'Buscar por login',
              controller: _busca,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            if (contas.isEmpty)
              const EstadoVazio(
                'Nenhuma conta corresponde à busca.',
                icone: Icons.search_off,
              )
            else
              for (final conta in contas) _cartao(conta, dados.empresas),
          ],
        ],
      );
    },
  );

  Widget _cartao(ContaAcesso conta, List<Cadastro> empresas) {
    final nomes = empresas
        .where((empresa) => conta.empresaIds.contains(empresa.id))
        .map((empresa) => empresa.nome);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CardRegistro(
        titulo: conta.login,
        destaque: SeloRegistro(
          '${conta.perfil.rotulo} · ${conta.ativa ? 'Ativa' : 'Inativa'}',
          ativo: conta.ativa,
        ),
        subtitulo: nomes.isEmpty ? 'Sem empresas vinculadas' : nomes.join(', '),
        acoes: [
          if (conta.perfil == Perfil.funcionario)
            TextButton.icon(
              onPressed: _alterando ? null : () => _vincularResponsavel(conta),
              icon: const Icon(Icons.person_outline),
              label: const Text('Vincular responsável'),
            ),
          TextButton.icon(
            onPressed: _alterando
                ? null
                : () => _abrir(_Acao.vincular, empresas, conta),
            icon: const Icon(Icons.business_outlined),
            label: const Text('Editar vínculos'),
          ),
          TextButton.icon(
            onPressed: _alterando ? null : () => _mudarSituacao(conta),
            icon: Icon(
              conta.ativa ? Icons.person_off_outlined : Icons.person_outline,
            ),
            label: Text(conta.ativa ? 'Inativar' : 'Reativar'),
          ),
        ],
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
                  decoration: const InputDecoration(
                    labelText: 'Login',
                    errorMaxLines: 3,
                  ),
                  validator: (texto) =>
                      _loginValido.hasMatch(texto?.trim() ?? '') ? null : 'Use de 3 a 100 caracteres, sem espaços ou acentos. Você pode usar letras, números e os símbolos . _ -.',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _senha,
                  readOnly: _salvando,
                  obscureText: true,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'Senha',
                    errorMaxLines: 2,
                  ),
                  validator: validarSenha,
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
                Text('Selecione as empresas autorizadas.'),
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
        _vinculos.add(id);
      } else {
        _vinculos.remove(id);
      }
    });
  }
}
