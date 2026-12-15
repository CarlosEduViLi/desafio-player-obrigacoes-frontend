import 'dart:typed_data';

class ArquivoSelecionado {
  const ArquivoSelecionado({
    required this.nome,
    required this.tamanho,
    required this.ler,
  });

  final String nome;
  final int tamanho;
  final Future<Uint8List> Function() ler;
}
