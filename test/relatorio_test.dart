import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:patio_sp06/data/guia.dart';
import 'package:patio_sp06/features/chegada/chegadas_controller.dart';
import 'package:patio_sp06/features/ocorrencias/ocorrencias_controller.dart';
import 'package:patio_sp06/features/patio/patio_controller.dart';
import 'package:patio_sp06/features/relatorio/relatorio.dart';

void main() {
  late Guia guia;

  setUpAll(() {
    guia = Guia.fromJsonString(
        File('assets/data/guia_sp06.json').readAsStringSync());
  });

  String gerar({
    Map<String, RegistroChegada> chegadas = const {},
    EstadoPatio patio = const EstadoPatio(),
    List<Ocorrencia> ocorrencias = const [],
    TempoAntesAbertura? tempo = TempoAntesAbertura.quarentaUmaHora,
  }) =>
      gerarRelatorio(
        guia: guia,
        lider: 'Jaciane',
        periodo: Periodo.noite,
        dataRelatorio: DateTime(2026, 11, 16),
        chegadas: chegadas,
        patio: patio,
        ocorrencias: ocorrencias,
        tempoAntes: tempo,
      );

  test('jornada sem ocorrências sai igual ao modelo do WhatsApp', () {
    expect(
      gerar(),
      '_RELATÓRIO DE FINAL DE TURNO - PÁTIO_\n'
      '\n'
      '_Data:_ 16/11/2026\n'
      '_Local:_ SP06\n'
      '_Turno:_ Noite\n'
      '_Líder de Pátio:_ Jaciane\n'
      '\n'
      '_1. Caminhões desrespeitando indicações para sair?_\n'
      'Não. Todos respeitaram as indicações de saída.\n'
      '\n'
      '_2. Ônibus entrando ou saindo em alta velocidade?_\n'
      'Não. Nenhuma ocorrência de alta velocidade.\n'
      '\n'
      '_3. Quanto tempo antes da abertura os passageiros estão saindo?_\n'
      'Passageiros saindo em média de 40 minutos a 1 hora antes da abertura das portas.\n'
      '\n'
      '_4. QUASE acidentes de quais transportadores? (prefixo / motorista)_\n'
      'Sem quase acidentes. Nenhuma ocorrência.\n'
      '\n'
      '_5. QUASE acidentes de passageiros? Motoristas reclamando de passageiros?_\n'
      'Sem quase acidentes de passageiros e sem reclamações de motoristas.\n'
      '\n'
      '_6. Atrasos na chegada dos veículos? (transportador / linha / prefixo)_\n'
      'Sem atrasos na chegada dos veículos. Nenhuma ocorrência.',
    );
  });

  test('caminhão vira "Sim." no item 1 (igual ao protótipo)', () {
    final texto = gerar(ocorrencias: [
      Ocorrencia(
        id: '1',
        tipo: TipoOcorrencia.caminhao,
        hora: DateTime(2026, 11, 17, 1, 12),
        descricao: 'Caminhão entrou no pátio, saiu após o pedido',
      ),
    ]);
    expect(texto,
        contains('Sim. 01:12 — Caminhão entrou no pátio, saiu após o pedido.'));
  });

  test('quase acidente traz transportadora / prefixo / motorista', () {
    final texto = gerar(ocorrencias: [
      Ocorrencia(
        id: '1',
        tipo: TipoOcorrencia.quaseAcidenteTransportador,
        hora: DateTime(2026, 11, 17, 23, 58),
        transportadora: 'Gatti',
        prefixo: '21450',
        motorista: 'João',
        descricao: 'Ré sem sinal do preposto',
      ),
    ]);
    expect(
        texto,
        contains('Sim. 23:58 — Gatti / prefixo 21450 / motorista João / '
            'Ré sem sinal do preposto.'));
  });

  test('item 6 junta atrasos e linhas que não vieram, em ordem de hora', () {
    final atrasada = RegistroChegada(
      turno: 'T3',
      linha: '7688',
      hora: DateTime(2026, 11, 16, 21, 45),
      atrasoMin: 7,
      motivo: 'Trânsito',
      prefixo: '1234',
    );
    final noHorario = RegistroChegada(
      turno: 'T3',
      linha: '7790',
      hora: DateTime(2026, 11, 16, 21, 20),
      atrasoMin: 0,
    );
    final naoVeio = RegistroChegada(
      turno: 'T3',
      linha: '9949',
      hora: DateTime(2026, 11, 16, 22),
      atrasoMin: 0,
      naoVeio: true,
    );
    final patio = EstadoPatio(finalizadas: {
      'noite_0240': Finalizacao(
        turno: 'T5',
        hora: DateTime(2026, 11, 17, 3, 52),
        sairam: const ['4825'],
        naoVieram: const ['8590'],
        registrarOcorrencia: true,
      ),
    });
    final texto = gerar(
      chegadas: {
        atrasada.chave: atrasada,
        noHorario.chave: noHorario,
        naoVeio.chave: naoVeio,
      },
      patio: patio,
    );
    expect(
      texto,
      endsWith('_6. Atrasos na chegada dos veículos? (transportador / linha / prefixo)_\n'
          'Sim.\n'
          '- Exclusiva / linha 7688 / prefixo 1234 — chegou 21:45, 7 min de atraso (Trânsito).\n'
          '- Exclusiva / linha 9949 — não veio na chegada do T3.\n'
          '- Piccolotur / linha 8590 — não veio (saída 03:50).'),
    );
  });

  test('linha que não veio fica fora se o líder desmarcou a ocorrência', () {
    final patio = EstadoPatio(finalizadas: {
      'noite_0240': Finalizacao(
        turno: 'T5',
        hora: DateTime(2026, 11, 17, 3, 52),
        sairam: const [],
        naoVieram: const ['8590'],
        registrarOcorrencia: false,
      ),
    });
    expect(gerar(patio: patio),
        contains('Sem atrasos na chegada dos veículos.'));
  });

  test('ocorrência "Outro" vai para Observações; internas não entram', () {
    final texto = gerar(ocorrencias: [
      Ocorrencia(
          id: '1',
          tipo: TipoOcorrencia.outro,
          hora: DateTime(2026, 11, 17, 2),
          descricao: 'Iluminação do pátio apagada'),
      Ocorrencia(
          id: '2',
          tipo: TipoOcorrencia.passageiroPassouMal,
          hora: DateTime(2026, 11, 17, 4),
          descricao: 'Levado ao ambulatório'),
    ]);
    expect(texto,
        endsWith('_Observações:_\n- 02:00 — Iluminação do pátio apagada'));
    expect(texto, isNot(contains('ambulatório')));
  });

  test('sem resposta da pergunta 3, o texto pede para escolher', () {
    expect(gerar(tempo: null), contains('(escolha a resposta no app)'));
  });
}
