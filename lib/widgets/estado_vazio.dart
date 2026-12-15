import 'package:material_ui/material_ui.dart';

class EstadoVazio extends StatelessWidget {
  const EstadoVazio(this.mensagem, {super.key});

  final String mensagem;

  @override
  Widget build(BuildContext context) => Card.outlined(
    child: Padding(padding: const EdgeInsets.all(20), child: Text(mensagem)),
  );
}
