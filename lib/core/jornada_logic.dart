import '../data/guia.dart';

/// Regras de horário da jornada de 12 h do líder de pátio.
///
/// Funções puras (recebem o "agora") para ficarem fáceis de testar.

/// Período sugerido pela hora atual.
///
/// O líder chega 20 min antes (07:40 / 19:40), então das 07:00 às 18:59
/// sugere o diurno e no resto do tempo o noturno.
/// Ex.: às 19:52 já sugere o noturno (como na tela 01 do protótipo).
Periodo periodoSugerido(DateTime agora) {
  final h = agora.hour;
  return (h >= 7 && h < 19) ? Periodo.dia : Periodo.noite;
}

/// Data e hora de início da jornada.
///
/// - Diurno: hoje às 08:00.
/// - Noturno: hoje às 20:00; mas se ainda for madrugada/manhã (antes do
///   meio-dia), a jornada começou ontem às 20:00.
DateTime inicioDaJornada(Periodo periodo, DateTime agora) {
  final hoje = DateTime(agora.year, agora.month, agora.day);
  if (periodo == Periodo.dia) {
    return hoje.add(const Duration(hours: 8));
  }
  final base = agora.hour < 12 ? hoje.subtract(const Duration(days: 1)) : hoje;
  return DateTime(base.year, base.month, base.day, 20);
}

/// A jornada dura 12 h.
DateTime fimDaJornada(DateTime inicio) => inicio.add(const Duration(hours: 12));

/// Data que vai no relatório: sempre o dia em que a jornada começou,
/// mesmo se o relatório for gerado depois da meia-noite.
DateTime dataDoRelatorio(DateTime inicioJornada) =>
    DateTime(inicioJornada.year, inicioJornada.month, inicioJornada.day);
