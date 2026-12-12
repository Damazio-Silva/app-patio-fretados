import 'dart:convert';
import 'dart:ui' show Color;

import '../core/hora.dart';

/// Dados fixos do guia do pátio (assets/data/guia_sp06.json).
///
/// Tudo aqui é só leitura: o que o líder registra durante a jornada
/// fica em outro lugar.
class Guia {
  Guia({
    required this.local,
    required this.nomeLocal,
    required this.totalVagas,
    required this.ordemSaida,
    required this.transportadoras,
    required this.periodos,
    required this.turnos,
    required this.janelas,
  });

  final String local;
  final String nomeLocal;
  final int totalVagas;
  final String ordemSaida;
  final Map<String, Transportadora> transportadoras;
  final Map<Periodo, PeriodoInfo> periodos;
  final List<Turno> turnos;
  final List<Janela> janelas;

  factory Guia.fromJsonString(String texto) =>
      Guia.fromJson(jsonDecode(texto) as Map<String, dynamic>);

  factory Guia.fromJson(Map<String, dynamic> json) {
    final transportadoras = (json['transportadoras'] as Map<String, dynamic>)
        .map((id, v) => MapEntry(
            id, Transportadora.fromJson(id, v as Map<String, dynamic>)));

    final periodosJson = json['periodos'] as Map<String, dynamic>;
    return Guia(
      local: json['local'] as String,
      nomeLocal: json['nomeLocal'] as String,
      totalVagas: json['totalVagas'] as int,
      ordemSaida: json['ordemSaida'] as String,
      transportadoras: transportadoras,
      periodos: {
        for (final p in Periodo.values)
          p: PeriodoInfo.fromJson(periodosJson[p.name] as Map<String, dynamic>),
      },
      turnos: [
        for (final t in json['turnos'] as List)
          Turno.fromJson(t as Map<String, dynamic>),
      ],
      janelas: [
        for (final j in json['janelas'] as List)
          Janela.fromJson(j as Map<String, dynamic>, transportadoras),
      ],
    );
  }

  List<Janela> janelasDo(Periodo periodo) =>
      janelas.where((j) => j.periodo == periodo).toList();

  Turno turno(String id) => turnos.firstWhere((t) => t.id == id);

  /// Janela com as linhas do turno (a janela em que ele sai).
  Janela janelaDoTurno(String turno) =>
      janelas.firstWhere((j) => j.saidaPrincipal.turno == turno);
}

enum Periodo {
  dia,
  noite;

  String get nome => this == dia ? 'Diurno' : 'Noturno';

  /// Como aparece no relatório do WhatsApp.
  String get nomeRelatorio => this == dia ? 'Dia' : 'Noite';
}

class PeriodoInfo {
  PeriodoInfo({
    required this.nome,
    required this.inicio,
    required this.fim,
    required this.intervalos,
  });

  final String nome;
  final Hora inicio;
  final Hora fim;
  final List<Intervalo> intervalos;

  factory PeriodoInfo.fromJson(Map<String, dynamic> json) => PeriodoInfo(
        nome: json['nome'] as String,
        inicio: Hora.parse(json['inicio'] as String),
        fim: Hora.parse(json['fim'] as String),
        intervalos: [
          for (final i in json['intervalos'] as List)
            Intervalo(
              inicio: Hora.parse(i['inicio'] as String),
              fim: Hora.parse(i['fim'] as String),
              aConfirmar: i['aConfirmar'] as bool? ?? false,
            ),
        ],
      );
}

class Intervalo {
  Intervalo({required this.inicio, required this.fim, this.aConfirmar = false});
  final Hora inicio;
  final Hora fim;
  final bool aConfirmar;
}

class Transportadora {
  Transportadora({
    required this.id,
    required this.nome,
    required this.cor,
    required this.emoji,
  });

  final String id;
  final String nome;
  final Color cor;

