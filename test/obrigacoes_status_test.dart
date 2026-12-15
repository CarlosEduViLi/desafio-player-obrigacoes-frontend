import 'dart:async';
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
  testWidgets('avança na ordem, trata conflito e confirma a conclusão', (
    tester,
  ) async {
    var status = 'PENDENTE';
    var falhar = true;
    var alteracoes = 0;
    final espera = Completer<void>();
    Map<String, Object?> obrigacao() => {
      'id': 1,
      'titulo': 'Fechamento mensal',
      'descricao': null,
      'status': status,
      'empresaId': 31,
      'responsavelId': 7,
    };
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
          case '/api/usuarios':
            return _json([]);
          case '/api/obrigacoes':
            return _json([obrigacao()]);
          case '/api/obrigacoes/1/status':
            alteracoes++;
            expect(pedido.method, 'PATCH');
            expect(pedido.headers['x-csrf-token'], 'teste');
            if (falhar) {
              return _json({
                'detail': 'A obrigação foi atualizada. Confira o status atual.',
              }, 409);
            }
            final destino =
                (jsonDecode(pedido.body) as Map)['status'] as String;
            expect(
              destino,
              status == 'PENDENTE' ? 'EM_ANDAMENTO' : 'CONCLUIDA',
            );
            if (status == 'PENDENTE') await espera.future;
            status = destino;
            return _json(obrigacao());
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
    await tester.ensureVisible(find.text('Iniciar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Iniciar').hitTestable());
    await tester.pumpAndSettle();
    expect(
      find.text('A obrigação foi atualizada. Confira o status atual.'),
      findsOneWidget,
    );
    expect(find.text('Pendente'), findsOneWidget);
    falhar = false;
    await tester.ensureVisible(find.text('Iniciar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Iniciar').hitTestable());
    await tester.pump();
    expect(find.text('Atualizando…'), findsOneWidget);
    await tester.tap(find.text('Atualizando…'));
    expect(alteracoes, 2);
    espera.complete();
    await tester.pumpAndSettle();
    expect(find.text('Em andamento'), findsOneWidget);
    expect(find.text('Iniciar'), findsNothing);
    await tester.ensureVisible(find.text('Concluir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Concluir').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(alteracoes, 2);
    await tester.ensureVisible(find.text('Concluir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Concluir').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Concluir'));
    await tester.pumpAndSettle();
    expect(alteracoes, 3);
    expect(find.text('Concluída'), findsOneWidget);
    expect(find.text('Iniciar'), findsNothing);
    expect(find.text('Concluir'), findsNothing);
  });
}
