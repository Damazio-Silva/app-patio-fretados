import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:patio_sp06/data/guia.dart';

void main() {
  late Guia guia;

  setUpAll(() {
    guia = Guia.fromJsonString(
        File('assets/data/guia_sp06.json').readAsStringSync());
  });

  test('tem as 5 janelas do guia com a quantidade certa de linhas', () {
    final contagem = {for (final j in guia.janelas) j.id: j.vagas.length};
    expect(contagem, {
      'dia_1230': 38,
      'dia_1700': 15,
      'noite_2245': 35,
      'noite_0240': 11,
      'noite_0500': 31,
    });
  });

  test('vagas de cada janela são 1, 2, 3... sem buracos nem repetição', () {
    for (final j in guia.janelas) {
      final vagas = j.vagas.map((v) => v.vaga).toList();
      expect(vagas, List.generate(vagas.length, (i) => i + 1), reason: j.id);
      expect(vagas.last, lessThanOrEqualTo(guia.totalVagas));
    }
  });

  test('nenhuma linha se repete dentro da mesma janela', () {
    for (final j in guia.janelas) {
      final linhas = j.vagas.map((v) => v.linha).toList();
      expect(linhas.toSet().length, linhas.length, reason: j.id);
    }
  });

  test('grupos por transportadora batem com a tabela do guia (janela 02:40)',
      () {
    final j = guia.janelas.firstWhere((j) => j.id == 'noite_0240');
    expect(
      j.grupos.map((g) => '${g.nome} ${g.faixaVagas}').toList(),
      ['Piccolotur 1–5', 'Gatti 6–7', 'Ipojucatur/Pavão 8–9', 'Tamboré 10–11'],
    );
  });

  test('Gatti (aprendiz) vira um grupo separado', () {
    final j = guia.janelas.firstWhere((j) => j.id == 'dia_1230');
    final nomes = j.grupos.map((g) => '${g.nome} ${g.faixaVagas}').toList();
    expect(nomes, contains('Gatti (aprendiz) 14–15'));
    expect(nomes, contains('Gatti 16–28'));
    final gatti = j.grupos.firstWhere((g) => g.nome == 'Gatti');
    expect(gatti.horariosSaida, '16:23 · 16:28');
  });

  test('limite de chegada (atraso): fim da faixa do guia; T4 até 08:45', () {
    expect({for (final t in guia.turnos) t.id: '${t.chegada.limite}'}, {
      'T1': '05:53',
      'T2': '13:45',
      'T3': '21:38',
      'T4': '08:45',
      'T5': '18:00',
    });
  });
}
