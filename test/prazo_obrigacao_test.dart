import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:obrigacoes_web/api/api_cliente.dart';
import 'package:obrigacoes_web/obrigacoes/obrigacoes_api.dart';
import 'package:obrigacoes_web/obrigacoes/prazo_obrigacao.dart';

Obrigacao _obrigacao(
  int id, {
  DateTime? data,
  StatusObrigacao status = StatusObrigacao.pendente,
}) => Obrigacao(
  id: id,
  titulo: 'Obrigação $id',
  descricao: null,
  status: status,
  empresaId: 1,
  responsavelId: 2,
  dataVencimento: data,
);

Map<String, Object?> _json() => {
  'id': 1,
  'titulo': 'Obrigação',
  'descricao': null,
  'status': 'PENDENTE',
  'empresaId': 1,
  'responsavelId': 2,
};

void main() {
  final hoje = DateTime(2026, 12, 18, 23, 59);

  test(
    'classifica vencida, hoje e o limite inclusivo de três dias de calendário',
    () {
      final casos = [
        (DateTime(2026, 12, 16), PrazoObrigacao.vencida),
        (DateTime(2026, 12, 18), PrazoObrigacao.venceHoje),
        (DateTime(2026, 12, 19), PrazoObrigacao.venceEmBreve),
        (DateTime(2026, 12, 21), PrazoObrigacao.venceEmBreve),
        (DateTime(2026, 12, 22), null),
      ];
      for (final (data, esperado) in casos) {
        expect(
          classificarPrazo(_obrigacao(1, data: data), hoje: hoje),
          esperado,
        );
      }
    },
  );

  test('não sinaliza concluídas nem registros sem vencimento', () {
    expect(classificarPrazo(_obrigacao(1), hoje: hoje), isNull);
    expect(
      classificarPrazo(
        _obrigacao(
          2,
          data: DateTime(2026, 12, 16),
          status: StatusObrigacao.concluida,
        ),
        hoje: hoje,
      ),
      isNull,
    );
    expect(
      classificarPrazo(
        _obrigacao(
          3,
          data: DateTime(2026, 12, 18),
          status: StatusObrigacao.emAndamento,
        ),
        hoje: hoje,
      ),
      PrazoObrigacao.venceHoje,
    );
  });

  test('usa calendário local nas viradas de ano e de mês', () {
    expect(
      classificarPrazo(
        _obrigacao(1, data: DateTime(2027, 1, 2)),
        hoje: DateTime(2026, 12, 30, 23, 30),
      ),
      PrazoObrigacao.venceEmBreve,
    );
    expect(
      classificarPrazo(
        _obrigacao(2, data: DateTime(2027, 1, 3)),
        hoje: DateTime(2026, 12, 30),
      ),
      isNull,
    );
    expect(
      classificarPrazo(
        _obrigacao(3, data: DateTime(2024, 3, 1)),
        hoje: DateTime(2024, 2, 27),
      ),
      PrazoObrigacao.venceEmBreve,
    );
  });

  test('ordena cópia por abertas com data, abertas sem data e concluídas, desempatando por ID', () {
    final origem = [
      _obrigacao(
        9,
        data: DateTime(2026, 12, 16),
        status: StatusObrigacao.concluida,
      ),
      _obrigacao(6),
      _obrigacao(4, data: DateTime(2026, 12, 18)),
      _obrigacao(3, data: DateTime(2026, 12, 18)),
      _obrigacao(
        2,
        data: DateTime(2026, 12, 16),
        status: StatusObrigacao.emAndamento,
      ),
      _obrigacao(5),
      _obrigacao(8, status: StatusObrigacao.concluida),
    ];
    final resultado = ordenarObrigacoes(origem);
    expect(resultado.map((o) => o.id), [2, 3, 4, 5, 6, 8, 9]);
    expect(origem.map((o) => o.id), [9, 6, 4, 3, 2, 5, 8]);
    expect(ordenarObrigacoes([]), isEmpty);
  });

  test(
    'lê legado com chave ausente ou nula e data válida sem deslocamento',
    () {
      expect(Obrigacao.deJson(_json()).dataVencimento, isNull);
      expect(
        Obrigacao.deJson({..._json(), 'dataVencimento': null}).dataVencimento,
        isNull,
      );
      expect(
        Obrigacao.deJson({..._json(), 'dataVencimento': '2026-12-20'})
            .dataVencimento,
        DateTime(2026, 12, 20),
      );
      expect(formatarVencimento(DateTime(2026, 1, 2)), '02/01/2026');
    },
  );

  test('diferencia ausência de data inválida na resposta', () {
    for (final valor in [
      '2026-02-30',
      '2026-2-03',
      '20/12/2026',
      '2026-12-20T00:00:00Z',
      '',
      20261220,
      [2026, 12, 20],
      '0000-01-01',
    ]) {
      expect(
        () => Obrigacao.deJson({..._json(), 'dataVencimento': valor}),
        throwsA(isA<ApiException>()),
      );
    }
  });

  test(
    'envia somente yyyy-MM-dd e mantém CSRF; PUT sem data omite o campo',
    () async {
      final pedidos = <http.Request>[];
      final cliente = ApiCliente(
        MockClient((pedido) async {
          if (pedido.url.path == '/api/sessao/csrf') {
            return http.Response(
              jsonEncode({'headerName': 'X-CSRF-TOKEN', 'token': 'teste'}),
              200,
            );
          }
          pedidos.add(pedido);
          final dados = jsonDecode(pedido.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({..._json(), ...dados}),
            pedido.method == 'POST' ? 201 : 200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
        origem: Uri.parse('http://localhost:18081'),
      );
      addTearDown(cliente.fechar);
      final api = ObrigacoesApi(cliente);
      await api.salvar(
        titulo: 'Obrigação',
        descricao: null,
        empresaId: 1,
        responsavelId: 2,
        dataVencimento: DateTime.utc(2026, 12, 20, 23, 59),
      );
      expect(
        (jsonDecode(pedidos.first.body) as Map)['dataVencimento'],
        '2026-12-20',
      );
      expect(pedidos.first.headers['x-csrf-token'], 'teste');
      await api.salvar(
        id: 1,
        titulo: 'Obrigação',
        descricao: null,
        empresaId: 1,
        responsavelId: 2,
      );
      expect(
        (jsonDecode(pedidos.last.body) as Map).containsKey('dataVencimento'),
        isFalse,
      );
    },
  );
}
