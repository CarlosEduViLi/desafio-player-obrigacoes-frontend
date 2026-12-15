import 'package:material_ui/material_ui.dart';

class CardRegistro extends StatelessWidget {
  const CardRegistro({
    required this.titulo,
    this.subtitulo,
    this.detalhes = const [],
    this.acao,
    this.destaque,
    this.acoes = const [],
    super.key,
  });

  final String titulo;
  final String? subtitulo;
  final List<Widget> detalhes;
  final Widget? acao;
  final Widget? destaque;
  final List<Widget> acoes;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card.outlined(
      semanticContainer: false,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        titulo,
                        style: tema.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      ?destaque,
                    ],
                  ),
                ),
                if (acao != null) ...[const SizedBox(width: 12), acao!],
              ],
            ),
            if (subtitulo case final String texto when texto.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                texto,
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (detalhes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(spacing: 24, runSpacing: 8, children: detalhes),
            ],
            if (acoes.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Divider(),
              Wrap(spacing: 8, runSpacing: 4, children: acoes),
            ],
          ],
        ),
      ),
    );
  }
}
