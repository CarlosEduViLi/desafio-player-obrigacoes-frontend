import 'package:material_ui/material_ui.dart';

class PaginaLista extends StatelessWidget {
  const PaginaLista({
    required this.titulo,
    required this.descricao,
    required this.acoes,
    required this.conteudo,
    super.key,
  });

  final String titulo;
  final String descricao;
  final List<Widget> acoes;
  final List<Widget> conteudo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final compacto = MediaQuery.sizeOf(context).width < 600;
    final margem = compacto ? 16.0 : 32.0;
    return ListView(
      padding: EdgeInsets.fromLTRB(margem, compacto ? 18 : 28, margem, 32),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, limite) {
                    final texto = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            titulo,
                            style: tema.textTheme.headlineMedium,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          descricao,
                          style: tema.textTheme.bodyMedium?.copyWith(
                            color: tema.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    );
                    final botoes = Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: acoes,
                    );
                    if (limite.maxWidth < 650) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [texto, const SizedBox(height: 16), botoes],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: texto),
                        const SizedBox(width: 24),
                        botoes,
                      ],
                    );
                  },
                ),
                SizedBox(height: compacto ? 16 : 24),
                ...conteudo,
              ],
            ),
          ),
        ),
      ],
    );
  }
}
