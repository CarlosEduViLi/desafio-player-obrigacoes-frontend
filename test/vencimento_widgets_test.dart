import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:obrigacoes_web/api/api_cliente.dart';
import 'package:obrigacoes_web/cadastros/cadastros_api.dart';
import 'package:obrigacoes_web/obrigacoes/formulario_obrigacao.dart';
import 'package:obrigacoes_web/obrigacoes/obrigacoes_api.dart';
import 'package:obrigacoes_web/obrigacoes/tela_obrigacoes.dart';
import 'package:obrigacoes_web/obrigacoes/widgets/indicador_prazo_obrigacao.dart';
import 'package:obrigacoes_web/widgets/card_registro.dart';

http.Response _json(Object dados, [int status = 200]) => http.Response(
  jsonEncode(dados),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, Object?> _obrigacao(
  int id, {
  String? data,
  String status = 'PENDENTE',
}) => {
  'id': id,
  'titulo': 'Obrigação $id',
  'descricao': null,
  'status': status,
  'empresaId': 1,
  'responsavelId': 2,
  'dataVencimento': ?data,
};

void main() {
  testWidgets(
    'lista classifica prazos, ordena e mantém busca, contadores e ações do responsável',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final registros = [
        _obrigacao(6, data: '2026-12-16', status: 'CONCLUIDA'),
        _obrigacao(5, data: '2026-12-22'),
        _obrigacao(4, data: '2026-12-21'),
        _obrigacao(2, data: '2026-12-18'),
        _obrigacao(1, data: '2026-12-16'),
        _obrigacao(3, data: '2026-12-19'),
        _obrigacao(7),
        {..._obrigacao(8), 'dataVencimento': null},
      ];
      final cliente = ApiCliente(
        MockClient(
          (pedido) async => switch (pedido.url.path) {
            '/api/obrigacoes' => _json(registros),
            '/api/empresas' => _json([
              {'id': 1, 'nome': 'Farmácia Vida Nova', 'situacao': 'ATIVO'},
            ]),
            _ => throw StateError('Rota inesperada: ${pedido.url.path}'),
          },
        ),
        origem: Uri.parse('http://localhost:18081'),
      );
      addTearDown(cliente.fechar);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TelaObrigacoes(
              api: ObrigacoesApi(cliente),
              cadastros: CadastrosApi(cliente),
              podeVerResponsaveis: false,
              podeEnviarAnexos: true,
              relogio: () => DateTime(2026, 12, 18, 23, 59),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Iterable<String> titulos() => tester
          .widgetList<CardRegistro>(find.byType(CardRegistro))
          .map((c) => c.titulo);
      expect(titulos(), [1, 2, 3, 4, 5, 7, 8, 6].map((id) => 'Obrigação $id'));
      expect(find.text('Vencida'), findsOneWidget);
      expect(find.text('Vence hoje'), findsOneWidget);
      expect(find.text('Vence em breve'), findsNWidgets(2));
      expect(find.text('Sem vencimento'), findsNWidgets(2));
      expect(find.text('Vencimento: 16/12/2026'), findsNWidgets(2));
      expect(
        find.descendant(
          of: find.byKey(const ValueKey(6)),
          matching: find.byType(IndicadorPrazoObrigacao),
        ),
        findsNothing,
      );
      expect(find.text('Nova obrigação'), findsNothing);
      expect(find.text('Iniciar'), findsNothing);
      expect(find.text('Concluir'), findsNothing);
      await tester.tap(find.text('Pendente · 7'));
      await tester.pumpAndSettle();
      expect(titulos(), [1, 2, 3, 4, 5, 7, 8].map((id) => 'Obrigação $id'));
      await tester.enterText(find.byType(TextField), 'obrigacao 4');
      await tester.pumpAndSettle();
      expect(titulos(), ['Obrigação 4']);
      expect(find.text('Pendente · 7'), findsOneWidget);
      expect(find.text('Concluída · 1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'edição legada permite salvar descrição sem exigir ou enviar prazo',
    (tester) async {
      Map<String, dynamic>? gravado;
      final cliente = ApiCliente(
        MockClient((pedido) async {
          if (pedido.url.path == '/api/sessao/csrf') {
            return _json({'headerName': 'X-CSRF-TOKEN', 'token': 'teste'});
          }
          if (pedido.url.path == '/api/empresas') {
            return _json([
              {'id': 1, 'nome': 'Farmácia Vida Nova', 'situacao': 'ATIVO'},
            ]);
          }
          if (pedido.url.path == '/api/usuarios') {
            return _json([
              {
                'id': 2,
                'nome': 'Clara Mendes',
                'situacao': 'ATIVO',
                'empresaIds': [1],
              },
            ]);
          }
          expect(pedido.method, 'PUT');
          gravado =
              jsonDecode(utf8.decode(pedido.bodyBytes)) as Map<String, dynamic>;
          return _json({..._obrigacao(1), ...gravado!});
        }),
        origem: Uri.parse('http://localhost:18081'),
      );
      addTearDown(cliente.fechar);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<Obrigacao>(
                  context: context,
                  builder: (_) => FormularioObrigacao(
                    api: ObrigacoesApi(cliente),
                    cadastros: CadastrosApi(cliente),
                    obrigacao: Obrigacao.deJson(_obrigacao(1)),
                  ),
                ),
                child: const Text('Editar legado'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Editar legado'));
      await tester.pumpAndSettle();
      expect(
        find.text('Sem vencimento. Informe quando a data for conhecida.'),
        findsOneWidget,
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Descrição do registro antigo atualizada',
      );
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(gravado?['descricao'], 'Descrição do registro antigo atualizada');
      expect(gravado?.containsKey('dataVencimento'), isFalse);
      expect(find.text('Informe a data de vencimento.'), findsNothing);
    },
  );
}
