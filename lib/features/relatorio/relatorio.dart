import '../../core/hora.dart';
import '../../data/guia.dart';
import '../chegada/chegadas_controller.dart';
import '../ocorrencias/ocorrencias_controller.dart';
import '../patio/patio_controller.dart';

/// Gera o relatório de final de turno no formato do WhatsApp
/// (modelo em docs/modelo_relatorio.md). Os `_` viram itálico no WhatsApp.
String gerarRelatorio({
  required Guia guia,
  required String lider,
  required Periodo periodo,
  required DateTime dataRelatorio,
  required Map<String, RegistroChegada> chegadas,
  required EstadoPatio patio,
  required List<Ocorrencia> ocorrencias,
  required TempoAntesAbertura? tempoAntes,
}) {
  List<Ocorrencia> doTipo(Set<TipoOcorrencia> tipos) =>
      ocorrencias.where((o) => tipos.contains(o.tipo)).toList()
        ..sort((a, b) => a.hora.compareTo(b.hora));

  final caminhoes = doTipo({TipoOcorrencia.caminhao});
  final velocidade = doTipo({TipoOcorrencia.velocidade});
  final quaseTransp = doTipo({TipoOcorrencia.quaseAcidenteTransportador});
  final passageiros = doTipo({
    TipoOcorrencia.quaseAcidentePassageiro,
    TipoOcorrencia.motoristaReclamou,
  });
  final outros = doTipo({TipoOcorrencia.outro});
  final atrasos = _linhasAtraso(guia, chegadas, patio);

  final b = StringBuffer()
    ..writeln('_RELATÓRIO DE FINAL DE TURNO - PÁTIO_')
    ..writeln()
    ..writeln('_Data:_ ${formatarData(dataRelatorio)}')
    ..writeln('_Local:_ ${guia.local}')
    ..writeln('_Turno:_ ${periodo.nomeRelatorio}')
    ..writeln('_Líder de Pátio:_ $lider')
    ..writeln()
    ..writeln('_1. Caminhões desrespeitando indicações para sair?_')
    ..writeln(caminhoes.isEmpty
        ? 'Não. Todos respeitaram as indicações de saída.'
        : _sim(caminhoes, padrao: 'caminhão entrou no pátio'))
    ..writeln()
    ..writeln('_2. Ônibus entrando ou saindo em alta velocidade?_')
    ..writeln(velocidade.isEmpty
        ? 'Não. Nenhuma ocorrência de alta velocidade.'
        : _sim(velocidade, padrao: 'ônibus em alta velocidade'))
    ..writeln()
    ..writeln('_3. Quanto tempo antes da abertura os passageiros estão saindo?_')
    ..writeln(tempoAntes == null
        ? '(escolha a resposta no app)'
        : 'Passageiros saindo ${tempoAntes.frase}.')
    ..writeln()
    ..writeln('_4. QUASE acidentes de quais transportadores? (prefixo / motorista)_')
    ..writeln(quaseTransp.isEmpty
        ? 'Sem quase acidentes. Nenhuma ocorrência.'
        : _sim(quaseTransp, padrao: 'quase acidente'))
    ..writeln()
    ..writeln('_5. QUASE acidentes de passageiros? Motoristas reclamando de passageiros?_')
    ..writeln(passageiros.isEmpty
        ? 'Sem quase acidentes de passageiros e sem reclamações de motoristas.'
        : _sim(passageiros, padrao: '', comTipo: true))
    ..writeln()
    ..writeln('_6. Atrasos na chegada dos veículos? (transportador / linha / prefixo)_')
    ..write(atrasos.isEmpty
        ? 'Sem atrasos na chegada dos veículos. Nenhuma ocorrência.'
        : _lista('Sim.', atrasos));

  if (outros.isNotEmpty) {
    b
      ..writeln()
      ..writeln()
      ..writeln('_Observações:_')
      ..write(outros
          .map((o) => '- ${formatarHora(o.hora)} — ${_semPonto(o.descricao ?? '')}')
          .join('\n'));
  }
  return b.toString();
}

/// "Sim. 01:12 — caminhão entrou no pátio, saiu após o pedido."
/// ou, com várias, uma por linha.
String _sim(List<Ocorrencia> lista,
    {required String padrao, bool comTipo = false}) {
  String frase(Ocorrencia o) {
    final partes = <String>[
      if (comTipo) o.tipo.nome,
      if (o.transportadora != null) o.transportadora!,
      if (o.prefixo != null) 'prefixo ${o.prefixo}',
      if (o.motorista != null) 'motorista ${o.motorista}',
      if (o.descricao != null) _semPonto(o.descricao!),
    ];
    final texto = partes.isEmpty ? padrao : partes.join(' / ');
    return '${formatarHora(o.hora)} — $texto';
  }

  return _lista('Sim.', lista.map(frase).toList());
}

String _lista(String inicio, List<String> itens) => itens.length == 1
    ? '$inicio ${itens.single}.'
    : '$inicio\n${itens.map((i) => '- $i.').join('\n')}';

String _semPonto(String s) {
  final t = s.trim();
  return t.endsWith('.') ? t.substring(0, t.length - 1) : t;
}

/// Linhas do item 6: chegadas atrasadas, linhas que não vieram na chegada
/// e linhas que não vieram para a saída (quando o líder marcou "registrar
/// como ocorrência" ao finalizar).
List<String> _linhasAtraso(
    Guia guia, Map<String, RegistroChegada> chegadas, EstadoPatio patio) {
  VagaLinha? achar(Janela? janela, String linha) =>
      janela?.vagas.where((v) => v.linha == linha).firstOrNull;
  Janela? doTurno(String turno) =>
      guia.janelas.where((j) => j.saidaPrincipal.turno == turno).firstOrNull;

  final itens = <(DateTime, String)>[];

  for (final c in chegadas.values) {
    final l = achar(doTurno(c.turno), c.linha);
    final partes = [
      l?.transportadora.nome ?? '?',
      'linha ${c.linha}',
      if (c.prefixo != null) 'prefixo ${c.prefixo}',
    ];
    if (c.naoVeio) {
      itens.add((c.hora, '${partes.join(' / ')} — não veio na chegada do ${c.turno}'));
    } else if (c.atrasada) {
      final motivo = c.motivo == null ? '' : ' (${c.motivo})';
      itens.add((
        c.hora,
        '${partes.join(' / ')} — chegou ${formatarHora(c.hora)}, '
            '${formatarDuracao(c.atrasoMin)} de atraso$motivo',
      ));
    }
  }

  for (final MapEntry(key: janelaId, value: f) in patio.finalizadas.entries) {
    if (!f.registrarOcorrencia) continue;
    final janela = guia.janelas.where((j) => j.id == janelaId).firstOrNull;
    for (final linha in f.naoVieram) {
      final l = achar(janela, linha);
      itens.add((
        f.hora,
        '${l?.transportadora.nome ?? '?'} / linha $linha — não veio '
            '(saída ${l?.saida ?? f.turno})',
      ));
    }
  }

  itens.sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final i in itens) i.$2];
}
