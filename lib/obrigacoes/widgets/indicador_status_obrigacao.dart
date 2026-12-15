import 'package:material_ui/material_ui.dart';

import '../obrigacoes_api.dart';

class IndicadorStatusObrigacao extends StatelessWidget {
  const IndicadorStatusObrigacao(this.status, {super.key});

  final StatusObrigacao status;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final (fundo, texto, icone) = switch (status) {
      StatusObrigacao.pendente => (
        cores.surfaceContainerHighest,
        cores.onSurface,
        Icons.schedule_outlined,
      ),
      StatusObrigacao.emAndamento => (
        cores.tertiaryContainer,
        cores.onTertiaryContainer,
        Icons.pending_actions_outlined,
      ),
      StatusObrigacao.concluida => (
        cores.primaryContainer,
        cores.onPrimaryContainer,
        Icons.check_circle_outline,
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone, size: 16, color: texto),
            const SizedBox(width: 6),
            Text(status.rotulo, style: TextStyle(color: texto)),
          ],
        ),
      ),
    );
  }
}
