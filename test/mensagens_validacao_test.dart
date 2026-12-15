import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:obrigacoes_web/main.dart';
import 'package:obrigacoes_web/sessao/sessao_api.dart';

void main() {
  for (final administrador in [false, true]) {
    testWidgets(
      'orienta sobre senhas curtas e longas no cadastro ${administrador ? 'administrativo' : 'público'}',
      (tester) async {
        var envios = 0;
        final api = SessaoApi(
          MockClient((pedido) async {
            switch (pedido.url.path) {
              case '/api/sessao':
                return http.Response(
                  jsonEncode({'login': 'admin', 'perfil': 'ADMINISTRADOR'}),
                  administrador ? 200 : 401,
                );
              case '/api/sessao/csrf':
                return http.Response(
                  jsonEncode({'headerName': 'X-CSRF-TOKEN', 'token': 'teste'}),
                  200,
                );
              case '/api/sessao/cadastro':
              case '/api/acessos/contas' when pedido.method == 'POST':
                envios++;
                return http.Response(
                  jsonEncode({'detail': 'Cadastro de teste recebido.'}),
                  400,
                );
              case '/api/empresas':
              case '/api/acessos/contas':
                return http.Response('[]', 200);
              default:
                throw StateError('Rota inesperada: ${pedido.url.path}');
            }
          }),
          origem: Uri.parse('http://localhost:8081'),
        );
        await tester.pumpWidget(ObrigacoesApp(api: api));
        await tester.pumpAndSettle();
        if (administrador) {
          await tester.tap(find.widgetWithText(Tab, 'Contas e acessos'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Nova conta'));
        } else {
          await tester.tap(find.text('Criar conta'));
        }
        await tester.pumpAndSettle();
        final campos = find.byType(TextFormField);
        await tester.enterText(campos.first, 'conta.teste');
        final enviar = find.widgetWithText(
          FilledButton,
          administrador ? 'Salvar' : 'Criar e entrar',
        );
        for (final curta in ['123456', 'á' * 5]) {
          await tester.enterText(campos.last, curta);
          await tester.tap(enviar);
          await tester.pumpAndSettle();
          expect(
            find.text('Use pelo menos 12 caracteres na senha.'),
            findsOneWidget,
          );
          expect(envios, 0);
        }
        for (final emoji in [
          '😀',
          '🇧🇷',
          '👩🏽‍💻',
          '1️⃣',
          '❤️',
          '🏽',
          '🫨',
        ]) {
          await tester.enterText(campos.last, 'SenhaTeste123$emoji');
          await tester.tap(enviar);
          await tester.pumpAndSettle();
          expect(find.text('Use uma senha sem emojis.'), findsOneWidget);
          expect(envios, 0);
        }
        for (final longa in ['a' * 73, 'á' * 37]) {
          await tester.enterText(campos.last, longa);
          await tester.tap(enviar);
          await tester.pumpAndSettle();
          expect(
            find.text(
              'Esta senha é muito longa. Escolha uma senha mais curta.',
            ),
            findsOneWidget,
          );
          expect(envios, 0);
        }
        await tester.enterText(campos.last, 'á' * 36);
        await tester.tap(enviar);
        await tester.pumpAndSettle();
        expect(envios, 1);
        expect(find.text('Cadastro de teste recebido.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
