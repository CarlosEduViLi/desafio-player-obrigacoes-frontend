import 'package:material_ui/material_ui.dart';

import '../prazo_obrigacao.dart';

class IndicadorPrazoObrigacao extends StatelessWidget {
  const IndicadorPrazoObrigacao(this.prazo, {super.key});
  final PrazoObrigacao prazo;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final (fundo, texto, icone) = switch (prazo) {
      PrazoObrigacao.vencida => (
        cores.errorContainer,
        cores.onErrorContainer,
        Icons.warning_amber_rounded,
      ),
      PrazoObrigacao.venceHoje => (
        cores.tertiaryContainer,
        cores.onTertiaryContainer,
        Icons.today_outlined,
      ),
      PrazoObrigacao.venceEmBreve => (
        cores.secondaryContainer,
        cores.onSecondaryContainer,
        Icons.event_outlined,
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
            Text(prazo.rotulo, style: TextStyle(color: texto)),
          ],
        ),
      ),
    );
  }
}
