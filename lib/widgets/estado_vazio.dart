import 'package:material_ui/material_ui.dart';

class EstadoVazio extends StatelessWidget {
  const EstadoVazio(
    this.mensagem, {
    this.icone = Icons.inbox_outlined,
    super.key,
  });

  final String mensagem;
  final IconData icone;

  @override
  Widget build(BuildContext context) => Card.outlined(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(
        children: [
          Icon(icone, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 8),
          Text(mensagem, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}
