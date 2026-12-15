import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:obrigacoes_web/main.dart';
import 'package:obrigacoes_web/sessao/sessao_api.dart';

void main() {
  testWidgets('valida campos, exibe login inválido e permite entrar e sair', (
    tester,
  ) async {
    var autenticado = false;
    final api = SessaoApi(
      MockClient((req) async {
        switch (req.url.path) {
          case '/api/sessao/csrf':
            return http.Response(
              jsonEncode({'headerName': 'X-CSRF-TOKEN', 'token': 'csrf'}),
              200,
            );
          case '/api/sessao/login':
            autenticado =
                req.bodyFields['username'] == 'admin.teste' &&
                req.bodyFields['password'] == 'senha.correta';
            return http.Response('', autenticado ? 204 : 401);
          case '/api/sessao/sair':
            autenticado = false;
            return http.Response('', 204);
          case '/api/sessao':
            return autenticado
                ? http.Response(
                    jsonEncode({
                      'login': 'admin.teste',
                      'perfil': 'ADMINISTRADOR',
                    }),
                    200,
                  )
                : http.Response('', 401);
          case '/api/empresas':
            return http.Response('[]', 200);
          default:
            throw StateError('Rota inesperada: ${req.url.path}');
        }
      }),
      origem: Uri.parse('http://localhost:8081'),
    );

    await tester.pumpWidget(ObrigacoesApp(api: api));
    await tester.pumpAndSettle();

    final entrar = find.widgetWithText(FilledButton, 'Entrar');
    await tester.tap(entrar);
    await tester.pumpAndSettle();
    expect(find.text('Informe seu login.'), findsOneWidget);
    expect(find.text('Informe sua senha.'), findsOneWidget);

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.first, ' admin.teste ');
    await tester.enterText(campos.last, 'senha.errada');
    await tester.tap(entrar);
    await tester.pumpAndSettle();
    expect(find.text('Login ou senha incorretos.'), findsOneWidget);

    await tester.enterText(campos.last, 'senha.correta');
    await tester.tap(entrar);
    await tester.pumpAndSettle();
    expect(find.text('admin.teste'), findsOneWidget);
    expect(find.text('Administrador'), findsOneWidget);

    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();
    expect(find.text('Entre na sua conta'), findsOneWidget);
    expect(find.text('Administrador'), findsNothing);
  });
}
