import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

enum Perfil {
  administrador('Administrador'),
  funcionario('Funcionário');

  const Perfil(this.rotulo);

  final String rotulo;
}

class Sessao {
  const Sessao({required this.login, required this.perfil});

  final String login;
  final Perfil perfil;
}

class SessaoException implements Exception {
  const SessaoException(this.mensagem);

  final String mensagem;
}

class SessaoApi {
  SessaoApi(this._cliente, {Uri? origem}) : _origem = origem ?? Uri.base;

  final http.Client _cliente;
  final Uri _origem;
  static const _limite = Duration(seconds: 15);
  static const _falhaConexao = SessaoException(
    'Não foi possível conectar à API. Tente novamente.',
  );

  Future<Sessao?> consultar() async {
    final resposta = await _obter('');
    if (resposta.statusCode == 401) return null;
    if (resposta.statusCode != 200) throw _falhaConexao;

    final dados = _lerJson(resposta);
    return switch ((dados['login'], dados['perfil'])) {
      (final String login, 'ADMINISTRADOR') => Sessao(
        login: login,
        perfil: Perfil.administrador,
      ),
      (final String login, 'FUNCIONARIO') => Sessao(
        login: login,
        perfil: Perfil.funcionario,
      ),
      _ => throw const SessaoException('A API retornou uma sessão inválida.'),
    };
  }

  Future<Sessao> entrar(String login, String senha) async {
    final resposta = await _enviar(
      '/login',
      campos: {'username': login, 'password': senha},
    );
    if (resposta.statusCode == 401) {
      throw const SessaoException('Login ou senha incorretos.');
    }
    if (resposta.statusCode == 403) {
      throw const SessaoException(
        'Não foi possível validar o acesso. Tente novamente.',
      );
    }
    if (resposta.statusCode != 204) throw _falhaConexao;
    return await consultar() ??
        (throw const SessaoException(
          'Não foi possível iniciar a sessão. Tente novamente.',
        ));
  }

  Future<void> sair() async {
    final resposta = await _enviar('/sair');
    if (resposta.statusCode == 204 || resposta.statusCode == 401) return;
    if (resposta.statusCode == 403 && await consultar() == null) return;
    throw const SessaoException(
      'Não foi possível encerrar a sessão. Tente novamente.',
    );
  }

  Future<http.Response> _obter(String caminho) {
    return _requisicao(() => _cliente.get(_rota(caminho)));
  }

  Future<http.Response> _enviar(
    String caminho, {
    Map<String, String>? campos,
  }) async {
    final resposta = await _obter('/csrf');
    if (resposta.statusCode != 200) throw _falhaConexao;

    final dados = _lerJson(resposta);
    if (dados case {
      'headerName': final String cabecalho,
      'token': final String token,
    }) {
      if (cabecalho.isNotEmpty && token.isNotEmpty) {
        return _requisicao(
          () => _cliente.post(
            _rota(caminho),
            headers: {cabecalho: token},
            body: campos,
          ),
        );
      }
    }
    throw const SessaoException('A API não retornou a proteção de sessão.');
  }

  Uri _rota(String caminho) => _origem.resolve('/api/sessao$caminho');

  Future<http.Response> _requisicao(
    Future<http.Response> Function() enviar,
  ) async {
    try {
      return await enviar().timeout(_limite);
    } on http.ClientException {
      throw _falhaConexao;
    } on TimeoutException {
      throw _falhaConexao;
    }
  }

  Map<String, Object?> _lerJson(http.Response resposta) {
    try {
      final dados = jsonDecode(utf8.decode(resposta.bodyBytes));
      if (dados is Map<String, Object?>) return dados;
    } on FormatException {
      throw const SessaoException('A API retornou uma resposta inválida.');
    }
    throw const SessaoException('A API retornou uma resposta inválida.');
  }

  void fechar() => _cliente.close();
}
