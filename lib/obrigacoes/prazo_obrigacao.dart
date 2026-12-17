import 'obrigacoes_api.dart';

enum PrazoObrigacao {
  vencida('Vencida'),
  venceHoje('Vence hoje'),
  venceEmBreve('Vence em breve');

  const PrazoObrigacao(this.rotulo);
  final String rotulo;
}

DateTime _dataCalendario(DateTime data) =>
    DateTime(data.year, data.month, data.day);

PrazoObrigacao? classificarPrazo(
  Obrigacao obrigacao, {
  required DateTime hoje,
}) {
  final vencimento = obrigacao.dataVencimento;
  if (vencimento == null || obrigacao.status == StatusObrigacao.concluida) {
    return null;
  }
  final data = _dataCalendario(vencimento);
  final referencia = _dataCalendario(hoje);
  if (data.isBefore(referencia)) return PrazoObrigacao.vencida;
  if (data == referencia) return PrazoObrigacao.venceHoje;
  final limite = DateTime(hoje.year, hoje.month, hoje.day + 3);
  return data.isAfter(limite) ? null : PrazoObrigacao.venceEmBreve;
}

List<Obrigacao> ordenarObrigacoes(Iterable<Obrigacao> obrigacoes) {
  int grupo(Obrigacao obrigacao) =>
      obrigacao.status == StatusObrigacao.concluida
      ? 2
      : obrigacao.dataVencimento == null
      ? 1
      : 0;
  return obrigacoes.toList()..sort((a, b) {
    final prioridade = grupo(a).compareTo(grupo(b));
    if (prioridade != 0) return prioridade;
    if (grupo(a) == 0) {
      final datas = _dataCalendario(a.dataVencimento!)
          .compareTo(_dataCalendario(b.dataVencimento!));
      if (datas != 0) return datas;
    }
    return a.id.compareTo(b.id);
  });
}

String formatarVencimento(DateTime data) =>
    '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year.toString().padLeft(4, '0')}';
