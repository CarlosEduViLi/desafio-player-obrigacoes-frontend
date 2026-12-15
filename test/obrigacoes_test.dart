import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:obrigacoes_web/api/api_cliente.dart';
import 'package:obrigacoes_web/cadastros/cadastros_api.dart';
import 'package:obrigacoes_web/main.dart';
import 'package:obrigacoes_web/obrigacoes/obrigacoes_api.dart';
import 'package:obrigacoes_web/obrigacoes/tela_obrigacoes.dart';
import 'package:obrigacoes_web/sessao/sessao_api.dart';

http.Response _json(Object dados, [int status = 200]) => http.Response(
  jsonEncode(dados),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, Object?> _obrigacao(int id, String status) => {
  'id': id,
  'titulo': 'Obrigação $id',
  'descricao': id == 1 ? 'Conferir documentos fiscais' : null,
  'status': status,
  'empresaId': 31,
  'responsavelId': 7,
};

void main() {
  testWidgets('funcionário abre a aba, consulta os nomes e atualiza a lista', (
    tester,
  ) async {
    var consultas = 0;
    final api = SessaoApi(
      MockClient((pedido) async {
        expect(pedido.method, 'GET');
        return switch (pedido.url.path) {
          '/api/sessao' => _json({
            'login': 'funcionario.teste',
            'perfil': 'FUNCIONARIO',
            'empresaIds': [31],
          }),
          '/api/obrigacoes' => _json([
            _obrigacao(1, ++consultas == 1 ? 'PENDENTE' : 'EM_ANDAMENTO'),
            _obrigacao(2, 'EM_ANDAMENTO'),
            _obrigacao(3, 'CONCLUIDA'),
          ]),
          '/api/obrigacoes/1/anexos' => _json([]),
          '/api/empresas' => _json([
            {'id': 31, 'nome': 'Padaria Aurora', 'situacao': 'INATIVO'},
          ]),
          '/api/usuarios' => _json([
            {'id': 7, 'nome': 'Ana Silva', 'situacao': 'INATIVO'},
          ]),
          _ => throw StateError('Rota inesperada: ${pedido.url.path}'),
        };
      }),
      origem: Uri.parse('http://localhost:8081'),
    );
    await tester.pumpWidget(ObrigacoesApp(api: api));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Tab, 'Obrigações'));
    await tester.pumpAndSettle();

    expect(find.text('Nova obrigação'), findsNothing);
    expect(find.text('Iniciar'), findsNothing);
    expect(find.text('Concluir'), findsNothing);
    expect(find.text('Obrigação 1'), findsOneWidget);
    expect(find.text('Conferir documentos fiscais'), findsOneWidget);
    expect(find.text('Empresa · Padaria Aurora'), findsNWidgets(3));
    expect(find.text('Responsável · Ana Silva'), findsNWidgets(3));
    expect(find.text('Pendente'), findsOneWidget);
    expect(find.text('Em andamento'), findsOneWidget);
    expect(find.text('Concluída'), findsOneWidget);
    await tester.tap(find.text('Pendente · 1'));
    await tester.pumpAndSettle();
    expect(find.text('Obrigação 2'), findsNothing);
    final busca = find.byType(TextField);
    await tester.enterText(busca, 'obrigacao 2');
    await tester.pumpAndSettle();
    expect(
      find.text('Nenhuma obrigação corresponde à busca ou ao filtro.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Todas'));
    await tester.pumpAndSettle();
    expect(find.text('Obrigação 2'), findsOneWidget);
    expect(find.text('Obrigação 1'), findsNothing);
    await tester.tap(find.byTooltip('Limpar busca'));
    await tester.pumpAndSettle();
    expect(find.text('Obrigação 1'), findsOneWidget);
    await tester.tap(find.byTooltip('Atualizar obrigações'));
    await tester.pumpAndSettle();
    expect(consultas, 2);
    expect(find.text('Pendente'), findsNothing);
    expect(find.text('Em andamento'), findsNWidgets(2));
    await tester.ensureVisible(find.text('Anexos').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anexos').first.hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Selecionar arquivos'), findsOneWidget);
  });

  testWidgets('gestor consulta responsáveis e possui ações de gestão', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final caminhos = <String>[];
    final api = SessaoApi(
      MockClient((pedido) async {
        caminhos.add(pedido.url.path);
        return switch (pedido.url.path) {
          '/api/sessao' => _json({
            'login': 'gestor.teste',
            'perfil': 'GESTOR_EMPRESA',
            'empresaIds': [31],
          }),
          '/api/obrigacoes' => _json([
            {
              ..._obrigacao(1, 'PENDENTE'),
              'titulo': 'Conferência mensal de documentos contábeis da empresa',
            },
          ]),
          '/api/empresas' => _json([
            {
              'id': 31,
              'nome':
                  'Empresa com um nome comprido para testar a quebra de linha',
              'situacao': 'ATIVO',
            },
          ]),
          '/api/usuarios' => _json([
            {
              'id': 7,
              'nome': 'Ana Silva',
              'situacao': 'ATIVO',
              'empresaIds': [31],
            },
          ]),
          '/api/obrigacoes/1/anexos' => _json([]),
          _ => throw StateError('Rota não autorizada: ${pedido.url.path}'),
        };
      }),
      origem: Uri.parse('http://localhost:8081'),
    );
    await tester.pumpWidget(ObrigacoesApp(api: api));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Tab, 'Obrigações'));
    await tester.pumpAndSettle();
    expect(find.text('Responsável · Ana Silva'), findsOneWidget);
    expect(caminhos, contains('/api/usuarios'));
    expect(find.widgetWithText(Tab, 'Responsáveis'), findsOneWidget);
    expect(find.text('Nova obrigação'), findsOneWidget);
    expect(find.text('Iniciar'), findsOneWidget);
    expect(find.text('Concluir'), findsNothing);
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Anexos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anexos'));
    await tester.pumpAndSettle();
    expect(find.text('Documentos anexados'), findsOneWidget);
    expect(find.text('Selecionar arquivos'), findsOneWidget);
    expect(find.text('Nenhum documento anexado.'), findsOneWidget);
  });

  testWidgets(
    'trata falha, permite repetir e remove dados após perder acesso',
    (tester) async {
      var consultas = 0;
      final cliente = ApiCliente(
        MockClient((pedido) async {
          if (pedido.url.path == '/api/obrigacoes') {
            consultas++;
            return switch (consultas) {
              1 => http.Response('', 500),
              2 => _json([_obrigacao(1, 'PENDENTE')]),
              3 => _json([]),
              _ => http.Response('', 401),
            };
          }
          return _json([]);
        }),
        origem: Uri.parse('http://localhost:8081'),
      );
      addTearDown(cliente.fechar);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TelaObrigacoes(
              api: ObrigacoesApi(cliente),
              cadastros: CadastrosApi(cliente),
              podeVerResponsaveis: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(ApiCliente.falhaConexao.mensagem), findsOneWidget);
      await tester.tap(find.text('Tentar novamente'));
      await tester.pumpAndSettle();
      expect(find.text('Obrigação 1'), findsOneWidget);
      await tester.tap(find.byTooltip('Atualizar obrigações'));
      await tester.pumpAndSettle();
      expect(find.text('Nenhuma obrigação disponível.'), findsOneWidget);
      expect(find.text('Obrigação 1'), findsNothing);
      await tester.tap(find.byTooltip('Atualizar obrigações'));
      await tester.pumpAndSettle();
      expect(find.text('Sua sessão expirou. Entre novamente.'), findsOneWidget);
      expect(find.text('Nenhuma obrigação disponível.'), findsNothing);
    },
  );

  testWidgets(
    'mostra carregamento e bloqueia atualização durante a requisição',
    (tester) async {
      final resposta = Completer<http.Response>();
      final cliente = ApiCliente(
        MockClient((_) => resposta.future),
        origem: Uri.parse('http://localhost:8081'),
      );
      addTearDown(cliente.fechar);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TelaObrigacoes(
              api: ObrigacoesApi(cliente),
              cadastros: CadastrosApi(cliente),
              podeVerResponsaveis: false,
            ),
          ),
        ),
      );
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(
        tester.widget<IconButton>(find.byType(IconButton)).onPressed,
        isNull,
      );
      resposta.complete(_json([]));
      await tester.pumpAndSettle();
      expect(find.text('Nenhuma obrigação disponível.'), findsOneWidget);
    },
  );
}
