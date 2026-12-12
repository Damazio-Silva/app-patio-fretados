import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:patio_sp06/core/hora.dart';
import 'package:patio_sp06/core/turno_logic.dart';
import 'package:patio_sp06/data/guia.dart';

void main() {
  late Guia guia;
  final noite = DateTime(2026, 11, 17, 20); // jornada noturna 17/11
  final fimNoite = DateTime(2026, 11, 18, 8);
  final dia = DateTime(2026, 11, 17, 8); // jornada diurna 17/11
  final fimDia = DateTime(2026, 11, 17, 20);

  setUpAll(() {
    guia = Guia.fromJsonString(
        File('assets/data/guia_sp06.json').readAsStringSync());
  });

  StatusTurno status(String t, DateTime agora) => statusDoTurno(
        guia: guia,
        turno: guia.turno(t),
        periodo: Periodo.noite,
        inicioJornada: noite,
        fimJornada: fimNoite,
        agora: agora,
      );

  group('naJornada', () {
    test('21:10 na jornada noturna é no mesmo dia', () {
      expect(naJornada(Hora.parse('21:10'), noite),
          DateTime(2026, 11, 17, 21, 10));
    });
    test('02:40 na jornada noturna já é no dia seguinte', () {
      expect(naJornada(Hora.parse('02:40'), noite),
          DateTime(2026, 11, 18, 2, 40));
    });
  });

  group('cada turno usa as próprias linhas (lista que o líder mandou)', () {
    test('T1 = 7692…, T2 = 7687…, T3 = 7688…, T4 = 4798…, T5 = 4825…', () {
      final primeiras = {
        for (final t in ['T1', 'T2', 'T3', 'T4', 'T5'])
          t: guia.janelaDoTurno(t).vagas.first.linha,
      };
      expect(primeiras, {
        'T1': '7692',
        'T2': '7687',
        'T3': '7688',
        'T4': '4798',
        'T5': '4825',
      });
    });
    test('quantidade de linhas: T1 38, T2 35, T3 31, T4 15, T5 11', () {
      expect(
        [for (final t in ['T1', 'T2', 'T3', 'T4', 'T5']) guia.janelaDoTurno(t).vagas.length],
        [38, 35, 31, 15, 11],
      );
    });
  });

  group('em qual jornada cada turno chega', () {
    bool chegaNoite(String t) => chegadaNaJornada(guia.turno(t), noite, fimNoite);
    bool chegaDia(String t) => chegadaNaJornada(guia.turno(t), dia, fimDia);

    test('à noite chegam T3 (21:10) e T1 (05:37)', () {
      expect(['T1', 'T2', 'T3', 'T4', 'T5'].where(chegaNoite), ['T1', 'T3']);
    });
    test('de dia chegam T2 (13:22), T4 (08:20) e T5 (17:36)', () {
      expect(['T1', 'T2', 'T3', 'T4', 'T5'].where(chegaDia), ['T2', 'T4', 'T5']);
    });
  });

  group('atraso na chegada', () {
    test('T4 às 08:40 está no horário (limite 08:45)', () {
      expect(minutosDeAtraso(guia.turno('T4'), dia, DateTime(2026, 11, 17, 8, 40)), 0);
    });
    test('T4 às 08:52 chegou 7 min atrasada', () {
      expect(minutosDeAtraso(guia.turno('T4'), dia, DateTime(2026, 11, 17, 8, 52)), 7);
    });
    test('T3 às 21:45 chegou 7 min atrasada (limite 21:38)', () {
      expect(minutosDeAtraso(guia.turno('T3'), noite, DateTime(2026, 11, 17, 21, 45)), 7);
    });
    test('T1 às 05:50 está no horário (limite 05:53)', () {
      expect(minutosDeAtraso(guia.turno('T1'), noite, DateTime(2026, 11, 18, 5, 50)), 0);
    });
  });

  group('status na tela "Qual turno?"', () {
    test('20:22: T3 chega em 48 min, com as 31 linhas dele', () {
      expect(status('T3', DateTime(2026, 11, 17, 20, 22)).resumo,
          '31 linhas · chega em 48 min');
    });
    test('21:20: chegada do T3 acontecendo (AGORA)', () {
      final s = status('T3', DateTime(2026, 11, 17, 21, 20));
      expect(s.tipo, TipoStatus.agora);
      expect(s.texto, 'chegada até 21:38');
    });
    test('03:00: saída do T5 acontecendo (AGORA)', () {
      final s = status('T5', DateTime(2026, 11, 18, 3));
      expect(s.tipo, TipoStatus.agora);
      expect(s.resumo, '11 linhas · saída às 03:50');
    });
    test('20:22: T2 está no pátio', () {
      expect(status('T2', DateTime(2026, 11, 17, 20, 22)).tipo,
          TipoStatus.noPatio);
    });
  });
}
