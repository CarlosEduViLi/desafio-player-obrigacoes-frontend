import '../api/api_cliente.dart';

enum TipoCadastro {
  empresa('Empresas', 'Nova empresa', 'Editar empresa', '/api/empresas'),
  responsavel(
    'Responsáveis',
    'Novo responsável',
    'Editar responsável',
    '/api/usuarios',
  );

  const TipoCadastro(this.titulo, this.novo, this.editar, this.caminho);

  final String titulo;
  final String novo;
  final String editar;
  final String caminho;
}

enum Situacao {
  ativo('ATIVO', 'Ativo'),
  inativo('INATIVO', 'Inativo');

  const Situacao(this.codigo, this.rotulo);

  final String codigo;
  final String rotulo;
}

class Cadastro {
  const Cadastro({
    required this.id,
    required this.nome,
    required this.situacao,
    this.empresaIds = const [],
    this.login,
    this.podeEditar = true,
  });

  final int id;
  final String nome;
  final Situacao situacao;
  final List<int> empresaIds;
  final String? login;
  final bool podeEditar;

  factory Cadastro.deJson(Map<String, Object?> json) => switch (json) {
    {'id': final int id, 'nome': final String nome, 'situacao': 'ATIVO'} =>
      Cadastro(
        id: id,
        nome: nome,
        situacao: Situacao.ativo,
        empresaIds:
            (json['empresaIds'] as List?)?.whereType<int>().toList() ??
            const [],
        login: json['login'] as String?,
        podeEditar: json['podeEditar'] as bool? ?? true,
      ),
    {'id': final int id, 'nome': final String nome, 'situacao': 'INATIVO'} =>
      Cadastro(
        id: id,
        nome: nome,
        situacao: Situacao.inativo,
        empresaIds:
            (json['empresaIds'] as List?)?.whereType<int>().toList() ??
            const [],
        login: json['login'] as String?,
        podeEditar: json['podeEditar'] as bool? ?? true,
      ),
    _ => throw const ApiException(
      'Não foi possível carregar o cadastro. Tente novamente.',
    ),
  };
}

class CadastrosApi {
  const CadastrosApi(this.api);

  final ApiCliente api;

  Future<List<Cadastro>> listar(TipoCadastro tipo) async {
    final resposta = await api.get(tipo.caminho);
    api.exigir(resposta, 200);
    return api.lista(resposta).map(Cadastro.deJson).toList();
  }

  Future<Cadastro> salvar(
    TipoCadastro tipo, {
    int? id,
    required String nome,
    required Situacao situacao,
    Set<int>? empresaIds,
    String? login,
    String? senha,
  }) async {
    final resposta = await api.alterar(
      id == null ? 'POST' : 'PUT',
      id == null ? tipo.caminho : '${tipo.caminho}/$id',
      json: {
        'nome': nome,
        'situacao': situacao.codigo,
        if (empresaIds != null) 'empresaIds': empresaIds.toList(),
        'login': ?login,
        'senha': ?senha,
      },
    );
    api.exigir(resposta, id == null ? 201 : 200);
    return Cadastro.deJson(api.objeto(resposta));
  }
}
