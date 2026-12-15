import 'dart:convert';

// Mesmas propriedades Unicode de ValidacaoTexto no Java 21.
// Os intervalos evitam diferenças no suporte a propriedades entre Dart e navegadores.
final _emoji = RegExp(
  r'['
  r'\u{a9}\u{ae}\u{203c}\u{2049}\u{20e3}\u{2122}\u{2139}\u{2194}-\u{2199}'
  r'\u{21a9}-\u{21aa}\u{231a}-\u{231b}\u{2328}\u{2388}\u{23cf}\u{23e9}-\u{23f3}'
  r'\u{23f8}-\u{23fa}\u{24c2}\u{25aa}-\u{25ab}\u{25b6}\u{25c0}\u{25fb}-\u{25fe}'
  r'\u{2600}-\u{2605}\u{2607}-\u{2612}\u{2614}-\u{2685}\u{2690}-\u{2705}'
  r'\u{2708}-\u{2712}\u{2714}\u{2716}\u{271d}\u{2721}\u{2728}\u{2733}-\u{2734}'
  r'\u{2744}\u{2747}\u{274c}\u{274e}\u{2753}-\u{2755}\u{2757}\u{2763}-\u{2767}'
  r'\u{2795}-\u{2797}\u{27a1}\u{27b0}\u{27bf}\u{2934}-\u{2935}\u{2b05}-\u{2b07}'
  r'\u{2b1b}-\u{2b1c}\u{2b50}\u{2b55}\u{3030}\u{303d}\u{3297}\u{3299}\u{fe0f}'
  r'\u{1f000}-\u{1f0ff}\u{1f10d}-\u{1f10f}\u{1f12f}\u{1f16c}-\u{1f171}'
  r'\u{1f17e}-\u{1f17f}\u{1f18e}\u{1f191}-\u{1f19a}\u{1f1ad}-\u{1f1ff}'
  r'\u{1f201}-\u{1f20f}\u{1f21a}\u{1f22f}\u{1f232}-\u{1f23a}\u{1f23c}-\u{1f23f}'
  r'\u{1f249}-\u{1f53d}\u{1f546}-\u{1f64f}\u{1f680}-\u{1f6ff}\u{1f774}-\u{1f77f}'
  r'\u{1f7d5}-\u{1f7ff}\u{1f80c}-\u{1f80f}\u{1f848}-\u{1f84f}\u{1f85a}-\u{1f85f}'
  r'\u{1f888}-\u{1f88f}\u{1f8ae}-\u{1f8ff}\u{1f90c}-\u{1f93a}\u{1f93c}-\u{1f945}'
  r'\u{1f947}-\u{1faff}\u{1fc00}-\u{1fffd}'
  r']',
  unicode: true,
);

bool contemEmoji(String texto) => _emoji.hasMatch(texto);

String? validarSenha(String? texto) {
  final senha = texto ?? '';
  if (contemEmoji(senha)) {
    return 'Use uma senha sem emojis.';
  }
  if (senha.runes.length < 12) {
    return 'Use pelo menos 12 caracteres na senha.';
  }
  if (utf8.encode(senha).length > 72) {
    return 'Esta senha é muito longa. Escolha uma senha mais curta.';
  }
  return null;
}
