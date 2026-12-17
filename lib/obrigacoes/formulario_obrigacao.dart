import 'package:material_ui/material_ui.dart';

import '../api/api_cliente.dart';
import '../cadastros/cadastros_api.dart';
import '../widgets/mensagem_erro.dart';
import 'obrigacoes_api.dart';
import 'prazo_obrigacao.dart';

class FormularioObrigacao extends StatefulWidget {
  const FormularioObrigacao({
    required this.api,
    required this.cadastros,
    this.obrigacao,
    super.key,
  });

  final ObrigacoesApi api;
  final CadastrosApi cadastros;
  final Obrigacao? obrigacao;

  @override
  State<FormularioObrigacao> createState() => _FormularioObrigacaoState();
}

class _FormularioObrigacaoState extends State<FormularioObrigacao> {
  final _formulario = GlobalKey<FormState>();
  late final _titulo = TextEditingController(text: widget.obrigacao?.titulo);
  late final _descricao = TextEditingController(
    text: widget.obrigacao?.descricao,
  );
  late int? _empresaId = widget.obrigacao?.empresaId;
  late int? _responsavelId = widget.obrigacao?.responsavelId;
  late DateTime? _dataVencimento = widget.obrigacao?.dataVencimento;
  late final _vencimento = TextEditingController(
    text: _dataVencimento == null ? '' : formatarVencimento(_dataVencimento!),
  );
  late Future<_Vinculos> _vinculos = _carregar();
  bool _salvando = false;
  String? _erro;

  @override
  void dispose() {
    _titulo.dispose();
    _descricao.dispose();
    _vencimento.dispose();
    super.dispose();
  }

  Future<_Vinculos> _carregar() async {
    final empresas = await widget.cadastros.listar(TipoCadastro.empresa);
    final responsaveis = await widget.cadastros.listar(
      TipoCadastro.responsavel,
    );
    return (
      empresas: _opcoes(empresas, widget.obrigacao?.empresaId, 'Empresa'),
      responsaveis: _opcoes(
        responsaveis,
        widget.obrigacao?.responsavelId,
        'Responsável',
      ),
    );
  }

  List<Cadastro> _opcoes(List<Cadastro> lista, int? atual, String rotulo) => [
    ...lista.where(
      (item) => item.situacao == Situacao.ativo || item.id == atual,
    ),
    if (atual != null && !lista.any((item) => item.id == atual))
      Cadastro(id: atual, nome: '$rotulo #$atual', situacao: Situacao.inativo),
  ];

  void _recarregar() {
    final vinculos = _carregar();
    vinculos.ignore();
    setState(() {
      _vinculos = vinculos;
    });
  }

