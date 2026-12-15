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

void main() {
  testWidgets(
    'gestor edita empresa e cria responsável com acesso na empresa autorizada',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 1100));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final pessoas = <Map<String, Object?>>[];
      Map<String, dynamic>? envio;
      final api = SessaoApi(
        MockClient((pedido) async {
          switch (pedido.url.path) {
            case '/api/sessao':
              return _json({
                'login': 'gestor',
                'perfil': 'GESTOR_EMPRESA',
                'empresaIds': [31],
              });
            case '/api/sessao/csrf':
              return _json({'headerName': 'X-CSRF-TOKEN', 'token': 'teste'});
            case '/api/empresas':
              return _json([
                {'id': 31, 'nome': 'Empresa autorizada', 'situacao': 'ATIVO'},
              ]);
            case '/api/usuarios':
              if (pedido.method == 'GET') return _json(pessoas);
              envio = jsonDecode(
                utf8.decode(pedido.bodyBytes),
              ) as Map<String, dynamic>;
              pessoas.add({'id': 7, ...envio!, 'podeEditar': true});
              return _json(pessoas.single, 201);
            default:
              throw StateError('Rota inesperada: ${pedido.url.path}');
          }
        }),
        origem: Uri.parse('http://localhost:8081'),
      );
      await tester.pumpWidget(ObrigacoesApp(api: api));
      await tester.pumpAndSettle();
      expect(find.text('Nova empresa'), findsNothing);
      expect(find.byTooltip('Editar Empresa autorizada'), findsOneWidget);
      expect(find.widgetWithText(Tab, 'Contas e acessos'), findsNothing);
      await tester.tap(find.widgetWithText(Tab, 'Responsáveis'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Novo responsável'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Ana Silva');
      await tester.tap(
        find.widgetWithText(CheckboxListTile, 'Empresa autorizada'),
      );
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      final campos = find.byType(TextFormField);
      await tester.enterText(campos.at(1), 'ana.silva');
      await tester.enterText(campos.at(2), 'SenhaDeTeste123!');
      await tester.ensureVisible(find.text('Salvar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar').hitTestable());
      await tester.pumpAndSettle();
      expect(envio?['empresaIds'], [31]);
      expect(envio?['login'], 'ana.silva');
      expect(envio?['senha'], 'SenhaDeTeste123!');
      expect(find.text('Acesso: ana.silva'), findsOneWidget);
    },
  );
}
