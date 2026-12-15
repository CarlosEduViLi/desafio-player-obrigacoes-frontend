import 'package:material_ui/material_ui.dart';

import 'mensagem_erro.dart';
import 'sessao_api.dart';

class TelaSessao extends StatelessWidget {
  const TelaSessao({
    required this.sessao,
    required this.ocupado,
    required this.erro,
    required this.aoSair,
    super.key,
  });

  final Sessao sessao;
  final bool ocupado;
  final String? erro;
  final Future<void> Function() aoSair;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gerenciamento de Obrigações'),
        leading: const Icon(Icons.assignment_outlined),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card.outlined(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Sessão ativa',
                          style: tema.textTheme.headlineSmall,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(sessao.login, style: tema.textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(sessao.perfil.rotulo),
                      if (erro case final String mensagem) ...[
                        const SizedBox(height: 16),
                        MensagemErro(mensagem),
                      ],
                      const SizedBox(height: 24),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: ocupado ? null : aoSair,
                          icon: const Icon(Icons.logout),
                          label: Text(ocupado ? 'Saindo…' : 'Sair'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
