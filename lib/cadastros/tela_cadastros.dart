import 'package:material_ui/material_ui.dart';

import '../api/api_cliente.dart';
import '../validacao/validacao_texto.dart';
import '../widgets/card_registro.dart';
import '../widgets/estado_vazio.dart';
import '../widgets/mensagem_erro.dart';
import '../widgets/campo_busca.dart';
import '../widgets/pagina_lista.dart';
import '../widgets/selo_registro.dart';
import 'cadastros_api.dart';

class TelaCadastros extends StatefulWidget {
  const TelaCadastros({
    super.key,
    required this.tipo,
    required this.api,
    required this.podeEditar,
    this.podeCriar,
  });

  final TipoCadastro tipo;
  final CadastrosApi api;
  final bool podeEditar;
  final bool? podeCriar;

  @override
  State<TelaCadastros> createState() => _TelaCadastrosState();
}

class _TelaCadastrosState extends State<TelaCadastros> {
  late Future<List<Cadastro>> _lista = widget.api.listar(widget.tipo);
  final _busca = TextEditingController();

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  void _atualizar() {
    final lista = widget.api.listar(widget.tipo);
    lista.ignore();
    setState(() {
      _lista = lista;
    });
  }

  Future<void> _abrirFormulario([Cadastro? cadastro]) async {
    List<Cadastro> empresas = const [];
    if (widget.tipo == TipoCadastro.responsavel) {
      try {
        empresas = await widget.api.listar(TipoCadastro.empresa);
      } on ApiException catch (erro) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(erro.mensagem)));
        }
        return;
      }
      if (!mounted) return;
    }
    final salvo = await showDialog<Cadastro>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _FormularioCadastro(
        api: widget.api,
        tipo: widget.tipo,
        cadastro: cadastro,
        empresas: empresas,
      ),
    );
    if (!mounted || salvo == null) return;
    _atualizar();
    final acao = cadastro == null ? 'Cadastro criado' : 'Cadastro atualizado';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(acao)));
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Cadastro>>(
    future: _lista,
    builder: (context, dados) {
      final carregando = dados.connectionState == ConnectionState.waiting;
      final lista = dados.data ?? [];
      final consulta = normalizarBusca(_busca.text);
      final encontrados = lista
          .where((item) => normalizarBusca(item.nome).contains(consulta))
          .toList();
      final empresas = widget.tipo == TipoCadastro.empresa;
      return PaginaLista(
        titulo: widget.tipo.titulo,
        descricao: empresas
            ? 'Consulte as empresas atendidas e a situação de cada cadastro.'
            : 'Consulte quem pode ser atribuído às obrigações do escritório.',
        acoes: [
          IconButton.outlined(
            tooltip: 'Atualizar lista',
            onPressed: carregando ? null : _atualizar,
            icon: const Icon(Icons.refresh),
          ),
          if (widget.podeCriar ?? widget.podeEditar)
            FilledButton.icon(
              onPressed: () => _abrirFormulario(),
              icon: const Icon(Icons.add),
              label: Text(widget.tipo.novo),
            ),
        ],
        conteudo: [
          if (carregando)
            const LinearProgressIndicator(
              semanticsLabel: 'Carregando cadastros',
            )
          else if (dados.hasError) ...[
            MensagemErro(
              dados.error is ApiException
                  ? (dados.error as ApiException).mensagem
                  : 'Não foi possível carregar os cadastros.',
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                onPressed: _atualizar,
                child: const Text('Tentar novamente'),
              ),
            ),
          ] else if (lista.isEmpty)
            const EstadoVazio('Nenhum cadastro disponível.')
          else ...[
            CampoBusca(
              rotulo: empresas ? 'Buscar empresas' : 'Buscar responsáveis',
              controller: _busca,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            if (encontrados.isEmpty)
              const EstadoVazio(
                'Nenhum cadastro corresponde à busca.',
                icone: Icons.search_off,
              )
            else
              for (final cadastro in encontrados)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: CardRegistro(
                    titulo: cadastro.nome,
                    destaque: SeloRegistro(
                      cadastro.situacao.rotulo,
                      ativo: cadastro.situacao == Situacao.ativo,
                    ),
                    subtitulo: empresas
                        ? null
                        : (cadastro.login == null
                              ? 'Sem conta de acesso'
                              : 'Acesso: ${cadastro.login}'),
                    detalhes: [
                      if (!empresas &&
                          !cadastro.podeEditar &&
                          widget.podeEditar)
                        const Text(
                          'Cadastro compartilhado. Solicite alterações ao administrador.',
                        ),
                    ],
                    acao: widget.podeEditar && cadastro.podeEditar
                        ? IconButton(
                            tooltip: 'Editar ${cadastro.nome}',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _abrirFormulario(cadastro),
                          )
                        : null,
                  ),
                ),
          ],
        ],
      );
    },
  );
}

