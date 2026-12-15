import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:obrigacoes_web/anexos/anexos_api.dart';
import 'package:obrigacoes_web/anexos/arquivo_selecionado.dart';
import 'package:obrigacoes_web/anexos/dialogo_anexos.dart';
import 'package:obrigacoes_web/api/api_cliente.dart';

http.Response _json(Object dados, [int status = 200]) => http.Response(
  jsonEncode(dados),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  testWidgets(
    'envia múltiplos arquivos, recupera falha parcial e baixa o conteúdo',
    (tester) async {
      final enviados = <Map<String, Object?>>[];
      final tentativas = <String>[];
      var falhar = true;
      String? nomeBaixado;
      Uint8List? dadosBaixados;
      final cliente = ApiCliente(
        MockClient((pedido) async {
          if (pedido.url.path == '/api/sessao/csrf') {
            return _json({'headerName': 'X-CSRF-TOKEN', 'token': 'teste'});
          }
          if (pedido.url.path == '/api/obrigacoes/17/anexos' &&
              pedido.method == 'GET') {
            return _json(enviados);
          }
          if (pedido.method == 'POST') {
            expect(pedido.url.path, '/api/obrigacoes/17/anexos');
            expect(pedido.headers['x-csrf-token'], 'teste');
            expect(
              pedido.headers['content-type'],
              startsWith('multipart/form-data; boundary='),
            );
            final corpo = utf8.decode(pedido.bodyBytes, allowMalformed: true);
            expect(corpo, contains('name="arquivo"'));
            final nome = corpo.contains('relatório.txt')
                ? 'relatório.txt'
                : 'recibo.pdf';
            tentativas.add(nome);
            if (nome == 'recibo.pdf' && falhar) {
              return _json({
                'detail':
                    'Não foi possível receber o arquivo. Tente novamente.',
              }, 409);
            }
            final anexo = <String, Object?>{
              'id': enviados.length + 1,
              'nomeOriginal': nome,
              'tamanhoBytes': 3,
            };
            enviados.add(anexo);
            return _json(anexo, 201);
          }
          expect(pedido.url.path, '/api/obrigacoes/17/anexos/1');
          return http.Response.bytes(
            [0, 1, 255],
            200,
            headers: {'content-type': 'application/octet-stream'},
          );
        }),
        origem: Uri.parse('http://localhost:8081'),
      );
      addTearDown(cliente.fechar);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DialogoAnexos(
              api: AnexosApi(cliente),
              obrigacaoId: 17,
              titulo: 'Obrigação teste',
              podeEnviar: true,
              selecionar: () async => [
                for (final nome in ['relatório.txt', 'recibo.pdf'])
                  ArquivoSelecionado(
                    nome: nome,
                    tamanho: 3,
                    ler: () async => Uint8List.fromList([0, 1, 255]),
                  ),
              ],
              salvar: (nome, dados) async {
                nomeBaixado = nome;
                dadosBaixados = dados;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Nenhum documento anexado.'), findsOneWidget);
      await tester.tap(find.text('Selecionar arquivos'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Enviar arquivos'));
      await tester.tap(find.text('Enviar arquivos'));
      await tester.pumpAndSettle();
      expect(enviados.length, 1);
      expect(find.byTooltip('Baixar relatório.txt'), findsOneWidget);
      expect(find.text('Menos de 1 KB'), findsNWidgets(2));
      expect(find.byTooltip('Remover relatório.txt da seleção'), findsNothing);
      expect(find.byTooltip('Remover recibo.pdf da seleção'), findsOneWidget);
      expect(
        find.textContaining('Falha ao enviar “recibo.pdf”'),
        findsOneWidget,
      );
      falhar = false;
      await tester.ensureVisible(find.text('Enviar arquivos'));
      await tester.tap(find.text('Enviar arquivos'));
      await tester.pumpAndSettle();
      expect(tentativas, ['relatório.txt', 'recibo.pdf', 'recibo.pdf']);
      expect(find.text('Arquivos para enviar'), findsNothing);
      await tester.ensureVisible(find.text('Atualizar anexos'));
      await tester.tap(find.text('Atualizar anexos'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Baixar recibo.pdf'), findsOneWidget);
      await tester.ensureVisible(find.byTooltip('Baixar relatório.txt'));
      await tester.tap(find.byTooltip('Baixar relatório.txt'));
      await tester.pumpAndSettle();
      expect(nomeBaixado, 'relatório.txt');
      expect(dadosBaixados, [0, 1, 255]);
    },
  );

  testWidgets('gestor consulta e trata download sem permissão', (tester) async {
    var baixou = false;
    final cliente = ApiCliente(
      MockClient((pedido) async {
        expect(pedido.method, 'GET');
        if (pedido.url.path == '/api/obrigacoes/17/anexos') {
          return _json([
            {'id': 1, 'nomeOriginal': 'documento.pdf', 'tamanhoBytes': 1024},
          ]);
        }
        return http.Response('', 403);
      }),
      origem: Uri.parse('http://localhost:8081'),
    );
    addTearDown(cliente.fechar);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DialogoAnexos(
            api: AnexosApi(cliente),
            obrigacaoId: 17,
            titulo: 'Obrigação teste',
            podeEnviar: false,
            salvar: (_, _) async {
              baixou = true;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Selecionar arquivos'), findsNothing);
    expect(find.text('Enviar arquivos'), findsNothing);
    await tester.tap(find.byTooltip('Baixar documento.pdf'));
    await tester.pumpAndSettle();
    expect(baixou, isFalse);
    expect(
      find.text('Você não tem permissão para esta operação.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'seleção cancelada e nomes inválidos permitem selecionar novamente',
    (tester) async {
      var selecoes = 0;
      final cliente = ApiCliente(
        MockClient((pedido) async {
          expect(pedido.method, 'GET');
          return _json([]);
        }),
        origem: Uri.parse('http://localhost:8081'),
      );
      addTearDown(cliente.fechar);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DialogoAnexos(
              api: AnexosApi(cliente),
              obrigacaoId: 17,
              titulo: 'Obrigação teste',
              podeEnviar: true,
              selecionar: () async {
                selecoes++;
                if (selecoes == 1) return [];
                return [
                  ArquivoSelecionado(
                    nome: selecoes == 2 ? 'arquivo😀.pdf' : 'vazio.txt',
                    tamanho: selecoes == 2 ? 1 : 0,
                    ler: () async => Uint8List(0),
                  ),
                ];
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Selecionar arquivos'));
      await tester.pumpAndSettle();
      expect(find.text('Enviar arquivos'), findsNothing);
      await tester.tap(find.text('Selecionar arquivos'));
      await tester.pumpAndSettle();
      expect(find.textContaining('remova os emojis'), findsOneWidget);
      expect(find.text('Enviar arquivos'), findsNothing);
      await tester.tap(find.text('Selecionar arquivos'));
      await tester.pumpAndSettle();
      expect(find.text('O arquivo “vazio.txt” está vazio.'), findsOneWidget);
    },
  );
}
