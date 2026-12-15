import 'package:material_ui/material_ui.dart';

import '../widgets/mensagem_erro.dart';
import 'sessao_api.dart';
import 'tela_criar_conta.dart';

class TelaLogin extends StatefulWidget {
  const TelaLogin({
    required this.api,
    required this.ocupado,
    required this.erro,
    required this.aoEntrar,
    required this.aoCadastrar,
    super.key,
  });

  final SessaoApi api;
  final bool ocupado;
  final String? erro;
  final Future<void> Function(String login, String senha) aoEntrar;
  final ValueChanged<Sessao> aoCadastrar;

  @override
  State<TelaLogin> createState() => _TelaLoginState();
}

class _TelaLoginState extends State<TelaLogin> {
  final _formulario = GlobalKey<FormState>();
  final _login = TextEditingController();
  final _senha = TextEditingController();
  bool _mostrarSenha = false;

  @override
  void dispose() {
    _login.dispose();
    _senha.dispose();
    super.dispose();
  }

  void _enviar() {
    if (widget.ocupado || !_formulario.currentState!.validate()) return;
    widget.aoEntrar(_login.text.trim(), _senha.text);
  }

  @override
  Widget build(BuildContext context) {
    final telaLarga = MediaQuery.sizeOf(context).width >= 900;
    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (telaLarga) const Expanded(flex: 5, child: _Apresentacao()),
          Expanded(
            flex: 7,
            child: SafeArea(
              child: SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight:
                        MediaQuery.sizeOf(context).height -
                        MediaQuery.paddingOf(context).vertical,
                  ),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 36,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 470),
                        child: Card.outlined(
                          margin: EdgeInsets.zero,
                          child: Padding(
                            padding: EdgeInsets.all(telaLarga ? 36 : 22),
                            child: _conteudo(context, telaLarga),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _conteudo(BuildContext context, bool telaLarga) {
    final tema = Theme.of(context);
    return AutofillGroup(
      onDisposeAction: AutofillContextAction.cancel,
      child: Form(
        key: _formulario,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!telaLarga) ...[
              Row(
                children: [
                  Icon(
                    Icons.assignment_outlined,
                    color: tema.colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Gerenciamento de Obrigações',
                      style: tema.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 36),
            ],
            Semantics(
              header: true,
              child: Text(
                'Entre na sua conta',
                style: tema.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Acesse suas empresas e obrigações.',
              style: tema.textTheme.bodyMedium?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 32),
            TextFormField(
              controller: _login,
              readOnly: widget.ocupado,
              autofillHints: const [AutofillHints.username],
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(labelText: 'Login'),
              validator: (valor) => valor == null || valor.trim().isEmpty
                  ? 'Informe seu login.'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _senha,
              readOnly: widget.ocupado,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              obscureText: !_mostrarSenha,
              autocorrect: false,
              enableSuggestions: false,
              onFieldSubmitted: (_) => _enviar(),
              validator: (valor) =>
                  valor == null || valor.isEmpty ? 'Informe sua senha.' : null,
              decoration: InputDecoration(
                labelText: 'Senha',
                suffixIcon: IconButton(
                  tooltip: _mostrarSenha ? 'Ocultar senha' : 'Mostrar senha',
                  onPressed: widget.ocupado
                      ? null
                      : () => setState(() => _mostrarSenha = !_mostrarSenha),
                  icon: Icon(
                    _mostrarSenha
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
            ),
            if (widget.erro case final String erro) ...[
              const SizedBox(height: 16),
              MensagemErro(erro),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: widget.ocupado ? null : _enviar,
              child: Text(widget.ocupado ? 'Entrando…' : 'Entrar'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: widget.ocupado
                  ? null
                  : () async {
                      final sessao = await Navigator.of(context).push<Sessao>(
                        MaterialPageRoute<Sessao>(
                          builder: (_) => TelaCriarConta(api: widget.api),
                        ),
                      );
                      if (mounted && sessao != null) widget.aoCadastrar(sessao);
                    },
              child: const Text('Criar conta'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Apresentacao extends StatelessWidget {
  const _Apresentacao();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF17362A),
      child: LayoutBuilder(
        builder: (context, limites) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: limites.maxHeight),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: limites.maxWidth * 0.14,
                  vertical: 48,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD9E6B9),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.assignment_outlined,
                        size: 30,
                        color: Color(0xFF17362A),
                      ),
                    ),
                    const SizedBox(height: 36),
                    const Text(
                      'Gerenciamento de obrigações',
                      style: TextStyle(
                        color: Color(0xFFF4F2E8),
                        fontSize: 43,
                        height: 1.09,
                        letterSpacing: -1.3,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Acompanhe as obrigações e os documentos dos clientes do escritório.',
                      style: TextStyle(
                        color: Color(0xFFCCD9CF),
                        fontSize: 17,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
