import '../data/guia.dart';
import 'hora.dart';

/// Regras de horário dos turnos (T1–T5) e das janelas dentro de uma jornada.
///
/// O guia só tem horas ("02:40"). Para virar data e hora de verdade, cada
/// horário é colocado dentro da jornada: o noturno começa às 20:00, então
/// "21:10" é no mesmo dia e "02:40" já é no dia seguinte.

/// Coloca [hora] dentro da jornada que começou em [inicioJornada].
///
/// Resultado fica entre 4 h antes do início e 20 h depois
/// (dá margem para coisas que acontecem um pouco antes da jornada).
DateTime naJornada(Hora hora, DateTime inicioJornada) {
  var t = hora.noDia(inicioJornada);
  if (t.isBefore(inicioJornada.subtract(const Duration(hours: 4)))) {
    t = t.add(const Duration(days: 1));
  }
  return t;
}

/// A chegada do [turno] acontece dentro desta jornada?
/// Ex.: à noite chegam o T3 (21:10) e o T1 (05:37); de dia, T4, T2 e T5.
bool chegadaNaJornada(Turno turno, DateTime inicioJornada, DateTime fimJornada) {
  final chega = naJornada(turno.chegada.inicio, inicioJornada);
  return !chega.isBefore(inicioJornada.subtract(const Duration(hours: 1))) &&
      chega.isBefore(fimJornada);
}

/// Janela de saída do [turno], se ela for neste período.
Janela? saidaNaJornada(Guia guia, Periodo periodo, String turno) {
  final j = guia.janelaDoTurno(turno);
  return j.periodo == periodo ? j : null;
}

/// Começo e fim do pátio aberto de uma janela.
({DateTime inicio, DateTime fim}) periodoAtivo(
    Janela janela, DateTime inicioJornada) {
  final inicio = naJornada(janela.inicio, inicioJornada);
  var fim = naJornada(janela.fim, inicioJornada);
  if (fim.isBefore(inicio)) fim = fim.add(const Duration(days: 1));
  return (inicio: inicio, fim: fim);
}

bool janelaAtiva(Janela janela, DateTime inicioJornada, DateTime agora) {
  final p = periodoAtivo(janela, inicioJornada);
  return !agora.isBefore(p.inicio) && agora.isBefore(p.fim);
}

/// Horário-limite de chegada do turno (depois dele é atraso).
DateTime limiteDeChegada(Turno turno, DateTime inicioJornada) =>
    naJornada(turno.chegada.limite, inicioJornada);

/// Minutos de atraso (0 se chegou até o limite).
int minutosDeAtraso(Turno turno, DateTime inicioJornada, DateTime chegou) {
  final atraso =
      chegou.difference(limiteDeChegada(turno, inicioJornada)).inMinutes;
  return atraso > 0 ? atraso : 0;
}

enum TipoStatus { agora, noPatio, chega, encerrado }

class StatusTurno {
  const StatusTurno(this.tipo, this.texto, {required this.linhas});

  final TipoStatus tipo;
  final String texto;

  /// Quantidade de linhas do turno.
  final int linhas;

  /// "15 linhas · chegada até 08:45".
  String get resumo => '$linhas linhas · $texto';
}

/// Situação do turno agora, como na tela 03 ("Qual turno?").
///
/// Ordem: chegada ou saída acontecendo agora → turno trabalhando →
/// vai chegar nesta jornada → encerrado.
StatusTurno statusDoTurno({
  required Guia guia,
  required Turno turno,
  required Periodo periodo,
  required DateTime inicioJornada,
  required DateTime fimJornada,
  required DateTime agora,
}) {
  final linhas = guia.janelaDoTurno(turno.id).vagas.length;

  if (chegadaNaJornada(turno, inicioJornada, fimJornada)) {
    final chega = naJornada(turno.chegada.inicio, inicioJornada);
    final limite = limiteDeChegada(turno, inicioJornada);
    if (!agora.isBefore(chega.subtract(const Duration(minutes: 30))) &&
        agora.isBefore(limite.add(const Duration(minutes: 30)))) {
      return StatusTurno(
          TipoStatus.agora, 'chegada até ${formatarHora(limite)}',
          linhas: linhas);
    }
  }

  final saida = saidaNaJornada(guia, periodo, turno.id);
  if (saida != null && janelaAtiva(saida, inicioJornada, agora)) {
    return StatusTurno(
        TipoStatus.agora, 'saída às ${saida.saidaPrincipal.inicio}',
        linhas: linhas);
  }

  // Turno trabalhando agora? Pega o último início antes de agora.
  var inicio = turno.inicio.noDia(agora);
  if (inicio.isAfter(agora)) inicio = inicio.subtract(const Duration(days: 1));
  final duracao = (turno.fim.emMinutos - turno.inicio.emMinutos) % (24 * 60);
  if (agora.isBefore(inicio.add(Duration(minutes: duracao)))) {
    return StatusTurno(TipoStatus.noPatio, 'no pátio', linhas: linhas);
  }

  final chega = naJornada(turno.inicio, inicioJornada);
  if (chega.isAfter(agora) && !chega.isAfter(fimJornada)) {
    final min = chega.difference(agora).inMinutes;
    final texto =
        min <= 90 ? 'chega em $min min' : 'chega às ${formatarHora(chega)}';
    return StatusTurno(TipoStatus.chega, texto, linhas: linhas);
  }

  return StatusTurno(TipoStatus.encerrado, 'encerrado', linhas: linhas);
}
