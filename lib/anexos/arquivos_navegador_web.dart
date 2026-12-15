import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'arquivo_selecionado.dart';

Future<List<ArquivoSelecionado>> selecionarArquivos() async {
  final entrada = web.HTMLInputElement()
    ..type = 'file'
    ..multiple = true
    ..hidden = true.toJS;
  final escolha = Completer<void>();
  void concluir(web.Event evento) {
    if (!escolha.isCompleted) escolha.complete();
  }

  final listener = concluir.toJS;
  entrada.addEventListener('change', listener);
  entrada.addEventListener('cancel', listener);
  web.document.body?.append(entrada);
  try {
    entrada.click();
    await escolha.future;
    final arquivos = entrada.files;
    if (arquivos == null) return [];
    return [
      for (var indice = 0; indice < arquivos.length; indice++)
        _arquivo(arquivos.item(indice)!),
    ];
  } finally {
    entrada.removeEventListener('change', listener);
    entrada.removeEventListener('cancel', listener);
    entrada.remove();
  }
}

ArquivoSelecionado _arquivo(web.File arquivo) => ArquivoSelecionado(
  nome: arquivo.name,
  tamanho: arquivo.size,
  ler: () async => (await arquivo.arrayBuffer().toDart).toDart.asUint8List(),
);

Future<void> salvarArquivo(String nome, Uint8List dados) async {
  final conteudo = web.Blob(
    <web.BlobPart>[dados.toJS].toJS,
    web.BlobPropertyBag(type: 'application/octet-stream'),
  );
  final endereco = web.URL.createObjectURL(conteudo);
  final link = web.HTMLAnchorElement()
    ..href = endereco
    ..download = nome;
  web.document.body?.append(link);
  try {
    link.click();
  } finally {
    link.remove();
    Timer(const Duration(seconds: 1), () => web.URL.revokeObjectURL(endereco));
  }
}
