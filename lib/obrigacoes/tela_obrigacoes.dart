import 'package:material_ui/material_ui.dart';

import '../api/api_cliente.dart';
import '../anexos/anexos_api.dart';
import '../anexos/dialogo_anexos.dart';
import '../cadastros/cadastros_api.dart';
import '../widgets/card_registro.dart';
import '../widgets/estado_vazio.dart';
import '../widgets/mensagem_erro.dart';
import 'obrigacoes_api.dart';
import 'formulario_obrigacao.dart';
import 'widgets/indicador_status_obrigacao.dart';
import 'widgets/acao_status_obrigacao.dart';

class TelaObrigacoes extends StatefulWidget {
  const TelaObrigacoes({
    required this.api,
    required this.cadastros,
    required this.podeVerResponsaveis,
    this.podeEditar = false,
    super.key,
  });

  final ObrigacoesApi api;
  final CadastrosApi cadastros;
  final bool podeVerResponsaveis;
  final bool podeEditar;

  @override
  State<TelaObrigacoes> createState() => _TelaObrigacoesState();
}

class _TelaObrigacoesState extends State<TelaObrigacoes> {
  late Future<_DadosObrigacoes> _dados = _carregar();

  Future<_DadosObrigacoes> _carregar() async {
    final obrigacoes = await widget.api.listar();
    if (obrigacoes.isEmpty) {
      return (
        obrigacoes: obrigacoes,
        empresas: const <int, String>{},
        responsaveis: const <int, String>{},
      );
    }
    final empresas = await widget.cadastros.listar(TipoCadastro.empresa);
    final responsaveis = widget.podeVerResponsaveis
        ? await widget.cadastros.listar(TipoCadastro.responsavel)
        : const <Cadastro>[];
    return (
      obrigacoes: obrigacoes,
      empresas: {for (final empresa in empresas) empresa.id: empresa.nome},
      responsaveis: {for (final pessoa in responsaveis) pessoa.id: pessoa.nome},
    );
  }

  void _atualizar() {
    final dados = _carregar();
    // O FutureBuilder só assina o novo Future no próximo frame.
    dados.ignore();
    setState(() {
      _dados = dados;
    });
  }

  Future<void> _abrirFormulario([Obrigacao? obrigacao]) async {
    final salva = await showDialog<Obrigacao>(
      context: context,
      barrierDismissible: false,
      builder: (_) => FormularioObrigacao(
        api: widget.api,
        cadastros: widget.cadastros,
        obrigacao: obrigacao,
      ),
    );
    if (!mounted || salva == null) return;
    _atualizar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          obrigacao == null ? 'Obrigação criada.' : 'Obrigação atualizada.',
        ),
      ),
    );
  }

  Future<void> _abrirAnexos(Obrigacao obrigacao) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => DialogoAnexos(
      api: AnexosApi(widget.api.api),
      obrigacaoId: obrigacao.id,
      titulo: obrigacao.titulo,
      podeEnviar: widget.podeEditar,
    ),
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<_DadosObrigacoes>(
    future: _dados,
    builder: (context, dados) {
      final carregando = dados.connectionState == ConnectionState.waiting;
      final lista = dados.data;
      return ListView(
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
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Obrigações',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          IconButton(
                            tooltip: 'Atualizar obrigações',
                            onPressed: carregando ? null : _atualizar,
                            icon: const Icon(Icons.refresh),
                          ),
                          if (widget.podeEditar)
                            FilledButton.icon(
                              onPressed: () => _abrirFormulario(),
                              icon: const Icon(Icons.add),
                              label: const Text('Nova obrigação'),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (carregando)
                    const LinearProgressIndicator(
                      semanticsLabel: 'Carregando obrigações',
                    )
                  else if (dados.hasError) ...[
                    MensagemErro(
                      dados.error is ApiException
                          ? (dados.error as ApiException).mensagem
                          : 'Não foi possível carregar as obrigações.',
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: _atualizar,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Tentar novamente'),
                      ),
                    ),
                  ] else if (lista == null || lista.obrigacoes.isEmpty)
                    const EstadoVazio('Nenhuma obrigação disponível.')
                  else
                    for (final obrigacao in lista.obrigacoes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: CardRegistro(
                          key: ValueKey(obrigacao.id),
                          titulo: obrigacao.titulo,
                          subtitulo: obrigacao.descricao,
                          acao: widget.podeEditar
                              ? IconButton(
                                  tooltip: 'Editar ${obrigacao.titulo}',
                                  onPressed: () => _abrirFormulario(obrigacao),
                                  icon: const Icon(Icons.edit_outlined),
                                )
                              : null,
                          detalhes: [
                            Text(
                              'Empresa · ${lista.empresas[obrigacao.empresaId] ?? '#${obrigacao.empresaId}'}',
                            ),
                            Text(
                              'Responsável · ${lista.responsaveis[obrigacao.responsavelId] ?? '#${obrigacao.responsavelId}'}',
                            ),
                            IndicadorStatusObrigacao(obrigacao.status),
                            TextButton.icon(
                              onPressed: () => _abrirAnexos(obrigacao),
                              icon: const Icon(Icons.attach_file),
                              label: const Text('Anexos'),
                            ),
                            if (widget.podeEditar &&
                                obrigacao.status.proximo != null)
                              AcaoStatusObrigacao(
                                obrigacao: obrigacao,
                                api: widget.api,
                                aoAtualizar: _atualizar,
                              ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}

typedef _DadosObrigacoes = ({
  List<Obrigacao> obrigacoes,
  Map<int, String> empresas,
  Map<int, String> responsaveis,
});