  Future<void> _salvar() async {
    if (_salvando || !_formulario.currentState!.validate()) return;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      final obrigacao = await widget.api.salvar(
        id: widget.obrigacao?.id,
        titulo: _titulo.text.trim(),
        descricao: _descricao.text.isEmpty ? null : _descricao.text,
        empresaId: _empresaId!,
        responsavelId: _responsavelId!,
        dataVencimento: _dataVencimento,
      );
      if (mounted) Navigator.of(context).pop(obrigacao);
    } on ApiException catch (erro) {
      if (mounted) setState(() => _erro = erro.mensagem);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _selecionarVencimento() async {
    if (_salvando) return;
    final data = await showDatePicker(
      context: context,
      initialDate: _dataVencimento,
      firstDate: DateTime(1000),
      lastDate: DateTime(9999, 12, 31),
      helpText: 'Data de vencimento',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
    if (!mounted || data == null) return;
    setState(() {
      _dataVencimento = data;
      _vencimento.text = formatarVencimento(data);
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_Vinculos>(
    future: _vinculos,
    builder: (context, dados) {
      final vinculos = dados.data;
      final carregando = dados.connectionState == ConnectionState.waiting;
      final responsaveis =
          vinculos?.responsaveis
              .where(
                (pessoa) =>
                    pessoa.empresaIds.contains(_empresaId) ||
                    (pessoa.id == widget.obrigacao?.responsavelId &&
                        _empresaId == widget.obrigacao?.empresaId),
              )
              .toList() ??
          <Cadastro>[];
      return PopScope(
        canPop: !_salvando,
        child: AlertDialog(
          scrollable: true,
          title: Text(
            widget.obrigacao == null ? 'Nova obrigação' : 'Editar obrigação',
          ),
          content: SizedBox(
            width: 480,
            child: carregando
                ? const LinearProgressIndicator(
                    semanticsLabel: 'Carregando empresas e responsáveis',
                  )
                : dados.hasError
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MensagemErro(
                        dados.error is ApiException
                            ? (dados.error as ApiException).mensagem
                            : 'Não foi possível carregar empresas e responsáveis.',
                      ),
                      TextButton(
                        onPressed: _recarregar,
                        child: const Text('Tentar novamente'),
                      ),
                    ],
                  )
                : Form(
                    key: _formulario,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _titulo,
                          readOnly: _salvando,
                          autofocus: true,
                          maxLength: 150,
                          decoration: const InputDecoration(
                            labelText: 'Título',
                          ),
                          validator: (texto) {
                            if (texto == null || texto.trim().isEmpty) {
                              return 'Informe o título.';
                            }
                            if (texto.trim().length > 150) {
                              return 'Use até 150 caracteres no título.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _descricao,
                          readOnly: _salvando,
                          maxLength: 2000,
                          minLines: 3,
                          maxLines: 6,
                          decoration: const InputDecoration(
                            labelText: 'Descrição (opcional)',
                          ),
                          validator: (texto) => (texto?.length ?? 0) > 2000
                              ? 'Use até 2000 caracteres na descrição.'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          initialValue: _empresaId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Empresa',
                            helperText: vinculos!.empresas.isEmpty
                                ? 'Nenhuma empresa ativa disponível.'
                                : null,
                          ),
                          items: [
                            for (final empresa in vinculos.empresas)
                              DropdownMenuItem(
                                value: empresa.id,
                                child: Text(
                                  '${empresa.nome}${empresa.situacao == Situacao.inativo ? ' (inativa, vínculo atual)' : ''}',
                                ),
                              ),
                          ],
                          onChanged: _salvando
                              ? null
                              : (id) => setState(() {
                                  _empresaId = id;
                                  _responsavelId = null;
                                }),
                          validator: (id) =>
                              id == null ? 'Selecione a empresa.' : null,
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<int>(
                          key: ValueKey(_empresaId),
                          initialValue: _responsavelId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Responsável',
                            helperText: responsaveis.isEmpty
                                ? 'Selecione a empresa e cadastre um responsável vinculado a ela.'
                                : null,
                          ),
                          items: [
                            for (final pessoa in responsaveis)
                              DropdownMenuItem(
                                value: pessoa.id,
                                child: Text(
                                  '${pessoa.nome}${pessoa.situacao == Situacao.inativo ? ' (inativo, vínculo atual)' : ''}',
                                ),
                              ),
                          ],
                          onChanged: _salvando
                              ? null
                              : (id) => _responsavelId = id,
                          validator: (id) =>
                              id == null ? 'Selecione o responsável.' : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          key: const ValueKey('dataVencimento'),
                          controller: _vencimento,
                          readOnly: true,
                          enabled: !_salvando,
                          onTap: _selecionarVencimento,
                          decoration: InputDecoration(
                            labelText: 'Data de vencimento',
                            hintText: 'Selecione uma data',
                            helperText:
                                widget.obrigacao != null &&
                                    _dataVencimento == null
                                ? 'Sem vencimento. Informe quando a data for conhecida.'
                                : null,
                            suffixIcon: IconButton(
                              tooltip: 'Selecionar vencimento',
                              onPressed: _salvando
                                  ? null
                                  : _selecionarVencimento,
                              icon: const Icon(Icons.calendar_month_outlined),
                            ),
                          ),
                          validator: (_) =>
                              widget.obrigacao == null &&
                                  _dataVencimento == null
                              ? 'Informe a data de vencimento.'
                              : null,
                        ),
                        if (_erro case final String mensagem) ...[
                          const SizedBox(height: 16),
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
                  _salvando || carregando || dados.hasError || vinculos == null
                  ? null
                  : _salvar,
              child: Text(_salvando ? 'Salvando…' : 'Salvar'),
            ),
          ],
        ),
      );
    },
  );
}

typedef _Vinculos = ({List<Cadastro> empresas, List<Cadastro> responsaveis});
