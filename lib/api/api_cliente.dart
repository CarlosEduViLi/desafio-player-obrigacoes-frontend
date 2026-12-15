import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.mensagem);

  final String mensagem;
}

class ApiCliente {
  ApiCliente(this._cliente, {Uri? origem}) : _origem = origem ?? Uri.base;

  final http.Client _cliente;
  final Uri _origem;

  static const falhaConexao = ApiException(
    'Não foi possível acessar o sistema. Verifique sua conexão e tente novamente.',
  );

  Future<http.Response> get(String caminho) =>
      _requisicao(() => _cliente.get(_origem.resolve(caminho)));

  Future<http.Response> alterar(
    String metodo,
    String caminho, {
    Object? json,
    Map<String, String>? formulario,
  }) async {
    final cabecalhos = await _cabecalhosCsrf();
    final pedido = http.Request(metodo, _origem.resolve(caminho));
    pedido.headers.addAll(cabecalhos);
    if (formulario != null) {
      pedido.bodyFields = formulario;
    } else if (json != null) {
      pedido.headers['content-type'] = 'application/json; charset=utf-8';
      pedido.body = jsonEncode(json);
    }
    return _requisicao(
      () async => http.Response.fromStream(await _cliente.send(pedido)),
    );
  }

  Future<http.Response> enviarArquivo(
    String caminho,
    String nome,
    List<int> dados,
  ) async {
    final cabecalhos = await _cabecalhosCsrf();
    final pedido = http.MultipartRequest('POST', _origem.resolve(caminho));
    pedido.headers.addAll(cabecalhos);
    pedido.files.add(
      http.MultipartFile.fromBytes('arquivo', dados, filename: nome),
    );
    return _requisicao(
      () async => http.Response.fromStream(await _cliente.send(pedido)),
    );
  }

  Future<Map<String, String>> _cabecalhosCsrf() async {
    final resposta = await get('/api/sessao/csrf');
    if (resposta.statusCode != 200) throw falhaConexao;
    final dados = objeto(resposta);
    final cabecalho = dados['headerName'];
    final token = dados['token'];
    if (cabecalho is! String ||
        cabecalho.isEmpty ||
        token is! String ||
        token.isEmpty) {
      throw const ApiException(
        'Não foi possível confirmar sua sessão. Atualize a página e tente novamente.',
      );
    }

    return {cabecalho: token};
  }

  void exigir(http.Response resposta, int esperado) {
    final status = resposta.statusCode;
    if (status == esperado) return;
    if (status == 401) {
      throw const ApiException('Sua sessão expirou. Entre novamente.');
    }
    if (status == 403) {
      throw const ApiException('Você não tem permissão para esta operação.');
    }
    if (status >= 400 && status < 500) {
      final detalhe = objeto(resposta);
      if (detalhe['campos'] case final Map<String, Object?> campos
          when campos.isNotEmpty) {
        final mensagens = campos.values.whereType<String>().join('\n');
        if (mensagens.isNotEmpty) throw ApiException(mensagens);
      }
      if (detalhe['detail'] case final String mensagem) {
        throw ApiException(mensagem);
      }
      throw const ApiException('Não foi possível concluir a operação.');
    }
    throw falhaConexao;
  }

  Map<String, Object?> objeto(http.Response resposta) =>
      _ler<Map<String, Object?>>(resposta);

  List<Map<String, Object?>> lista(http.Response resposta) =>
      _ler<List<Object?>>(resposta).map((item) {
        if (item is Map<String, Object?>) return item;
        throw const ApiException(
          'Não foi possível carregar os dados. Atualize a página e tente novamente.',
        );
      }).toList();

  T _ler<T>(http.Response resposta) {
    try {
      final dados = jsonDecode(utf8.decode(resposta.bodyBytes));
      if (dados is T) return dados;
    } on FormatException {
      throw const ApiException(
        'Não foi possível carregar os dados. Atualize a página e tente novamente.',
      );
    }
    throw const ApiException(
      'Não foi possível carregar os dados. Atualize a página e tente novamente.',
    );
  }

  Future<http.Response> _requisicao(
    Future<http.Response> Function() enviar,
  ) async {
    try {
      return await enviar().timeout(const Duration(seconds: 15));
    } on http.ClientException {
      throw falhaConexao;
    } on TimeoutException {
      throw falhaConexao;
    }
  }

  void fechar() => _cliente.close();
}
