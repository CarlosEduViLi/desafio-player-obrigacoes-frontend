import 'package:material_ui/material_ui.dart';

import '../../api/api_cliente.dart';
import '../../widgets/mensagem_erro.dart';
import '../obrigacoes_api.dart';

class AcaoStatusObrigacao extends StatefulWidget {
  const AcaoStatusObrigacao({
    required this.obrigacao,
    required this.api,
    required this.aoAtualizar,
    super.key,
  });

  final Obrigacao obrigacao;
  final ObrigacoesApi api;
  final VoidCallback aoAtualizar;

  @override
  State<AcaoStatusObrigacao> createState() => _AcaoStatusObrigacaoState();
}

class _AcaoStatusObrigacaoState extends State<AcaoStatusObrigacao> {
  bool _ocupado = false;
  String? _erro;

  Future<void> _avancar() async {
    final destino = widget.obrigacao.status.proximo;
    if (_ocupado || destino == null) return;
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    try {
      if (destino == StatusObrigacao.concluida) {
        final confirmou = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Concluir obrigação?'),
            content: Text(
              'Confirme a conclusão de “${widget.obrigacao.titulo}”. Após concluir, o status fica definitivo.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Concluir'),
              ),
            ],
          ),
        );
        if (confirmou != true || !mounted) return;
      }
      await widget.api.alterarStatus(widget.obrigacao.id, destino);
      if (!mounted) return;
      widget.aoAtualizar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status atualizado para ${destino.rotulo}.')),
      );
    } on ApiException catch (erro) {
      if (mounted) setState(() => _erro = erro.mensagem);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TextButton.icon(
        onPressed: _ocupado ? null : _avancar,
        icon: Icon(
          widget.obrigacao.status == StatusObrigacao.pendente
              ? Icons.play_arrow_outlined
              : Icons.check_circle_outline,
        ),
        label: Text(
          _ocupado
              ? 'Atualizando…'
              : widget.obrigacao.status == StatusObrigacao.pendente
              ? 'Iniciar'
              : 'Concluir',
        ),
      ),
      if (_erro case final String mensagem) MensagemErro(mensagem),
    ],
  );
}
