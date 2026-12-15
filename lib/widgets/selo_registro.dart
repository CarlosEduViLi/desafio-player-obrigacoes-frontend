import 'package:material_ui/material_ui.dart';

class SeloRegistro extends StatelessWidget {
  const SeloRegistro(this.rotulo, {required this.ativo, super.key});

  final String rotulo;
  final bool ativo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = tema.colorScheme;
    final cor = ativo ? cores.onPrimaryContainer : cores.onSurfaceVariant;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ativo ? cores.primaryContainer : cores.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          rotulo,
          style: tema.textTheme.labelMedium?.copyWith(color: cor),
        ),
      ),
    );
  }
}
