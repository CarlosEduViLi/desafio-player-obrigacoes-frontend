import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'mensagem_erro.dart';
import 'sessao_api.dart';

class TelaSolicitarAcesso extends StatefulWidget {
  const TelaSolicitarAcesso({super.key, required this.api});

  final SessaoApi api;

  @override
  State<TelaSolicitarAcesso> createState() => _TelaSolicitarAcessoState();
}

class _TelaSolicitarAcessoState extends State<TelaSolicitarAcesso> {
  static final _loginValido = RegExp(r'^[A-Za-z0-9._-]{3,100}$');
  final _formulario = GlobalKey<FormState>();
  final _login = TextEditingController();
  final _senha = TextEditingController();
  final _empresa = TextEditingController();
  Perfil _perfil = Perfil.funcionario;
  String? _erro;
  bool _enviando = false;
  bool _recebida = false;

  @override
  void dispose() {
    _login.dispose();
    _senha.dispose();
    _empresa.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (_enviando || !_formulario.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await widget.api.solicitarCadastro(
        login: _login.text.trim(),
        senha: _senha.text,
        perfil: _perfil,
        empresaInformada: _empresa.text.trim(),
      );
      if (!mounted) return;
      _senha.clear();
      setState(() => _recebida = true);
    } on SessaoException catch (erro) {
      if (mounted) setState(() => _erro = erro.mensagem);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Solicitar acesso')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: _recebida
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Solicitação recebida',
                            style: tema.textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Aguarde o administrador liberar seu acesso antes de entrar.',
                          ),
                          const SizedBox(height: 24),
                          FilledButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Voltar ao login'),
                          ),
                        ],
                      )
                    : _campos(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _campos() {
    return Form(
      key: _formulario,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'O administrador analisa a solicitação e libera as empresas autorizadas.',
          ),
          const SizedBox(height: 24),
          DropdownButtonFormField<Perfil>(
            initialValue: _perfil,
            decoration: const InputDecoration(labelText: 'Perfil solicitado'),
            onChanged: _enviando
                ? null
                : (perfil) => setState(() => _perfil = perfil!),
            items: [
              for (final perfil in [Perfil.funcionario, Perfil.gestorEmpresa])
                DropdownMenuItem(value: perfil, child: Text(perfil.rotulo)),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _empresa,
            readOnly: _enviando,
            maxLength: 160,
            decoration: InputDecoration(
              labelText: _perfil == Perfil.gestorEmpresa
                  ? 'Empresa que você representa'
                  : 'Empresa de referência (opcional)',
            ),
            validator: (valor) =>
                _perfil == Perfil.gestorEmpresa &&
                    (valor == null || valor.trim().isEmpty)
                ? 'Informe a empresa que você representa.'
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _login,
            readOnly: _enviando,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(labelText: 'Escolha um login'),
            validator: (valor) =>
                _loginValido.hasMatch(valor?.trim() ?? '') ? null : 'Use de 3 a 100 letras, números, pontos, hífens ou sublinhados.',
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _senha,
            readOnly: _enviando,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(
              labelText: 'Crie uma senha',
              helperText: 'Use pelo menos 12 caracteres.',
            ),
            validator: (valor) {
              final senha = valor ?? '';
              if (senha.runes.length < 12 || utf8.encode(senha).length > 72) {
                return 'Use pelo menos 12 caracteres e até 72 bytes.';
              }
              return null;
            },
          ),
          if (_erro case final String mensagem) ...[
            const SizedBox(height: 12),
            MensagemErro(mensagem),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _enviando ? null : _enviar,
            child: Text(_enviando ? 'Enviando…' : 'Enviar solicitação'),
          ),
        ],
      ),
    );
  }
}
