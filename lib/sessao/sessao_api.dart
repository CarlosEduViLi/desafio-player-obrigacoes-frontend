import 'package:http/http.dart' as http;

import '../api/api_cliente.dart';

enum Perfil {
  administrador('ADMINISTRADOR', 'Administrador'),
  funcionario('FUNCIONARIO', 'Responsável'),
  gestorEmpresa('GESTOR_EMPRESA', 'Gestor de empresa');

  const Perfil(this.codigo, this.rotulo);

  final String codigo;
  final String rotulo;

  static Perfil decodificar(Object? codigo) => switch (codigo) {
    'ADMINISTRADOR' => administrador,
    'FUNCIONARIO' => funcionario,
    'GESTOR_EMPRESA' => gestorEmpresa,
    _ => throw const ApiException(
      'Não foi possível identificar seu perfil. Entre novamente.',
    ),
  };
}

class Sessao {
  const Sessao({
    required this.login,
    required this.perfil,
    this.empresaIds = const [],
  });

  final String login;
  final Perfil perfil;
  final List<int> empresaIds;
}

typedef SessaoException = ApiException;

class SessaoApi {
  SessaoApi(http.Client cliente, {Uri? origem})
    : api = ApiCliente(cliente, origem: origem);

  final ApiCliente api;
  static const _base = '/api/sessao';

  Future<Sessao?> consultar() async {
    final resposta = await api.get(_base);
    if (resposta.statusCode == 401) return null;
    if (resposta.statusCode != 200) throw ApiCliente.falhaConexao;
    final dados = api.objeto(resposta);
    if (dados['login'] case final String login) {
      final empresas = dados['empresaIds'];
      return Sessao(
        login: login,
        perfil: Perfil.decodificar(dados['perfil']),
        empresaIds: empresas is List
            ? empresas.whereType<int>().toList()
            : const [],
      );
    }
    throw const SessaoException(
      'Não foi possível confirmar sua sessão. Entre novamente.',
    );
  }

  Future<Sessao> entrar(String login, String senha) async {
    final resposta = await api.alterar(
      'POST',
      '$_base/login',
      formulario: {'username': login, 'password': senha},
    );
    if (resposta.statusCode == 401) {
      throw const SessaoException('Login ou senha incorretos.');
    }
    if (resposta.statusCode == 403) {
      throw const SessaoException(
        'Não foi possível validar o acesso. Tente novamente.',
      );
    }
    if (resposta.statusCode != 204) throw ApiCliente.falhaConexao;
    return await consultar() ??
        (throw const SessaoException(
          'Não foi possível iniciar a sessão. Tente novamente.',
        ));
  }

  Future<void> cadastrar({
    required String login,
    required String senha,
    required Perfil perfil,
  }) async {
    final resposta = await api.alterar(
      'POST',
      '$_base/cadastro',
      json: {'login': login, 'senha': senha, 'perfil': perfil.codigo},
    );
    api.exigir(resposta, 201);
  }

  Future<Sessao> resgatarConvite(String codigo) async {
    final resposta = await api.alterar(
      'POST',
      '$_base/convite',
      json: {'codigo': codigo},
    );
    api.exigir(resposta, 204);
    return await consultar() ??
        (throw const SessaoException(
          'Entre novamente para atualizar seus acessos.',
        ));
  }

  Future<void> sair() async {
    final resposta = await api.alterar('POST', '$_base/sair');
    if (resposta.statusCode == 204 || resposta.statusCode == 401) return;
    if (resposta.statusCode == 403 && await consultar() == null) return;
    throw const SessaoException(
      'Não foi possível encerrar a sessão. Tente novamente.',
    );
  }

  void fechar() => api.fechar();
}
