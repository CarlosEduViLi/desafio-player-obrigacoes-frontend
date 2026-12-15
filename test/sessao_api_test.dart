import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:obrigacoes_web/sessao/sessao_api.dart';

void main() {
  final origem = Uri.parse('http://localhost:8081');

  http.Response json(Map<String, String> dados) => http.Response(
    jsonEncode(dados),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  test('envia o formulário e consulta a sessão criada pela API', () async {
    final requisicoes = <String>[];
    final api = SessaoApi(
      MockClient((req) async {
        requisicoes.add('${req.method} ${req.url.path}');
        expect(req.url.origin, origem.origin);
        return switch (req.url.path) {
          '/api/sessao/csrf' => json({
            'headerName': 'X-CSRF-TOKEN',
            'token': 'csrf-login',
          }),
          '/api/sessao/login' => () {
            expect(req.headers['x-csrf-token'], 'csrf-login');
            expect(
              req.headers['content-type'],
              startsWith('application/x-www-form-urlencoded'),
            );
            expect(req.bodyFields, {
              'username': 'usuario.teste',
              'password': ' senha & já ',
            });
            return http.Response('', 204);
          }(),
          '/api/sessao' => json({
            'login': 'usuario.teste',
            'perfil': 'FUNCIONARIO',
          }),
          _ => throw StateError('Rota inesperada: ${req.url.path}'),
        };
      }),
      origem: origem,
    );
    addTearDown(api.fechar);

    final sessao = await api.entrar('usuario.teste', ' senha & já ');
    expect(sessao.login, 'usuario.teste');
    expect(sessao.perfil, Perfil.funcionario);
    expect(requisicoes, [
      'GET /api/sessao/csrf',
      'POST /api/sessao/login',
      'GET /api/sessao',
    ]);
  });

  test('obtém outro token CSRF para encerrar a sessão', () async {
    var autenticado = false;
    final api = SessaoApi(
      MockClient((req) async {
        switch (req.url.path) {
          case '/api/sessao/csrf':
            return json({
              'headerName': 'X-CSRF-TOKEN',
              'token': autenticado ? 'csrf-sair' : 'csrf-login',
            });
          case '/api/sessao/login':
            expect(req.headers['x-csrf-token'], 'csrf-login');
            autenticado = true;
            return http.Response('', 204);
          case '/api/sessao/sair':
            expect(req.method, 'POST');
            expect(req.headers['x-csrf-token'], 'csrf-sair');
            autenticado = false;
            return http.Response('', 204);
          case '/api/sessao':
            return autenticado
                ? json({'login': 'admin.teste', 'perfil': 'ADMINISTRADOR'})
                : http.Response('', 401);
          default:
            throw StateError('Rota inesperada: ${req.url.path}');
        }
      }),
      origem: origem,
    );
    addTearDown(api.fechar);

    expect(await api.consultar(), isNull);
    expect(
      (await api.entrar('admin.teste', 'senha.teste')).perfil,
      Perfil.administrador,
    );
    await api.sair();
    expect(await api.consultar(), isNull);
  });

  test('diferencia credenciais inválidas de falha ao acessar a API', () async {
    final api = SessaoApi(
      MockClient((req) async {
        return switch (req.url.path) {
          '/api/sessao/csrf' => json({
            'headerName': 'X-CSRF-TOKEN',
            'token': 'csrf-login',
          }),
          '/api/sessao/login' => http.Response('', 401),
          _ => http.Response('', 502),
        };
      }),
      origem: origem,
    );
    addTearDown(api.fechar);

    await expectLater(
      api.entrar('usuario.teste', 'errada'),
      throwsA(
        isA<SessaoException>().having(
          (erro) => erro.mensagem,
          'mensagem',
          'Login ou senha incorretos.',
        ),
      ),
    );
    await expectLater(
      api.consultar(),
      throwsA(
        isA<SessaoException>().having(
          (erro) => erro.mensagem,
          'mensagem',
          'Não foi possível acessar o sistema. Verifique sua conexão e tente novamente.',
        ),
      ),
    );
  });
}
