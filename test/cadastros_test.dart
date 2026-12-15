import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:obrigacoes_web/cadastros/cadastros_api.dart';
import 'package:obrigacoes_web/main.dart';
import 'package:obrigacoes_web/sessao/sessao_api.dart';

http.Response _json(Object dados, [int status = 200]) => http.Response(
  jsonEncode(dados),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

SessaoApi _api(MockClient client) =>
    SessaoApi(client, origem: Uri.parse('http://localhost:8081'));

void main() {
  testWidgets(
    'cadastra e edita empresa e cadastra um responsável pela interface',
    (tester) async {
      final empresas = <Map<String, Object?>>[];
      final responsaveis = <Map<String, Object?>>[];

      await tester.pumpWidget(
        ObrigacoesApp(
          api: _api(
            MockClient((pedido) async {
              final caminho = pedido.url.path;
              if (caminho == '/api/sessao') {
                return _json({
                  'login': 'admin.teste',
                  'perfil': 'ADMINISTRADOR',
                });
              }
              if (caminho == '/api/sessao/csrf') {
                return _json({'headerName': 'X-CSRF-TOKEN', 'token': 'teste'});
              }
              final lista = caminho.startsWith('/api/empresas')
                  ? empresas
                  : responsaveis;
              if (pedido.method == 'GET') return _json(lista);
              expect(pedido.headers['x-csrf-token'], 'teste');
              final dados = (jsonDecode(utf8.decode(pedido.bodyBytes)) as Map)
                  .cast<String, Object?>();
              final cadastro = {'id': 1, ...dados};
              if (pedido.method == 'PUT') {
                expect(caminho, '/api/empresas/1');
                lista[0] = cadastro;
                return _json(cadastro);
              }
              lista.add(cadastro);
              return _json(cadastro, 201);
            }),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Nova empresa'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Empresa Alfa');
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(empresas.single['nome'], 'Empresa Alfa');
      expect(empresas.single['situacao'], 'INATIVO');
      expect(find.text('Empresa Alfa'), findsOneWidget);

      await tester.tap(find.byTooltip('Editar Empresa Alfa'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<Situacao>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ativo').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(empresas.single['situacao'], 'ATIVO');

      await tester.tap(find.widgetWithText(Tab, 'Responsáveis'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Novo responsável'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Pessoa Responsável');
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(responsaveis.single['nome'], 'Pessoa Responsável');
      expect(find.text('Pessoa Responsável'), findsOneWidget);
    },
  );

  testWidgets(
    'solicita cadastro de gestor e informa que a liberação depende de aprovação',
    (tester) async {
      Map<String, Object?>? solicitacao;
      await tester.pumpWidget(
        ObrigacoesApp(
          api: _api(
            MockClient((pedido) async {
              switch (pedido.url.path) {
                case '/api/sessao':
                  return http.Response('', 401);
                case '/api/sessao/csrf':
                  return _json({
                    'headerName': 'X-CSRF-TOKEN',
                    'token': 'teste',
                  });
                case '/api/sessao/cadastro':
                  expect(pedido.headers['x-csrf-token'], 'teste');
                  solicitacao = (jsonDecode(
                    utf8.decode(pedido.bodyBytes),
                  ) as Map).cast<String, Object?>();
                  return http.Response('', 202);
                default:
                  throw StateError('Rota não esperada: ${pedido.url.path}');
              }
            }),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Solicitar acesso'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<Perfil>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gestor de empresa').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'Empresa Alfa');
      await tester.enterText(find.byType(TextFormField).at(1), 'gestor.teste');
      await tester.enterText(
        find.byType(TextFormField).at(2),
        'Senha-apenas-de-teste',
      );
      await tester.ensureVisible(find.text('Enviar solicitação'));
      await tester.tap(find.text('Enviar solicitação'));
      await tester.pumpAndSettle();
      expect(solicitacao?['perfil'], 'GESTOR_EMPRESA');
      expect(solicitacao?['empresaInformada'], 'Empresa Alfa');
      expect(find.text('Solicitação recebida'), findsOneWidget);
    },
  );

  testWidgets('aprova solicitação apenas com empresa ativa selecionada', (
    tester,
  ) async {
    var aprovada = false;
    await tester.pumpWidget(
      ObrigacoesApp(
        api: _api(
          MockClient((pedido) async {
            switch (pedido.url.path) {
              case '/api/sessao':
                return _json({
                  'login': 'admin.teste',
                  'perfil': 'ADMINISTRADOR',
                });
              case '/api/sessao/csrf':
                return _json({'headerName': 'X-CSRF-TOKEN', 'token': 'teste'});
              case '/api/empresas':
                return _json([
                  {'id': 13, 'nome': 'Empresa Ativa', 'situacao': 'ATIVO'},
                  {'id': 14, 'nome': 'Empresa Inativa', 'situacao': 'INATIVO'},
                ]);
              case '/api/acessos/solicitacoes':
                return _json(
                  aprovada
                      ? []
                      : [
                          {
                            'id': 7,
                            'login': 'gestor.teste',
                            'perfil': 'GESTOR_EMPRESA',
                            'empresaInformada': 'Empresa Ativa',
                          },
                        ],
                );
              case '/api/acessos/solicitacoes/7/aprovar':
                expect(pedido.method, 'PUT');
                expect(jsonDecode(pedido.body), {
                  'empresaIds': [13],
                });
                aprovada = true;
                return http.Response('', 204);
              default:
                throw StateError('Rota não esperada: ${pedido.url.path}');
            }
          }),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Tab, 'Solicitações'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Revisar e aprovar'));
    await tester.pumpAndSettle();
    final dialogo = find.byType(AlertDialog);
    expect(
      find.descendant(of: dialogo, matching: find.text('Empresa Inativa')),
      findsNothing,
    );
    final aprovar = find.widgetWithText(FilledButton, 'Aprovar acesso');
    expect(tester.widget<FilledButton>(aprovar).onPressed, isNull);
    await tester.tap(
      find.descendant(
        of: dialogo,
        matching: find.widgetWithText(CheckboxListTile, 'Empresa Ativa'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(aprovar);
    await tester.pumpAndSettle();
    expect(aprovada, isTrue);
    expect(find.text('Nenhuma solicitação pendente.'), findsOneWidget);
  });
}
