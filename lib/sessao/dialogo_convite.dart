import 'package:material_ui/material_ui.dart';

import '../widgets/mensagem_erro.dart';
import 'sessao_api.dart';

class DialogoConvite extends StatefulWidget {
  const DialogoConvite({super.key, required this.api});

  final SessaoApi api;

  @override
  State<DialogoConvite> createState() => _DialogoConviteState();
}

class _DialogoConviteState extends State<DialogoConvite> {
  final _codigo = TextEditingController();
  bool _ocupado = false;
  String? _erro;

  @override
  void dispose() {
    _codigo.dispose();
    super.dispose();
  }

  Future<void> _resgatar() async {
    final codigo = _codigo.text.trim();
    if (_ocupado) return;
    if (!RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(codigo)) {
      setState(() => _erro = 'Informe o código completo do convite.');
      return;
    }
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    try {
      final sessao = await widget.api.resgatarConvite(codigo);
      if (mounted) Navigator.of(context).pop(sessao);
    } on SessaoException catch (erro) {
      if (mounted) {
        setState(() {
          _ocupado = false;
          _erro = erro.mensagem;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Usar convite'),
    content: SizedBox(
      width: 410,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _codigo,
            autofocus: true,
            readOnly: _ocupado,
            autocorrect: false,
            enableSuggestions: false,
            onSubmitted: (_) => _resgatar(),
            decoration: const InputDecoration(labelText: 'Código do convite'),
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
        onPressed: _ocupado ? null : () => Navigator.of(context).pop(),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _ocupado ? null : _resgatar,
        child: Text(_ocupado ? 'Validando…' : 'Resgatar convite'),
      ),
    ],
  );
}
