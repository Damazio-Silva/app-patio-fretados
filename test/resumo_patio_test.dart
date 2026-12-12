import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:patio_sp06/data/guia.dart';
import 'package:patio_sp06/features/patio/patio_controller.dart';
import 'package:patio_sp06/features/patio/resumo_patio.dart';
import 'package:patio_sp06/features/patio/vaga_picker.dart';

void main() {
  late Janela t5;
  late Janela t2;

  setUpAll(() {
    final guia = Guia.fromJsonString(
        File('assets/data/guia_sp06.json').readAsStringSync());
    t5 = guia.janelaDoTurno('T5');
    t2 = guia.janelaDoTurno('T2');
  });

  EstadoPatio comVagas(Janela j, Map<String, int> vagas) => EstadoPatio(
        posicoes: {
          for (final MapEntry(key: linha, value: vaga) in vagas.entries)
            chavePatio(j.id, linha):
                Posicao(vaga: vaga, hora: DateTime(2026, 11, 18, 3)),
        },
      );

  test('só entra no pátio a linha com vaga conferida', () {
    final r = resumoDoPatio(t5, comVagas(t5, {'4825': 1}));
    expect(r.noPatio.single.linha.linha, '4825');
    expect(r.naoChegaram.length, 10);
  });

  test('qualquer vaga da faixa da empresa está certa (Piccolotur 1–5)', () {
    final r = resumoDoPatio(t5, comVagas(t5, {'4825': 4}));
    expect(r.itemDa('4825')!.foraDaVaga, isFalse);
  });

  test('vaga de outra empresa fica marcada (Piccolotur na 6 = Gatti)', () {
    final item = resumoDoPatio(t5, comVagas(t5, {'5618': 6})).itemDa('5618')!;
    expect(item.foraDaVaga, isTrue);
    expect(item.donoDaVaga!.nome, 'Gatti');
  });

  group('aviso da grade de vagas', () {
    VagaLinha linha() => t2.vagas.first; // 7687 · Exclusiva 1–3

    test('vaga da própria empresa: sem aviso', () {
      expect(
          avisoDaVaga(janela: t2, linha: linha(), vaga: 3, ocupadas: const {}),
          isNull);
    });
    test('vaga de outra empresa: avisa de quem é', () {
      expect(
          avisoDaVaga(janela: t2, linha: linha(), vaga: 5, ocupadas: const {}),
          'A vaga 5 é da Gold. As vagas da Exclusiva são 1–3.');
    });
    test('vaga sem dono nesta saída', () {
      expect(
          avisoDaVaga(janela: t2, linha: linha(), vaga: 40, ocupadas: const {}),
          'A vaga 40 não é de nenhuma empresa nesta saída. '
          'As vagas da Exclusiva são 1–3.');
    });
    test('vaga ocupada por outra linha', () {
      expect(
          avisoDaVaga(
              janela: t2, linha: linha(), vaga: 2, ocupadas: const {2: '7693'}),
          'A vaga 2 já está com a linha 7693.');
    });
  });

  test('separar por empresa segue a ordem do guia e pula empresa vazia', () {
    final linhas = [t5.vagas[9], t5.vagas[0], t5.vagas[1]]; // Tamboré, Picc, Picc
    final grupos = t5.separarPorGrupo(linhas, (l) => l.linha);
    expect(grupos.map((g) => '${g.$1.nome}:${g.$2.length}').toList(),
        ['Piccolotur:2', 'Tamboré:1']);
  });

  test('depois de finalizar, o pátio daquela janela fica zerado', () {
    final patio = EstadoPatio(
      posicoes: comVagas(t5, {'4825': 1}).posicoes,
      finalizadas: {
        t5.id: Finalizacao(
          turno: 'T5',
          hora: DateTime(2026, 11, 18, 3, 52),
          sairam: const ['4825'],
          naoVieram: const ['8590'],
          registrarOcorrencia: true,
        ),
      },
    );
    final r = resumoDoPatio(t5, patio);
    expect(r.noPatio, isEmpty);
    expect(r.sairam, 1);
  });

  test('aviso agrupa por empresa, com a bolinha da cor (modelo 3)', () {
    final faltam = t5.vagas
        .where((v) => ['5684', '8590', '6404'].contains(v.linha))
        .toList();
    expect(
      textoAviso(janela: t5, naoChegaram: faltam),
      '⚠️ *Pátio SP06 · Saída T5 03:50*\n'
      'Estas linhas ainda não chegaram ao pátio:\n'
      '\n'
      '🟣 *Piccolotur*\n'
      '5684 Jardim Maria Beatriz/Carapicuíba\n'
      '8590 Vila Aurora/Itapevi\n'
      '\n'
      '🟠 *Gatti*\n'
      '6404 Jardim Maria Rita/Carapicuíba',
    );
  });
}
