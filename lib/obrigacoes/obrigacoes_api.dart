import '../api/api_cliente.dart';

enum StatusObrigacao {
  pendente('PENDENTE', 'Pendente'),
  emAndamento('EM_ANDAMENTO', 'Em andamento'),
  concluida('CONCLUIDA', 'Concluída');

  const StatusObrigacao(this.codigo, this.rotulo);

  final String codigo;
  final String rotulo;

  StatusObrigacao? get proximo => switch (this) {
    pendente => emAndamento,
    emAndamento => concluida,
    concluida => null,
  };

  static StatusObrigacao decodificar(Object? codigo) => switch (codigo) {
    'PENDENTE' => pendente,
    'EM_ANDAMENTO' => emAndamento,
    'CONCLUIDA' => concluida,
    _ => throw const ApiException(
      'Não foi possível carregar o status da obrigação. Tente novamente.',
    ),
  };
}

class Obrigacao {
  const Obrigacao({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.status,
    required this.empresaId,
    required this.responsavelId,
  });

  final int id;
  final String titulo;
  final String? descricao;
  final StatusObrigacao status;
  final int empresaId;
  final int responsavelId;

  factory Obrigacao.deJson(Map<String, Object?> json) => switch (json) {
    {
      'id': final int id,
      'titulo': final String titulo,
      'descricao': final String? descricao,
      'status': final Object? status,
      'empresaId': final int empresaId,
      'responsavelId': final int responsavelId,
    } =>
      Obrigacao(
        id: id,
        titulo: titulo,
        descricao: descricao,
        status: StatusObrigacao.decodificar(status),
        empresaId: empresaId,
        responsavelId: responsavelId,
      ),
    _ => throw const ApiException(
      'Não foi possível carregar a obrigação. Tente novamente.',
    ),
  };
}

class ObrigacoesApi {
  const ObrigacoesApi(this.api);

  final ApiCliente api;

  Future<Obrigacao> alterarStatus(int id, StatusObrigacao status) async {
    final resposta = await api.alterar(
      'PATCH',
      '/api/obrigacoes/$id/status',
      json: {'status': status.codigo},
    );
    api.exigir(resposta, 200);
    return Obrigacao.deJson(api.objeto(resposta));
  }

  Future<List<Obrigacao>> listar() async {
    final resposta = await api.get('/api/obrigacoes');
    api.exigir(resposta, 200);
    return api.lista(resposta).map(Obrigacao.deJson).toList();
  }

  Future<Obrigacao> salvar({
    int? id,
    required String titulo,
    required String? descricao,
    required int empresaId,
    required int responsavelId,
  }) async {
    final resposta = await api.alterar(
      id == null ? 'POST' : 'PUT',
      id == null ? '/api/obrigacoes' : '/api/obrigacoes/$id',
      json: {
        'titulo': titulo,
        'descricao': descricao,
        'empresaId': empresaId,
        'responsavelId': responsavelId,
      },
    );
    api.exigir(resposta, id == null ? 201 : 200);
    return Obrigacao.deJson(api.objeto(resposta));
  }
}
