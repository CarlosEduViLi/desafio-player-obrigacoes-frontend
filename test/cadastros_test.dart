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
      await tester.tap(find.widgetWithText(CheckboxListTile, 'Empresa Alfa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(responsaveis.single['nome'], 'Pessoa Responsável');
      expect(find.text('Pessoa Responsável'), findsOneWidget);
    },
  );

  testWidgets('cria conta, entra e ganha empresa após resgatar o convite', (
    tester,
  ) async {
    Map<String, Object?>? cadastro;
    var entrou = false;
    var vinculado = false;
    final codigo = 'A' * 43;
    await tester.pumpWidget(
      ObrigacoesApp(
        api: _api(
          MockClient((pedido) async {
            switch (pedido.url.path) {
              case '/api/sessao':
                if (!entrou) return http.Response('', 401);
                return _json({
                  'login': 'gestor.teste',
                  'perfil': 'GESTOR_EMPRESA',
                  'empresaIds': vinculado ? [13] : [],
                });
              case '/api/sessao/csrf':
                return _json({'headerName': 'X-CSRF-TOKEN', 'token': 'teste'});
              case '/api/sessao/cadastro':
                expect(pedido.headers['x-csrf-token'], 'teste');
                cadastro = (jsonDecode(utf8.decode(pedido.bodyBytes)) as Map)
                    .cast<String, Object?>();
                return http.Response('', 201);
              case '/api/sessao/login':
                expect(pedido.bodyFields['username'], 'gestor.teste');
                entrou = true;
                return http.Response('', 204);
              case '/api/sessao/convite':
                expect(jsonDecode(pedido.body), {'codigo': codigo});
                vinculado = true;
                return http.Response('', 204);
              case '/api/empresas':
                expect(vinculado, isTrue);
                return _json([
                  {'id': 13, 'nome': 'Empresa Aurora', 'situacao': 'ATIVO'},
                ]);
              default:
                throw StateError('Rota não esperada: ${pedido.url.path}');
            }
          }),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Criar conta'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<Perfil>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gestor de empresa').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'gestor.teste');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Senha-apenas-de-teste',
    );
    await tester.tap(find.text('Criar e entrar'));
    await tester.pumpAndSettle();
    expect(cadastro?['perfil'], 'GESTOR_EMPRESA');
    expect(cadastro?.containsKey('empresaInformada'), isFalse);
    expect(find.text('Sem empresas vinculadas'), findsOneWidget);

    await tester.tap(find.text('Usar convite'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), codigo);
    await tester.tap(find.text('Resgatar convite'));
    await tester.pumpAndSettle();
    expect(find.text('Sem empresas vinculadas'), findsNothing);
    expect(find.text('Empresa Aurora'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'Responsáveis'), findsOneWidget);
  });

  testWidgets(
    'ADM gera convite para empresa ativa e pode revogar vínculo e inativar conta',
    (tester) async {
      var ativa = true;
      var vinculada = true;
      final codigo = 'B' * 43;
      await tester.pumpWidget(
        ObrigacoesApp(
          api: _api(
            MockClient((pedido) async {
              switch (pedido.url.path) {
                case '/api/sessao':
                  return _json({
                    'login': 'admin.teste',
                    'perfil': 'ADMINISTRADOR',
                    'empresaIds': [],
                  });
                case '/api/sessao/csrf':
                  return _json({
                    'headerName': 'X-CSRF-TOKEN',
                    'token': 'teste',
                  });
                case '/api/empresas':
                  return _json([
                    {'id': 13, 'nome': 'Empresa Aurora', 'situacao': 'ATIVO'},
                    {
                      'id': 14,
                      'nome': 'Empresa Inativa',
                      'situacao': 'INATIVO',
                    },
                  ]);
                case '/api/acessos/contas':
                  return _json([
                    {
                      'id': 7,
                      'login': 'gestor.teste',
                      'perfil': 'GESTOR_EMPRESA',
                      'ativa': ativa,
                      'empresaIds': vinculada ? [13] : [],
                    },
                  ]);
                case '/api/acessos/convites':
                  expect(pedido.headers['x-csrf-token'], 'teste');
                  expect(jsonDecode(pedido.body), {
                    'empresaId': 13,
                    'perfil': 'GESTOR_EMPRESA',
                  });
                  return _json({
                    'codigo': codigo,
                    'expiraEm': '2027-01-04T14:00:00Z',
                  }, 201);
                case '/api/acessos/contas/7/empresas':
                  expect(jsonDecode(pedido.body), {'empresaIds': []});
                  vinculada = false;
                  return http.Response('', 204);
                case '/api/acessos/contas/7/situacao':
                  expect(jsonDecode(pedido.body), {'ativa': false});
                  ativa = false;
                  return http.Response('', 204);
                default:
                  throw StateError('Rota não esperada: ${pedido.url.path}');
              }
            }),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(Tab, 'Contas e acessos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gerar convite'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<Perfil>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gestor de empresa').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      expect(find.text('Empresa Inativa'), findsNothing);
      await tester.tap(find.text('Empresa Aurora').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gerar código'));
      await tester.pumpAndSettle();
      expect(find.text(codigo), findsOneWidget);
      await tester.tap(find.text('Fechar'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Editar vínculos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Editar vínculos'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CheckboxListTile, 'Empresa Aurora'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(find.text('Sem empresas vinculadas'), findsOneWidget);

      await tester.ensureVisible(find.text('Inativar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Inativar'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Inativar'));
      await tester.pumpAndSettle();
      expect(find.text('Gestor de empresa · Inativa'), findsOneWidget);
    },
  );
}