  /// Bolinha colorida usada no aviso do WhatsApp (ex.: 🟣 Piccolotur).
  final String emoji;

  factory Transportadora.fromJson(String id, Map<String, dynamic> json) =>
      Transportadora(
        id: id,
        nome: json['nome'] as String,
        cor: _corDeHex(json['cor'] as String),
        emoji: json['emoji'] as String? ?? '🚌',
      );
}

/// Turno dos passageiros (T1 a T5): chegada e saída dos fretados.
///
/// As linhas do turno são as da janela em que ele sai
/// (ver [Guia.janelaDoTurno]); as mesmas linhas trazem o turno na chegada.
class Turno {
  Turno({
    required this.id,
    required this.inicio,
    required this.fim,
    required this.chegada,
  });

  final String id;
  final Hora inicio;
  final Hora fim;
  final Chegada chegada;

  factory Turno.fromJson(Map<String, dynamic> json) => Turno(
        id: json['id'] as String,
        inicio: Hora.parse(json['inicio'] as String),
        fim: Hora.parse(json['fim'] as String),
        chegada: Chegada.fromJson(json['chegada'] as Map<String, dynamic>),
      );
}

/// Faixa de chegada das linhas de um turno.
///
/// [limite] é o horário a partir do qual a chegada conta como atraso.
class Chegada {
  Chegada({required this.inicio, required this.fim, required this.limite});

  final Hora inicio;
  final Hora fim;
  final Hora limite;

  /// "21:10–21:38" ou só "08:20".
  String get faixa => inicio == fim ? '$inicio' : '$inicio–$fim';

  factory Chegada.fromJson(Map<String, dynamic> json) => Chegada(
        inicio: Hora.parse(json['inicio'] as String),
        fim: Hora.parse(json['fim'] as String),
        limite: Hora.parse(json['limite'] as String),
      );
}

class Saida {
  Saida({
    required this.turno,
    required this.inicio,
    required this.fim,
    required this.portas,
  });

  final String turno;
  final Hora inicio;
  final Hora fim;

  /// Horário em que as portas abrem (30 min antes da saída).
  final Hora portas;

  factory Saida.fromJson(Map<String, dynamic> json) => Saida(
        turno: json['turno'] as String,
        inicio: Hora.parse(json['inicio'] as String),
        fim: Hora.parse(json['fim'] as String),
        portas: Hora.parse(json['portas'] as String),
      );
}

/// Janela em que o pátio fica aberto: os ônibus chegam, param na vaga
/// da próxima saída e saem em fila indiana.
class Janela {
  Janela({
    required this.id,
    required this.periodo,
    required this.inicio,
    required this.fim,
    required this.descricao,
    required this.saidas,
    required this.vagas,
  });

  final String id;
  final Periodo periodo;
  final Hora inicio;
  final Hora fim;
  final String descricao;
  final List<Saida> saidas;
  final List<VagaLinha> vagas;

  factory Janela.fromJson(
    Map<String, dynamic> json,
    Map<String, Transportadora> transportadoras,
  ) =>
      Janela(
        id: json['id'] as String,
        periodo: Periodo.values.byName(json['periodo'] as String),
        inicio: Hora.parse(json['inicio'] as String),
        fim: Hora.parse(json['fim'] as String),
        descricao: json['descricao'] as String,
        saidas: [
          for (final s in json['saidas'] as List)
            Saida.fromJson(s as Map<String, dynamic>),
        ],
        vagas: [
          for (final v in json['vagas'] as List)
            VagaLinha.fromJson(v as Map<String, dynamic>, transportadoras),
        ],
      );

  /// Saída principal da janela (a de um turno T1–T5, não a do aprendiz).
  Saida get saidaPrincipal =>
      saidas.firstWhere((s) => s.turno != 'Aprendiz', orElse: () => saidas.first);

