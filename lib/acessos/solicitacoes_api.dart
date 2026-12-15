import '../api/api_cliente.dart';
import '../sessao/sessao_api.dart';

class Solicitacao {
  const Solicitacao({
    required this.id,
    required this.login,
    required this.perfil,
    required this.empresaInformada,
  });

  final int id;
  final String login;
  final Perfil perfil;
  final String empresaInformada;

  factory Solicitacao.deJson(Map<String, Object?> json) => switch (json) {
    {
      'id': final int id,
      'login': final String login,
      'perfil': final String perfil,
      'empresaInformada': final String empresa,
    } =>
      Solicitacao(
        id: id,
        login: login,
        perfil: Perfil.decodificar(perfil),
        empresaInformada: empresa,
      ),
    _ => throw const ApiException('A API retornou uma solicitação inválida.'),
  };
}

class SolicitacoesApi {
  const SolicitacoesApi(this.api);

  final ApiCliente api;
  static const _base = '/api/acessos/solicitacoes';

  Future<List<Solicitacao>> listar() async {
    final resposta = await api.get(_base);
    api.exigir(resposta, 200);
    return api.lista(resposta).map(Solicitacao.deJson).toList();
  }

  Future<void> aprovar(int id, Set<int> empresas) async {
    final resposta = await api.alterar(
      'PUT',
      '$_base/$id/aprovar',
      json: {'empresaIds': empresas.toList()},
    );
    api.exigir(resposta, 204);
  }

  Future<void> recusar(int id) async {
    final resposta = await api.alterar('DELETE', '$_base/$id');
    api.exigir(resposta, 204);
  }
}
