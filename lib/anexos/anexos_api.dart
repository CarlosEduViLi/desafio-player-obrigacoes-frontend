import 'dart:typed_data';

import '../api/api_cliente.dart';
import 'arquivo_selecionado.dart';

class Anexo {
  const Anexo({required this.id, required this.nome, required this.tamanho});

  final int id;
  final String nome;
  final int tamanho;

  factory Anexo.deJson(Map<String, Object?> dados) => switch (dados) {
    {
      'id': final int id,
      'nomeOriginal': final String nome,
      'tamanhoBytes': final int tamanho,
    } =>
      Anexo(id: id, nome: nome, tamanho: tamanho),
    _ => throw const ApiException(
      'Não foi possível carregar os dados do anexo. Tente novamente.',
    ),
  };
}

class AnexosApi {
  const AnexosApi(this.api);

  final ApiCliente api;

  Future<List<Anexo>> listar(int obrigacaoId) async {
    final resposta = await api.get('/api/obrigacoes/$obrigacaoId/anexos');
    api.exigir(resposta, 200);
    return api.lista(resposta).map(Anexo.deJson).toList();
  }

  Future<Anexo> enviar(int obrigacaoId, ArquivoSelecionado arquivo) async {
    final dados = await arquivo.ler();
    final resposta = await api.enviarArquivo(
      '/api/obrigacoes/$obrigacaoId/anexos',
      arquivo.nome,
      dados,
    );
    api.exigir(resposta, 201);
    return Anexo.deJson(api.objeto(resposta));
  }

  Future<Uint8List> baixar(int obrigacaoId, int anexoId) async {
    final resposta = await api.get(
      '/api/obrigacoes/$obrigacaoId/anexos/$anexoId',
    );
    api.exigir(resposta, 200);
    return resposta.bodyBytes;
  }
}
