import 'package:material_ui/material_ui.dart';

import '../api/api_cliente.dart';
import '../anexos/anexos_api.dart';
import '../anexos/dialogo_anexos.dart';
import '../cadastros/cadastros_api.dart';
import '../widgets/campo_busca.dart';
import '../widgets/card_registro.dart';
import '../widgets/pagina_lista.dart';
import '../widgets/estado_vazio.dart';
import '../widgets/mensagem_erro.dart';
import 'obrigacoes_api.dart';
import 'formulario_obrigacao.dart';
import 'prazo_obrigacao.dart';
import 'widgets/indicador_prazo_obrigacao.dart';
import 'widgets/indicador_status_obrigacao.dart';
import 'widgets/acao_status_obrigacao.dart';

class TelaObrigacoes extends StatefulWidget {
  const TelaObrigacoes({
    required this.api,
    required this.cadastros,
    required this.podeVerResponsaveis,
    this.podeEditar = false,
    this.podeEnviarAnexos,
    this.relogio,
    super.key,
  });

  final ObrigacoesApi api;
  final CadastrosApi cadastros;
  final bool podeVerResponsaveis;
  final bool podeEditar;
  final bool? podeEnviarAnexos;
  final DateTime Function()? relogio;

  @override
  State<TelaObrigacoes> createState() => _TelaObrigacoesState();
}

class _TelaObrigacoesState extends State<TelaObrigacoes> {
  late Future<_DadosObrigacoes> _dados = _carregar();
  final _busca = TextEditingController();
  StatusObrigacao? _status;

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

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
      podeEnviar: widget.podeEnviarAnexos ?? widget.podeEditar,
    ),
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<_DadosObrigacoes>(
    future: _dados,
    builder: (context, dados) {
      final carregando = dados.connectionState == ConnectionState.waiting;
      final lista = dados.data;
      final consulta = normalizarBusca(_busca.text);
      final hoje = (widget.relogio ?? DateTime.now)();
      final obrigacoes = ordenarObrigacoes(
        lista?.obrigacoes.where((item) {
              if (_status != null && item.status != _status) return false;
              return [
                item.titulo,
                item.descricao ?? '',
                lista.empresas[item.empresaId] ?? '',
                lista.responsaveis[item.responsavelId] ?? '',
              ].any((texto) => normalizarBusca(texto).contains(consulta));
            }) ??
            const <Obrigacao>[],
      );
      return PaginaLista(
        titulo: 'Obrigações',
        descricao:
            'Acompanhe o andamento das entregas e consulte seus documentos.',
        acoes: [
          IconButton.outlined(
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
        conteudo: [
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
              child: OutlinedButton(
                onPressed: _atualizar,
                child: const Text('Tentar novamente'),
              ),
            ),
          ] else if (lista == null || lista.obrigacoes.isEmpty)
            const EstadoVazio(
              'Nenhuma obrigação disponível.',
              icone: Icons.assignment_outlined,
            )
          else ...[
            CampoBusca(
              rotulo: 'Buscar obrigações',
              controller: _busca,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final status in [null, ...StatusObrigacao.values])
                  ChoiceChip(
                    label: Text(
                      status == null
                          ? 'Todas'
                          : '${status.rotulo} · ${lista.obrigacoes.where((item) => item.status == status).length}',
                    ),
                    selected: _status == status,
                    onSelected: (_) => setState(() => _status = status),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            if (obrigacoes.isEmpty)
              const EstadoVazio(
                'Nenhuma obrigação corresponde à busca ou ao filtro.',
                icone: Icons.search_off,
              )
            else
              for (final obrigacao in obrigacoes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _cartao(obrigacao, lista, hoje),
                ),
          ],
        ],
      );
    },
  );

  Widget _cartao(
    Obrigacao obrigacao,
    _DadosObrigacoes lista,
    DateTime hoje,
  ) => CardRegistro(
    key: ValueKey(obrigacao.id),
    titulo: obrigacao.titulo,
    subtitulo: obrigacao.descricao,
    destaque: IndicadorStatusObrigacao(obrigacao.status),
    acao: widget.podeEditar
        ? IconButton(
            tooltip: 'Editar ${obrigacao.titulo}',
            onPressed: () => _abrirFormulario(obrigacao),
            icon: const Icon(Icons.edit_outlined),
          )
        : null,
    detalhes: [
      Text(
        obrigacao.dataVencimento == null
            ? 'Sem vencimento'
            : 'Vencimento: ${formatarVencimento(obrigacao.dataVencimento!)}',
      ),
      if (classificarPrazo(obrigacao, hoje: hoje) case final prazo?)
        IndicadorPrazoObrigacao(prazo),
      Text(
        'Empresa · ${lista.empresas[obrigacao.empresaId] ?? '#${obrigacao.empresaId}'}',
      ),
      Text(
        'Responsável · ${lista.responsaveis[obrigacao.responsavelId] ?? '#${obrigacao.responsavelId}'}',
      ),
    ],
    acoes: [
      TextButton.icon(
        onPressed: () => _abrirAnexos(obrigacao),
        icon: const Icon(Icons.attach_file),
        label: const Text('Anexos'),
      ),
      if (widget.podeEditar && obrigacao.status.proximo != null)
        AcaoStatusObrigacao(
          obrigacao: obrigacao,
          api: widget.api,
          aoAtualizar: _atualizar,
        ),
    ],
  );
}

typedef _DadosObrigacoes = ({
  List<Obrigacao> obrigacoes,
  Map<int, String> empresas,
  Map<int, String> responsaveis,
});
