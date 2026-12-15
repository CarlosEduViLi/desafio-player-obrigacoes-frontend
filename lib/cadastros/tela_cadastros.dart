import 'package:material_ui/material_ui.dart';

import '../api/api_cliente.dart';
import '../sessao/mensagem_erro.dart';
import 'cadastros_api.dart';

class TelaCadastros extends StatefulWidget {
  const TelaCadastros({
    super.key,
    required this.tipo,
    required this.api,
    required this.podeEditar,
  });

  final TipoCadastro tipo;
  final CadastrosApi api;
  final bool podeEditar;

  @override
  State<TelaCadastros> createState() => _TelaCadastrosState();
}

class _TelaCadastrosState extends State<TelaCadastros> {
  late Future<List<Cadastro>> _lista = widget.api.listar(widget.tipo);

  void _atualizar() {
    final lista = widget.api.listar(widget.tipo);
    setState(() {
      _lista = lista;
    });
  }

  Future<void> _abrirFormulario([Cadastro? cadastro]) async {
    final salvo = await showDialog<Cadastro>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _FormularioCadastro(
        api: widget.api,
        tipo: widget.tipo,
        cadastro: cadastro,
      ),
    );
    if (!mounted || salvo == null) return;
    _atualizar();
    final acao = cadastro == null ? 'Cadastro criado' : 'Cadastro atualizado';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(acao)));
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return FutureBuilder<List<Cadastro>>(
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
                    runSpacing: 12,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          widget.tipo.titulo,
                          style: tema.textTheme.headlineSmall,
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          IconButton(
                            tooltip: 'Atualizar lista',
                            onPressed:
                                dados.connectionState == ConnectionState.waiting
                                ? null
                                : _atualizar,
                            icon: const Icon(Icons.refresh),
                          ),
                          if (widget.podeEditar)
                            FilledButton.icon(
                              onPressed: () => _abrirFormulario(),
                              icon: const Icon(Icons.add),
                              label: Text(widget.tipo.novo),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (dados.connectionState == ConnectionState.waiting)
                    const LinearProgressIndicator(
                      semanticsLabel: 'Carregando cadastros',
                    )
                  else if (dados.error case final ApiException erro)
                    MensagemErro(erro.mensagem)
                  else if (dados.hasError)
                    const MensagemErro(
                      'Não foi possível carregar os cadastros.',
                    )
                  else if (dados.data?.isEmpty ?? true)
                    const Card.outlined(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text('Nenhum cadastro disponível.'),
                      ),
                    )
                  else
                    for (final cadastro in dados.data!)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card.outlined(
                          semanticContainer: false,
                          margin: EdgeInsets.zero,
                          child: ListTile(
                            title: Text(cadastro.nome),
                            subtitle: Text(cadastro.situacao.rotulo),
                            trailing: widget.podeEditar
                                ? IconButton(
                                    tooltip: 'Editar ${cadastro.nome}',
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => _abrirFormulario(cadastro),
                                  )
                                : null,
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

class _FormularioCadastro extends StatefulWidget {
  const _FormularioCadastro({
    required this.api,
    required this.tipo,
    this.cadastro,
  });

  final CadastrosApi api;
  final TipoCadastro tipo;
  final Cadastro? cadastro;

  @override
  State<_FormularioCadastro> createState() => _FormularioCadastroState();
}

class _FormularioCadastroState extends State<_FormularioCadastro> {
  final _formulario = GlobalKey<FormState>();
  late final _nome = TextEditingController(text: widget.cadastro?.nome ?? '');
  late Situacao _situacao = widget.cadastro?.situacao ?? Situacao.inativo;
  bool _salvando = false;
  String? _erro;

  @override
  void dispose() {
    _nome.dispose();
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
                validator: (valor) => valor == null || valor.trim().isEmpty
                    ? 'Informe o nome.'
                    : null,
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
