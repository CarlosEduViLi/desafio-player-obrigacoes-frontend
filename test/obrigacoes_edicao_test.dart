import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:obrigacoes_web/main.dart';
import 'package:obrigacoes_web/sessao/sessao_api.dart';

http.Response _json(Object dados, [int status = 200]) => http.Response(
  jsonEncode(dados),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Future<void> _selecionarData(WidgetTester tester, String data) async {
  final campo = find.byKey(const ValueKey('dataVencimento'));
  await tester.ensureVisible(campo);
  await tester.pumpAndSettle();
  await tester.tap(campo);
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.edit_outlined).last);
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextFormField).last, data);
  await tester.tap(find.text('Confirmar'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'cria e edita obrigação, mantendo vínculos que ficaram inativos',
    (tester) async {
      Map<String, Object?>? obrigacao;
      var situacao = 'ATIVO';
      var falhar = true;
      var prazoEsperado = '2026-12-20';
      final pedidos = <http.Request>[];
      final api = SessaoApi(
        MockClient((pedido) async {
          switch (pedido.url.path) {
            case '/api/sessao':
              return _json({
                'login': 'funcionario',
                'perfil': 'GESTOR_EMPRESA',
                'empresaIds': [31],
              });
            case '/api/sessao/csrf':
              return _json({'headerName': 'X-CSRF-TOKEN', 'token': 'teste'});
            case '/api/empresas':
              return _json([
                {'id': 31, 'nome': 'Empresa Aurora', 'situacao': situacao},
                {'id': 32, 'nome': 'Empresa inativa', 'situacao': 'INATIVO'},
              ]);
            case '/api/usuarios':
              return _json([
                {
                  'id': 7,
                  'nome': 'Ana Silva',
                  'situacao': situacao,
                  'empresaIds': [31],
                },
                {'id': 8, 'nome': 'Responsável inativo', 'situacao': 'INATIVO'},
              ]);
            case '/api/obrigacoes' when pedido.method == 'GET':
              return _json([?obrigacao]);
            case '/api/obrigacoes':
            case '/api/obrigacoes/1':
              pedidos.add(pedido);
              expect(pedido.headers['x-csrf-token'], 'teste');
              final dados = jsonDecode(
                utf8.decode(pedido.bodyBytes),
              ) as Map<String, dynamic>;
              expect(dados.containsKey('status'), isFalse);
              expect(dados['empresaId'], 31);
              expect(dados['responsavelId'], 7);
              expect(dados['dataVencimento'], prazoEsperado);
              if (falhar) {
                return _json({
                  'detail': 'A empresa foi inativada. Confira a seleção.',
                }, 409);
              }
              obrigacao = {'id': 1, 'status': 'PENDENTE', ...dados};
              return _json(obrigacao!, pedido.method == 'POST' ? 201 : 200);
            default:
              throw StateError('Rota inesperada: ${pedido.url.path}');
          }
        }),
        origem: Uri.parse('http://localhost:8081'),
      );
      await tester.pumpWidget(ObrigacoesApp(api: api));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(Tab, 'Obrigações'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nova obrigação'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(find.text('Informe o título.'), findsOneWidget);
      expect(find.text('Selecione a empresa.'), findsOneWidget);
      expect(find.text('Selecione o responsável.'), findsOneWidget);
      expect(find.text('Informe a data de vencimento.'), findsOneWidget);
      expect(pedidos, isEmpty);
      final campos = find.byType(TextFormField);
      await tester.enterText(campos.first, 'Conferir documentos 📋');
      await tester.enterText(campos.at(1), 'Descrição com emoji ✅');
      await tester.tap(find.byType(DropdownButtonFormField<int>).first);
      await tester.pumpAndSettle();
      expect(find.text('Empresa inativa'), findsNothing);
      await tester.tap(find.text('Empresa Aurora').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<int>).last);
      await tester.pumpAndSettle();
      expect(find.text('Responsável inativo'), findsNothing);
      await tester.tap(find.text('Ana Silva').last);
      await tester.pumpAndSettle();
      await _selecionarData(tester, '20/12/2026');
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(
        find.text('A empresa foi inativada. Confira a seleção.'),
        findsOneWidget,
      );
      expect(find.text('Conferir documentos 📋'), findsOneWidget);
      falhar = false;
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(find.text('Pendente'), findsOneWidget);
      expect(find.text('Conferir documentos 📋'), findsOneWidget);
      situacao = 'INATIVO';
      await tester.ensureVisible(
        find.byTooltip('Editar Conferir documentos 📋'),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byTooltip('Editar Conferir documentos 📋').hitTestable(),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Empresa Aurora (inativa, vínculo atual)'),
        findsOneWidget,
      );
      expect(find.text('Ana Silva (inativo, vínculo atual)'), findsOneWidget);
      expect(find.text('20/12/2026'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('dataVencimento')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('dataVencimento')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar').last);
      await tester.pumpAndSettle();
      expect(find.text('20/12/2026'), findsOneWidget);
      await _selecionarData(tester, '21/12/2026');
      prazoEsperado = '2026-12-21';
      await tester.enterText(
        find.byType(TextFormField).first,
        'Conferência atualizada',
      );
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(pedidos.last.method, 'PUT');
      expect(find.text('Conferência atualizada'), findsOneWidget);
    },
  );
}