  /// Agrupa as vagas por transportadora, na ordem das vagas
  /// (separando o "Gatti (aprendiz)" do "Gatti"), como na tela 14.
  List<GrupoVagas> get grupos {
    final grupos = <GrupoVagas>[];
    for (final v in vagas) {
      final ultimo = grupos.isEmpty ? null : grupos.last;
      if (ultimo != null &&
          ultimo.transportadora.id == v.transportadora.id &&
          ultimo.aprendiz == v.aprendiz) {
        ultimo.vagas.add(v);
      } else {
        grupos.add(GrupoVagas(v.transportadora, v.aprendiz, [v]));
      }
    }
    return grupos;
  }

  /// Grupo (transportadora) a que a vaga pertence nesta janela,
  /// ou null se a vaga não é de ninguém.
  GrupoVagas? grupoDaVaga(int vaga) =>
      grupos.where((g) => g.contem(vaga)).firstOrNull;

  /// Grupo da [linha] nesta janela.
  GrupoVagas grupoDaLinha(String linha) =>
      grupos.firstWhere((g) => g.vagas.any((v) => v.linha == linha));

  /// Separa [itens] por grupo, na ordem do guia (grupos vazios ficam fora).
  List<(GrupoVagas, List<T>)> separarPorGrupo<T>(
      List<T> itens, String Function(T) linhaDe) {
    final resultado = <(GrupoVagas, List<T>)>[];
    for (final g in grupos) {
      final doGrupo = itens
          .where((i) => g.vagas.any((v) => v.linha == linhaDe(i)))
          .toList();
      if (doGrupo.isNotEmpty) resultado.add((g, doGrupo));
    }
    return resultado;
  }
}

class GrupoVagas {
  GrupoVagas(this.transportadora, this.aprendiz, this.vagas);

  final Transportadora transportadora;
  final bool aprendiz;
  final List<VagaLinha> vagas;

  String get nome =>
      aprendiz ? '${transportadora.nome} (aprendiz)' : transportadora.nome;

  int get primeira => vagas.first.vaga;
  int get ultima => vagas.last.vaga;

  /// A vaga está na faixa desta transportadora?
  bool contem(int vaga) => vaga >= primeira && vaga <= ultima;

  String get faixaVagas =>
      primeira == ultima ? '$primeira' : '$primeira–$ultima';

  /// Horários de saída distintos, ex.: "07:10 · 07:15".
  String get horariosSaida {
    final horas = vagas.map((v) => v.saida).toSet().toList()..sort();
    return horas.join(' · ');
  }
}

/// Uma linha de fretado e a vaga prevista para ela no guia.
class VagaLinha {
  VagaLinha({
    required this.vaga,
    required this.linha,
    required this.bairro,
    required this.cidade,
    required this.transportadora,
    required this.saida,
    required this.aprendiz,
  });

  final int vaga;
  final String linha;
  final String bairro;
  final String? cidade;
  final Transportadora transportadora;
  final Hora saida;
  final bool aprendiz;

  /// "Pousada dos Bandeirantes · Carapicuíba" ou só "Araçariguama".
  String get destino => cidade == null ? bairro : '$bairro · $cidade';

  factory VagaLinha.fromJson(
    Map<String, dynamic> json,
    Map<String, Transportadora> transportadoras,
  ) {
    final idTransp = json['transportadora'] as String;
    final transportadora = transportadoras[idTransp];
    if (transportadora == null) {
      throw FormatException('Transportadora desconhecida: $idTransp');
    }
    return VagaLinha(
      vaga: json['vaga'] as int,
      linha: json['linha'] as String,
      bairro: json['bairro'] as String,
      cidade: json['cidade'] as String?,
      transportadora: transportadora,
      saida: Hora.parse(json['saida'] as String),
      aprendiz: json['aprendiz'] as bool? ?? false,
    );
  }
}

Color _corDeHex(String hex) {
  final limpo = hex.replaceFirst('#', '');
  return Color(int.parse('FF$limpo', radix: 16));
}
