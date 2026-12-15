import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'sessao/sessao_api.dart';
import 'sessao/tela_login.dart';
import 'sessao/tela_sessao.dart';

void main() {
  runApp(ObrigacoesApp(api: SessaoApi(http.Client())));
}

class ObrigacoesApp extends StatefulWidget {
  const ObrigacoesApp({required this.api, super.key});

  final SessaoApi api;

  @override
  State<ObrigacoesApp> createState() => _ObrigacoesAppState();
}

class _ObrigacoesAppState extends State<ObrigacoesApp> {
  Sessao? _sessao;
  bool _restaurando = true;
  bool _ocupado = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _restaurar();
  }

  @override
  void dispose() {
    widget.api.fechar();
    super.dispose();
  }

  Future<void> _restaurar() async {
    try {
      final sessao = await widget.api.consultar();
      if (mounted) setState(() => _sessao = sessao);
    } on SessaoException catch (erro) {
      if (mounted) setState(() => _erro = erro.mensagem);
    } finally {
      if (mounted) setState(() => _restaurando = false);
    }
  }

  Future<void> _entrar(String login, String senha) async {
    if (_ocupado) return;
    _iniciarOperacao();
    try {
      final sessao = await widget.api.entrar(login, senha);
      if (!mounted) return;
      TextInput.finishAutofillContext(shouldSave: true);
      setState(() => _sessao = sessao);
    } on SessaoException catch (erro) {
      if (mounted) setState(() => _erro = erro.mensagem);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _sair() async {
    if (_ocupado) return;
    _iniciarOperacao();
    try {
      await widget.api.sair();
      if (mounted) setState(() => _sessao = null);
    } on SessaoException catch (erro) {
      if (mounted) setState(() => _erro = erro.mensagem);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  void _iniciarSessao(Sessao sessao) {
    setState(() {
      _sessao = sessao;
      _erro = null;
    });
  }

  void _iniciarOperacao() {
    setState(() {
      _erro = null;
      _ocupado = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final sessao = _sessao;
    const fundo = Color(0xFFF5F5ED);
    final cores = ColorScheme.fromSeed(
      seedColor: const Color(0xFF254E3F),
      primary: const Color(0xFF254E3F),
      surface: const Color(0xFFFFFEF8),
      onSurface: const Color(0xFF172D25),
      brightness: Brightness.light,
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Gerenciamento de Obrigações',
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: cores,
        scaffoldBackgroundColor: fundo,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ),
      home: _restaurando
          ? const Scaffold(
              body: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Verificando sessão',
                ),
              ),
            )
          : sessao != null
          ? TelaSessao(
              api: widget.api,
              sessao: sessao,
              ocupado: _ocupado,
              erro: _erro,
              aoSair: _sair,
              aoAtualizar: _restaurar,
              aoResgatar: _iniciarSessao,
            )
          : TelaLogin(
              api: widget.api,
              ocupado: _ocupado,
              erro: _erro,
              aoEntrar: _entrar,
              aoCadastrar: _iniciarSessao,
            ),
    );
  }
}
