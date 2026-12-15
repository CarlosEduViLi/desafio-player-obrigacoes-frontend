import '../api/api_cliente.dart';
import '../sessao/sessao_api.dart';

class ContaAcesso {
  const ContaAcesso(
    this.id,
    this.login,
    this.perfil,
    this.ativa,
    this.empresaIds, [
    this.responsavelId,
  ]);

  final int id;
  final String login;
  final Perfil perfil;
  final bool ativa;
  final List<int> empresaIds;
  final int? responsavelId;

  factory ContaAcesso.deJson(Map<String, Object?> json) => switch (json) {
    {
      'id': final int id,
      'login': final String login,
      'perfil': final String perfil,
      'ativa': final bool ativa,
      'empresaIds': final List<Object?> empresas,
    } =>
      ContaAcesso(
        id,
        login,
        Perfil.decodificar(perfil),
        ativa,
        empresas.whereType<int>().toList(),
        json['responsavelId'] as int?,
      ),
    _ => throw const ApiException(
      'Não foi possível carregar os dados da conta. Tente novamente.',
    ),
  };
}

class ConviteGerado {
  const ConviteGerado(this.codigo, this.expiraEm);

  final String codigo;
  final DateTime expiraEm;
}

class AcessosApi {
  const AcessosApi(this.api);

  final ApiCliente api;
  static const _base = '/api/acessos';

  Future<List<ContaAcesso>> listar() async {
    final resposta = await api.get('$_base/contas');
    api.exigir(resposta, 200);
    return api.lista(resposta).map(ContaAcesso.deJson).toList();
  }

  Future<void> criarConta(String login, String senha, Perfil perfil) async {
    final resposta = await api.alterar(
      'POST',
      '$_base/contas',
      json: {'login': login, 'senha': senha, 'perfil': perfil.codigo},
    );
    api.exigir(resposta, 201);
  }

  Future<void> mudarSituacao(int id, bool ativa) async {
    final resposta = await api.alterar(
      'PUT',
      '$_base/contas/$id/situacao',
      json: {'ativa': ativa},
    );
    api.exigir(resposta, 204);
  }

  Future<void> vincularResponsavel(int contaId, int? responsavelId) async {
    final resposta = await api.alterar(
      'PUT',
      '$_base/contas/$contaId/responsavel',
      json: {'responsavelId': responsavelId},
    );
    api.exigir(resposta, 204);
  }

  Future<void> mudarEmpresas(int id, Set<int> empresas) async {
    final resposta = await api.alterar(
      'PUT',
      '$_base/contas/$id/empresas',
      json: {'empresaIds': empresas.toList()},
    );
    api.exigir(resposta, 204);
  }

  Future<ConviteGerado> gerarConvite(int empresaId, Perfil perfil) async {
    final resposta = await api.alterar(
      'POST',
      '$_base/convites',
      json: {'empresaId': empresaId, 'perfil': perfil.codigo},
    );
    api.exigir(resposta, 201);
    final dados = api.objeto(resposta);
    if (dados case {
      'codigo': final String codigo,
      'expiraEm': final String data,
    }) {
      final expiraEm = DateTime.tryParse(data);
      if (expiraEm != null) return ConviteGerado(codigo, expiraEm.toLocal());
    }
    throw const ApiException(
      'Não foi possível gerar o convite. Tente novamente.',
    );
  }
}
