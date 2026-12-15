import 'package:http/http.dart' as http;

import '../api/api_cliente.dart';

enum Perfil {
  administrador('ADMINISTRADOR', 'Administrador'),
  funcionario('FUNCIONARIO', 'Funcionário'),
  gestorEmpresa('GESTOR_EMPRESA', 'Gestor de empresa');

  const Perfil(this.codigo, this.rotulo);

  final String codigo;
  final String rotulo;

  static Perfil decodificar(Object? codigo) => switch (codigo) {
    'ADMINISTRADOR' => administrador,
    'FUNCIONARIO' => funcionario,
    'GESTOR_EMPRESA' => gestorEmpresa,
    _ => throw const ApiException('A API retornou um perfil inválido.'),
  };
}

class Sessao {
  const Sessao({required this.login, required this.perfil});

  final String login;
  final Perfil perfil;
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
      return Sessao(login: login, perfil: Perfil.decodificar(dados['perfil']));
    }
    throw const SessaoException('A API retornou uma sessão inválida.');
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

  Future<void> solicitarCadastro({
    required String login,
    required String senha,
    required Perfil perfil,
    required String empresaInformada,
  }) async {
    final resposta = await api.alterar(
      'POST',
      '$_base/cadastro',
      json: {
        'login': login,
        'senha': senha,
        'perfil': perfil.codigo,
        'empresaInformada': empresaInformada,
      },
    );
    api.exigir(resposta, 202);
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
