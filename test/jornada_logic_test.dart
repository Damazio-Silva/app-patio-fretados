import 'package:flutter_test/flutter_test.dart';
import 'package:patio_sp06/core/hora.dart';
import 'package:patio_sp06/core/jornada_logic.dart';
import 'package:patio_sp06/data/guia.dart';

void main() {
  group('periodoSugerido', () {
    test('19:52 já sugere o noturno (tela 01)', () {
      expect(periodoSugerido(DateTime(2026, 11, 17, 19, 52)), Periodo.noite);
    });
    test('07:40 sugere o diurno', () {
      expect(periodoSugerido(DateTime(2026, 11, 17, 7, 40)), Periodo.dia);
    });
    test('03:00 sugere o noturno', () {
      expect(periodoSugerido(DateTime(2026, 11, 17, 3)), Periodo.noite);
    });
  });

  group('inicioDaJornada', () {
    test('noturno começado às 19:52 vale para hoje às 20:00', () {
      expect(inicioDaJornada(Periodo.noite, DateTime(2026, 11, 17, 19, 52)),
          DateTime(2026, 11, 17, 20));
    });
    test('noturno aberto às 02:47 começou ontem às 20:00', () {
      expect(inicioDaJornada(Periodo.noite, DateTime(2026, 11, 18, 2, 47)),
          DateTime(2026, 11, 17, 20));
    });
    test('diurno começa hoje às 08:00', () {
      expect(inicioDaJornada(Periodo.dia, DateTime(2026, 11, 17, 7, 40)),
          DateTime(2026, 11, 17, 8));
    });
    test('virada de mês: noturno aberto em 01/12 01:00 começou em 30/11', () {
      expect(inicioDaJornada(Periodo.noite, DateTime(2026, 12, 1, 1)),
          DateTime(2026, 11, 30, 20));
    });
  });

  test('jornada noturna termina às 08:00 do dia seguinte', () {
    expect(fimDaJornada(DateTime(2026, 11, 17, 20)), DateTime(2026, 11, 18, 8));
  });

  test('relatório gerado às 07:05 sai com a data de início da jornada', () {
    final inicio = inicioDaJornada(Periodo.noite, DateTime(2026, 11, 18, 7, 5));
    expect(formatarData(dataDoRelatorio(inicio)), '17/11/2026');
  });

  group('Hora', () {
    test('lê e escreve "05:07"', () {
      expect(Hora.parse('05:07').toString(), '05:07');
    });
    test('rejeita hora inválida', () {
      expect(() => Hora.parse('25:00'), throwsFormatException);
      expect(() => Hora.parse('abc'), throwsFormatException);
    });
  });
}
