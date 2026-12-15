import 'package:material_ui/material_ui.dart';

class CampoBusca extends StatelessWidget {
  const CampoBusca({
    required this.rotulo,
    required this.controller,
    required this.onChanged,
    super.key,
  });

  final String rotulo;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onChanged: onChanged,
    decoration: InputDecoration(
      labelText: rotulo,
      prefixIcon: const Icon(Icons.search),
      suffixIcon: controller.text.isEmpty
          ? null
          : IconButton(
              tooltip: 'Limpar busca',
              icon: const Icon(Icons.close),
              onPressed: () {
                controller.clear();
                onChanged('');
              },
            ),
    ),
  );
}

String normalizarBusca(String texto) {
  const grupos = {
    'a': 'àáâãä',
    'e': 'èéêë',
    'i': 'ìíîï',
    'o': 'òóôõö',
    'u': 'ùúûü',
    'c': 'ç',
    'n': 'ñ',
  };
  var normalizado = texto.trim().toLowerCase().replaceAll(
    RegExp(r'[\u0300-\u036f]'),
    '',
  );
  for (final grupo in grupos.entries) {
    normalizado = normalizado.replaceAll(RegExp('[${grupo.value}]'), grupo.key);
  }
  return normalizado;
}