class _FormularioCadastro extends StatefulWidget {
  const _FormularioCadastro({
    required this.api,
    required this.tipo,
    this.cadastro,
    this.empresas = const [],
  });

  final CadastrosApi api;
  final TipoCadastro tipo;
  final Cadastro? cadastro;
  final List<Cadastro> empresas;

  @override
  State<_FormularioCadastro> createState() => _FormularioCadastroState();
}

class _FormularioCadastroState extends State<_FormularioCadastro> {
  final _formulario = GlobalKey<FormState>();
  final _login = TextEditingController();
  final _senha = TextEditingController();
  late final Set<int> _empresas = {...?widget.cadastro?.empresaIds};
  bool _criarAcesso = false;
  bool _mostrarSenha = false;
  late final _nome = TextEditingController(text: widget.cadastro?.nome ?? '');
  late Situacao _situacao = widget.cadastro?.situacao ?? Situacao.inativo;
  bool _salvando = false;
  String? _erro;

  @override
  void dispose() {
    _nome.dispose();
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
      final novo = await widget.api.salvar(
        widget.tipo,
        id: widget.cadastro?.id,
        nome: _nome.text.trim(),
        situacao: _situacao,
        empresaIds: widget.tipo == TipoCadastro.responsavel ? _empresas : null,
        login: _criarAcesso ? _login.text.trim() : null,
        senha: _criarAcesso ? _senha.text : null,
      );
      if (mounted) Navigator.of(context).pop(novo);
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
      title: Text(
        widget.cadastro == null ? widget.tipo.novo : widget.tipo.editar,
      ),
      content: SizedBox(
        width: 390,
        child: Form(
          key: _formulario,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nome,
                autofocus: true,
                readOnly: _salvando,
                maxLength: 150,
                decoration: const InputDecoration(labelText: 'Nome'),
                validator: (valor) {
                  if (valor == null || valor.trim().isEmpty) {
                    return 'Informe o nome.';
                  }
                  if (contemEmoji(valor)) {
                    return 'Use um nome sem emojis.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<Situacao>(
                initialValue: _situacao,
                onChanged: _salvando
                    ? null
                    : (valor) => setState(() => _situacao = valor!),
                decoration: const InputDecoration(labelText: 'Situação'),
                items: [
                  for (final situacao in Situacao.values)
                    DropdownMenuItem(
                      value: situacao,
                      child: Text(situacao.rotulo),
                    ),
                ],
              ),
              if (widget.tipo == TipoCadastro.responsavel) ...[
                const SizedBox(height: 16),
                FormField<Set<int>>(
                  initialValue: _empresas,
                  validator: (_) => _empresas.isEmpty
                      ? 'Selecione ao menos uma empresa.'
                      : null,
                  builder: (campo) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Empresas do responsável'),
                      for (final empresa in widget.empresas)
                        if (empresa.situacao == Situacao.ativo ||
                            _empresas.contains(empresa.id))
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(empresa.nome),
                            value: _empresas.contains(empresa.id),
                            onChanged: _salvando
                                ? null
                                : (valor) => setState(() {
                                    if (valor == true) {
                                      _empresas.add(empresa.id);
                                    } else {
                                      _empresas.remove(empresa.id);
                                    }
                                    campo.didChange(_empresas);
                                  }),
                          ),
                      if (campo.errorText != null)
                        Text(
                          campo.errorText!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (widget.cadastro?.login != null)
                  Text('Conta de acesso: ${widget.cadastro!.login}')
                else ...[
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Criar acesso para este responsável'),
                    subtitle: const Text(
                      'Permite consultar suas obrigações e enviar arquivos.',
                    ),
                    value: _criarAcesso,
                    onChanged: _salvando
                        ? null
                        : (valor) => setState(() => _criarAcesso = valor),
                  ),
                  if (_criarAcesso) ...[
                    TextFormField(
                      controller: _login,
                      readOnly: _salvando,
                      decoration: const InputDecoration(
                        labelText: 'Login',
                        errorMaxLines: 3,
                      ),
                      validator: (valor) =>
                          RegExp(r'^[A-Za-z0-9._-]{3,100}$')
                              .hasMatch(valor?.trim() ?? '')
                          ? null
                          : 'Use de 3 a 100 caracteres, sem espaços ou acentos.',
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _senha,
                      readOnly: _salvando,
                      obscureText: !_mostrarSenha,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: 'Senha',
                        errorMaxLines: 3,
                        suffixIcon: IconButton(
                          tooltip: _mostrarSenha
                              ? 'Ocultar senha'
                              : 'Mostrar senha',
                          onPressed: () =>
                              setState(() => _mostrarSenha = !_mostrarSenha),
                          icon: Icon(
                            _mostrarSenha
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                        ),
                      ),
                      validator: validarSenha,
                    ),
                  ],
                ],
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
          onPressed: _salvando ? null : _salvar,
          child: Text(_salvando ? 'Salvando…' : 'Salvar'),
        ),
      ],
    );
  }
}
