import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:obrigacoes_web/api/api_cliente.dart';
import 'package:obrigacoes_web/cadastros/cadastros_api.dart';
import 'package:obrigacoes_web/cadastros/tela_cadastros.dart';

void main() {
  for (final tipo in TipoCadastro.values) {
    testWidgets('rejeita emojis no cadastro e na edição de ${tipo.name}', (
      tester,
    ) async {
      var nome = 'João & Filhos 123';
      var envios = 0;
      final cliente = ApiCliente(
        MockClient((pedido) async {
          if (pedido.url.path == '/api/sessao/csrf') {
            return http.Response(
              jsonEncode({'headerName': 'X-CSRF-TOKEN', 'token': 'teste'}),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          if (pedido.method == 'GET') {
            return http.Response(
              jsonEncode([
                {
                  'id': 1,
                  'nome': nome,
                  'situacao': 'ATIVO',
                  'empresaIds': [1],
                },
              ]),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          envios++;
          nome =
              (jsonDecode(utf8.decode(pedido.bodyBytes))
                      as Map<String, dynamic>)['nome']
                  as String;
          return http.Response(
            jsonEncode({
              'id': 1,
              'nome': nome,
              'situacao': 'ATIVO',
              'empresaIds': [1],
            }),
            pedido.method == 'POST' ? 201 : 200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
        origem: Uri.parse('http://localhost:8081'),
      );
      addTearDown(cliente.fechar);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TelaCadastros(
              tipo: tipo,
              api: CadastrosApi(cliente),
              podeEditar: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(tipo.novo));
      await tester.pumpAndSettle();
      if (tipo == TipoCadastro.responsavel) {
        await tester.tap(find.byType(CheckboxListTile));
        await tester.pumpAndSettle();
      }
      for (final emoji in ['😀', '🇧🇷', '👩🏽‍💻', '1️⃣', '❤️', '🫨']) {
        await tester.enterText(find.byType(TextFormField), 'Nome $emoji');
        await tester.tap(find.text('Salvar'));
        await tester.pumpAndSettle();
        expect(find.text('Use um nome sem emojis.'), findsOneWidget);
        expect(envios, 0);
      }
      await tester.enterText(
        find.byType(TextFormField),
        "José D'Ávila & Filhos 123",
      );
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(envios, 1);
      expect(nome, "José D'Ávila & Filhos 123");
      await tester.tap(find.byTooltip("Editar José D'Ávila & Filhos 123"));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Nome 😀');
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(find.text('Use um nome sem emojis.'), findsOneWidget);
      expect(envios, 1);
      await tester.enterText(find.byType(TextFormField), 'Clínica São João');
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(envios, 2);
      expect(find.text('Clínica São João'), findsOneWidget);
    });
  }
}
