import 'dart:typed_data';

import '../api/api_cliente.dart';
import 'arquivo_selecionado.dart';

Future<List<ArquivoSelecionado>> selecionarArquivos() async {
  throw const ApiException(
    'Abra o sistema no navegador para selecionar arquivos.',
  );
}

Future<void> salvarArquivo(String nome, Uint8List dados) async {
  throw const ApiException('Abra o sistema no navegador para baixar arquivos.');
}
