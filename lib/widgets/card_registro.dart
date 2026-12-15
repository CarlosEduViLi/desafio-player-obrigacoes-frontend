import 'package:material_ui/material_ui.dart';

class CardRegistro extends StatelessWidget {
  const CardRegistro({
    required this.titulo,
    this.subtitulo,
    this.detalhes = const [],
    this.acao,
    super.key,
  });

  final String titulo;
  final String? subtitulo;
  final List<Widget> detalhes;
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card.outlined(
      semanticContainer: false,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(titulo, style: tema.textTheme.titleMedium),
                ),
                if (acao != null) ...[const SizedBox(width: 12), acao!],
              ],
            ),
            if (subtitulo case final String texto when texto.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(texto),
            ],
            if (detalhes.isNotEmpty) ...[
              const SizedBox(height: 16),
              Wrap(spacing: 24, runSpacing: 8, children: detalhes),
            ],
          ],
        ),
      ),
    );
  }
}
