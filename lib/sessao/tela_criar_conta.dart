import 'package:material_ui/material_ui.dart';

import '../validacao/validacao_texto.dart';
import '../widgets/mensagem_erro.dart';
import 'sessao_api.dart';

class TelaCriarConta extends StatefulWidget {
  const TelaCriarConta({super.key, required this.api});

  final SessaoApi api;

  @override
  State<TelaCriarConta> createState() => _TelaCriarContaState();
}

class _TelaCriarContaState extends State<TelaCriarConta> {
  static final _loginValido = RegExp(r'^[A-Za-z0-9._-]{3,100}$');
  final _formulario = GlobalKey<FormState>();
  final _login = TextEditingController();
  final _senha = TextEditingController();
  Perfil _perfil = Perfil.funcionario;
  String? _erro;
  bool _enviando = false;
  bool _contaCriada = false;
  bool _mostrarSenha = false;

  @override
  void dispose() {
    _login.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (_enviando || !_formulario.currentState!.validate()) return;
    final login = _login.text.trim();
    final senha = _senha.text;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await widget.api.cadastrar(login: login, senha: senha, perfil: _perfil);
      _contaCriada = true;
      final sessao = await widget.api.entrar(login, senha);
      if (mounted) Navigator.of(context).pop(sessao);
    } on SessaoException catch (erro) {
      if (mounted) {
        setState(() {
          _erro = _contaCriada
              ? 'Conta criada. Volte ao login e entre com suas credenciais.'
              : erro.mensagem;
        });
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Criar conta')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Card.outlined(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: EdgeInsets.all(
                      MediaQuery.sizeOf(context).width < 600 ? 20 : 32,
                    ),
                    child: Form(
                      key: _formulario,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Depois de entrar, use o convite do escritório para acessar a empresa autorizada.',
                          ),
                          const SizedBox(height: 24),
                          DropdownButtonFormField<Perfil>(
                            initialValue: _perfil,
                            decoration: const InputDecoration(
                              labelText: 'Perfil',
                            ),
                            onChanged: _enviando || _contaCriada
                                ? null
                                : (perfil) => setState(() => _perfil = perfil!),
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
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _login,
                            readOnly: _enviando || _contaCriada,
                            autocorrect: false,
                            enableSuggestions: false,
                            decoration: const InputDecoration(
                              labelText: 'Escolha um login',
                              errorMaxLines: 3,
                            ),
                            validator: (valor) =>
                                _loginValido.hasMatch(valor?.trim() ?? '')
                                ? null
                                : 'Use de 3 a 100 caracteres, sem espaços ou acentos. Você pode usar letras, números e os símbolos . _ -.',
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _senha,
                            readOnly: _enviando || _contaCriada,
                            obscureText: !_mostrarSenha,
                            autocorrect: false,
                            enableSuggestions: false,
                            onFieldSubmitted: (_) {
                              if (!_contaCriada) _enviar();
                            },
                            decoration: InputDecoration(
                              labelText: 'Crie uma senha',
                              helperText: 'Use pelo menos 12 caracteres.',
                              errorMaxLines: 2,
                              suffixIcon: IconButton(
                                tooltip: _mostrarSenha
                                    ? 'Ocultar senha'
                                    : 'Mostrar senha',
                                onPressed: _enviando
                                    ? null
                                    : () => setState(
                                        () => _mostrarSenha = !_mostrarSenha,
                                      ),
                                icon: Icon(
                                  _mostrarSenha
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: tema.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            validator: validarSenha,
                          ),
                          if (_erro case final String mensagem) ...[
                            const SizedBox(height: 12),
                            MensagemErro(mensagem),
                          ],
                          const SizedBox(height: 24),
                          if (_contaCriada && !_enviando)
                            FilledButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text('Voltar ao login'),
                            )
                          else
                            FilledButton(
                              onPressed: _enviando ? null : _enviar,
                              child: Text(
                                _enviando ? 'Criando…' : 'Criar e entrar',
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
