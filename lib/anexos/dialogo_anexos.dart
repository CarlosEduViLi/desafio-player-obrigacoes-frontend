import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../api/api_cliente.dart';
import '../validacao/validacao_texto.dart';
import '../widgets/estado_vazio.dart';
import '../widgets/mensagem_erro.dart';
import 'anexos_api.dart';
import 'arquivo_selecionado.dart';
import 'arquivos_navegador.dart';

class DialogoAnexos extends StatefulWidget {
  const DialogoAnexos({
    required this.api,
    required this.obrigacaoId,
    required this.titulo,
    required this.podeEnviar,
    this.selecionar = selecionarArquivos,
    this.salvar = salvarArquivo,
    super.key,
  });

  final AnexosApi api;
  final int obrigacaoId;
  final String titulo;
  final bool podeEnviar;
  final Future<List<ArquivoSelecionado>> Function() selecionar;
  final Future<void> Function(String, Uint8List) salvar;

  @override
  State<DialogoAnexos> createState() => _DialogoAnexosState();
}

class _DialogoAnexosState extends State<DialogoAnexos> {
  List<Anexo> _anexos = [];
  final List<ArquivoSelecionado> _pendentes = [];
  bool _carregando = true;
  bool _selecionando = false;
  bool _enviando = false;
  bool _baixando = false;
  String? _erro;

  bool get _operando => _selecionando || _enviando || _baixando;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
      _anexos = [];
    });
    try {
      final anexos = await widget.api.listar(widget.obrigacaoId);
      if (mounted) setState(() => _anexos = anexos);
    } on ApiException catch (erro) {
      if (mounted) setState(() => _erro = erro.mensagem);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _selecionar() async {
    if (_operando) return;
    setState(() {
      _selecionando = true;
      _erro = null;
    });
    try {
      final arquivos = await widget.selecionar();
      for (final arquivo in arquivos) {
        if (contemEmoji(arquivo.nome)) {
          throw ApiException(
            'Renomeie o arquivo “${arquivo.nome}” e remova os emojis antes de enviar.',
          );
        }
        if (arquivo.tamanho == 0) {
          throw ApiException('O arquivo “${arquivo.nome}” está vazio.');
        }
      }
      if (mounted) setState(() => _pendentes.addAll(arquivos));
    } on ApiException catch (erro) {
      if (mounted) setState(() => _erro = erro.mensagem);
    } catch (_) {
      if (mounted) {
        setState(
          () => _erro =
              'Não foi possível selecionar os arquivos. Tente novamente.',
        );
      }
    } finally {
      if (mounted) setState(() => _selecionando = false);
    }
  }

  Future<void> _enviar() async {
    if (_operando || _pendentes.isEmpty || !widget.podeEnviar) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      while (_pendentes.isNotEmpty) {
        final anexo = await widget.api.enviar(
          widget.obrigacaoId,
          _pendentes.first,
        );
        if (!mounted) return;
        setState(() {
          _anexos.add(anexo);
          _pendentes.removeAt(0);
        });
      }
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Arquivos enviados.')));
      }
    } on ApiException catch (erro) {
      if (mounted) {
        setState(
          () => _erro =
              'Falha ao enviar “${_pendentes.first.nome}”. ${erro.mensagem}',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _erro =
              'Não foi possível ler ou enviar o arquivo. Tente novamente.',
        );
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _baixar(Anexo anexo) async {
    if (_operando) return;
    setState(() {
      _baixando = true;
      _erro = null;
    });
    try {
      final dados = await widget.api.baixar(widget.obrigacaoId, anexo.id);
      await widget.salvar(anexo.nome, dados);
    } on ApiException catch (erro) {
      if (mounted) setState(() => _erro = erro.mensagem);
    } catch (_) {
      if (mounted) {
        setState(
          () => _erro = 'Não foi possível baixar o arquivo. Tente novamente.',
        );
      }
    } finally {
      if (mounted) setState(() => _baixando = false);
    }
  }

  String _tamanho(int tamanho) {
    if (tamanho < 1024) return 'Menos de 1 KB';
    return '${(tamanho / 1024).toStringAsFixed(1).replaceAll('.', ',')} KB';
  }

  @override
  Widget build(BuildContext context) {
    final bloqueado = _carregando || _operando;
    return PopScope(
      canPop: !_operando,
      child: AlertDialog(
        scrollable: true,
        title: const Text('Documentos anexados'),
        content: SizedBox(
          width: 560,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.titulo,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: bloqueado ? null : _carregar,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Atualizar anexos'),
                ),
              ),
              if (_carregando)
                const LinearProgressIndicator(
                  semanticsLabel: 'Carregando anexos',
                )
              else if (_anexos.isEmpty && _erro == null)
                const EstadoVazio('Nenhum documento anexado.')
              else
                for (final anexo in _anexos)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.insert_drive_file_outlined),
                    title: Text(anexo.nome),
                    subtitle: Text(_tamanho(anexo.tamanho)),
                    trailing: IconButton(
                      tooltip: 'Baixar ${anexo.nome}',
                      onPressed: bloqueado ? null : () => _baixar(anexo),
                      icon: const Icon(Icons.download_outlined),
                    ),
                  ),
              if (widget.podeEnviar) ...[
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: bloqueado ? null : _selecionar,
                    icon: const Icon(Icons.attach_file),
                    label: Text(
                      _selecionando ? 'Selecionando…' : 'Selecionar arquivos',
                    ),
                  ),
                ),
                if (_pendentes.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Arquivos para enviar',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  for (final arquivo in _pendentes)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(arquivo.nome),
                      subtitle: Text(_tamanho(arquivo.tamanho)),
                      trailing: IconButton(
                        tooltip: 'Remover ${arquivo.nome} da seleção',
                        onPressed: bloqueado
                            ? null
                            : () => setState(() => _pendentes.remove(arquivo)),
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  FilledButton.icon(
                    onPressed: bloqueado ? null : _enviar,
                    icon: const Icon(Icons.upload_outlined),
                    label: Text(_enviando ? 'Enviando…' : 'Enviar arquivos'),
                  ),
                ],
              ],
              if (_baixando)
                const LinearProgressIndicator(
                  semanticsLabel: 'Baixando arquivo',
                ),
              if (_erro case final String mensagem) ...[
                const SizedBox(height: 12),
                MensagemErro(mensagem),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _operando ? null : () => Navigator.of(context).pop(),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }
}
