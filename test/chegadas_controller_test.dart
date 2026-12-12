import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patio_sp06/data/guia.dart';
import 'package:patio_sp06/features/chegada/chegadas_controller.dart';
import 'package:patio_sp06/features/jornada/jornada_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Guia guia;

  setUpAll(() {
    guia = Guia.fromJsonString(
        File('assets/data/guia_sp06.json').readAsStringSync());
  });

  Future<ProviderContainer> criar() async {
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [
      prefsProvider.overrideWithValue(prefs),
      relogioProvider.overrideWithValue(() => DateTime(2026, 11, 17, 19, 52)),
    ]);
    addTearDown(c.dispose);
    return c;
  }

  // Jornada noturna de 17/11 (aberta às 19:52). T3 chega 21:10, limite 21:38.
  Future<ProviderContainer> comJornada() async {
    SharedPreferences.setMockInitialValues({});
    final c = await criar();
    await c
        .read(jornadaProvider.notifier)
        .iniciar(lider: 'Teste', periodo: Periodo.noite);
    return c;
  }

  test('chegada até o limite não gera registro (todas contam no horário)',
      () async {
    final c = await comJornada();
    final t3 = guia.turno('T3');
    final r = await c.read(chegadasProvider.notifier).registrarAtraso(
        turno: t3,
        linha: guia.janelaDoTurno('T3').vagas.first,
        hora: DateTime(2026, 11, 17, 21, 30));
    expect(r, isNull);
    expect(c.read(chegadasProvider), isEmpty);
  });

  test('chegada atrasada fica salva e volta depois de reabrir o app', () async {
    final c1 = await comJornada();
    final t3 = guia.turno('T3');
    final linha = guia.janelaDoTurno('T3').vagas.first; // 7688
    final r = (await c1.read(chegadasProvider.notifier).registrarAtraso(
        turno: t3, linha: linha, hora: DateTime(2026, 11, 17, 21, 45)))!;
    expect(r.atrasoMin, 7);
    expect(r.chave, 'T3|7688');
    await c1
        .read(chegadasProvider.notifier)
        .salvarMotivo(r.chave, motivo: 'Trânsito', prefixo: '1234');

    // "Reabre o app": novo container lendo o mesmo SharedPreferences.
    final c2 = await criar();
    final salvo = c2.read(chegadasProvider)[r.chave]!;
    expect(salvo.motivo, 'Trânsito');
    expect(salvo.prefixo, '1234');
    expect(salvo.atrasoMin, 7);
  });

  test('não veio, voltar para no horário e encerrar a jornada', () async {
    final c = await comJornada();
    final t3 = guia.turno('T3');
    final linhas = guia.janelaDoTurno('T3').vagas;
    final notifier = c.read(chegadasProvider.notifier);

    await notifier.marcarNaoVeio(
        turno: t3, linha: linhas[0], hora: DateTime(2026, 11, 17, 21, 50));
    await notifier.registrarAtraso(
        turno: t3, linha: linhas[1], hora: DateTime(2026, 11, 17, 21, 50));
    expect(c.read(chegadasProvider)['T3|${linhas[0].linha}']!.naoVeio, isTrue);

    await notifier.desfazer('T3|${linhas[0].linha}');
    expect(c.read(chegadasProvider).length, 1);

    await c.read(jornadaProvider.notifier).encerrar();
    expect(c.read(chegadasProvider), isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(kChegadas), isNull);
    expect(prefs.getString('lider_nome'), 'Teste'); // nome continua salvo
  });
}
