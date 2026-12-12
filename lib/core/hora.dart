/// Horário do dia sem data ("HH:mm"), como aparece no guia do pátio.
///
/// O guia só traz horas; a data real vem da jornada (ver `jornada_logic.dart`).
class Hora implements Comparable<Hora> {
  const Hora(this.hora, this.minuto)
      : assert(hora >= 0 && hora < 24),
        assert(minuto >= 0 && minuto < 60);

  final int hora;
  final int minuto;

  /// Lê "05:37". Lança [FormatException] se o texto for inválido.
  factory Hora.parse(String texto) {
    final partes = texto.trim().split(':');
    if (partes.length != 2) throw FormatException('Hora inválida: $texto');
    final h = int.parse(partes[0]);
    final m = int.parse(partes[1]);
    if (h < 0 || h > 23 || m < 0 || m > 59) {
      throw FormatException('Hora inválida: $texto');
    }
    return Hora(h, m);
  }

  factory Hora.de(DateTime dt) => Hora(dt.hour, dt.minute);

  int get emMinutos => hora * 60 + minuto;

  /// Este horário no dia de [dia] (ignora a hora de [dia]).
  DateTime noDia(DateTime dia) =>
      DateTime(dia.year, dia.month, dia.day, hora, minuto);

  @override
  int compareTo(Hora outra) => emMinutos.compareTo(outra.emMinutos);

  @override
  bool operator ==(Object other) =>
      other is Hora && other.hora == hora && other.minuto == minuto;

  @override
  int get hashCode => emMinutos;

  @override
  String toString() =>
      '${hora.toString().padLeft(2, '0')}:${minuto.toString().padLeft(2, '0')}';
}

/// Formata um [DateTime] como "HH:mm".
String formatarHora(DateTime dt) => Hora.de(dt).toString();

/// "7 min", "1h", "1h 05 min".
String formatarDuracao(int minutos) {
  if (minutos < 60) return '$minutos min';
  final h = minutos ~/ 60;
  final m = minutos % 60;
  return m == 0 ? '${h}h' : '${h}h ${m.toString().padLeft(2, '0')} min';
}

/// Formata um [DateTime] como "dd/MM/yyyy".
String formatarData(DateTime dt) =>
    '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
