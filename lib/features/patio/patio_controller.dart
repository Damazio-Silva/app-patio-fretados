import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../jornada/jornada_controller.dart';
import 'resumo_patio.dart';

/// Vaga onde o líder conferiu que a linha está (tela 10).
class Posicao {
  const Posicao({required this.vaga, required this.hora});

  final int vaga;
  final DateTime hora;

  Map<String, dynamic> toJson() => {'vaga': vaga, 'hora': hora.toIso8601String()};

  factory Posicao.fromJson(Map<String, dynamic> json) => Posicao(
        vaga: json['vaga'] as int,
        hora: DateTime.parse(json['hora'] as String),
      );
}

/// Saída finalizada de uma janela (tela 13): o pátio foi zerado.
class Finalizacao {
  const Finalizacao({
    required this.turno,
    required this.hora,
    required this.sairam,
    required this.naoVieram,
    required this.registrarOcorrencia,
  });

  final String turno;
  final DateTime hora;

  /// Linhas que estavam no pátio e saíram.
  final List<String> sairam;

  /// Linhas que não chegaram até a saída.
  final List<String> naoVieram;

  /// Se as linhas que não vieram entram no relatório do turno.
  final bool registrarOcorrencia;

  Map<String, dynamic> toJson() => {
        'turno': turno,
        'hora': hora.toIso8601String(),
        'sairam': sairam,
        'naoVieram': naoVieram,
        'registrarOcorrencia': registrarOcorrencia,
      };

  factory Finalizacao.fromJson(Map<String, dynamic> json) => Finalizacao(
        turno: json['turno'] as String,
        hora: DateTime.parse(json['hora'] as String),
        sairam: (json['sairam'] as List).cast<String>(),
        naoVieram: (json['naoVieram'] as List).cast<String>(),
        registrarOcorrencia: json['registrarOcorrencia'] as bool,
      );
}

class EstadoPatio {
  const EstadoPatio({this.posicoes = const {}, this.finalizadas = const {}});

  /// Por chave "janela|linha" (mesma chave das chegadas).
  final Map<String, Posicao> posicoes;

  /// Por id da janela.
  final Map<String, Finalizacao> finalizadas;

  Map<String, dynamic> toJson() => {
        'posicoes': posicoes.map((k, v) => MapEntry(k, v.toJson())),
        'finalizadas': finalizadas.map((k, v) => MapEntry(k, v.toJson())),
      };

  factory EstadoPatio.fromJson(Map<String, dynamic> json) => EstadoPatio(
        posicoes: (json['posicoes'] as Map<String, dynamic>).map(
            (k, v) => MapEntry(k, Posicao.fromJson(v as Map<String, dynamic>))),
        finalizadas: (json['finalizadas'] as Map<String, dynamic>).map((k, v) =>
            MapEntry(k, Finalizacao.fromJson(v as Map<String, dynamic>))),
      );
}

const kPatio = 'reg_patio';

final patioProvider =
    NotifierProvider<PatioController, EstadoPatio>(PatioController.new);

class PatioController extends Notifier<EstadoPatio> {
  @override
  EstadoPatio build() {
    final jornada = ref.watch(jornadaProvider);
    if (jornada == null) return const EstadoPatio();
    final texto = ref.read(prefsProvider).getString(kPatio);
    if (texto == null) return const EstadoPatio();
    return EstadoPatio.fromJson(jsonDecode(texto) as Map<String, dynamic>);
  }

  Future<void> _salvar(EstadoPatio novo) async {
    state = novo;
    await ref.read(prefsProvider).setString(kPatio, jsonEncode(novo.toJson()));
  }

  DateTime get _agora => ref.read(relogioProvider)();

  /// Linha conferida no pátio, na [vaga] informada.
  Future<void> definirVaga(String janelaId, String linha, int vaga) =>
      _salvar(EstadoPatio(
        posicoes: {
          ...state.posicoes,
          chavePatio(janelaId, linha): Posicao(vaga: vaga, hora: _agora),
        },
        finalizadas: state.finalizadas,
      ));

  /// Tira a linha do pátio (não está lá).
  Future<void> removerVaga(String janelaId, String linha) => _salvar(EstadoPatio(
        posicoes: {...state.posicoes}..remove(chavePatio(janelaId, linha)),
        finalizadas: state.finalizadas,
      ));

  /// Finaliza a saída e zera o pátio daquela janela.
  Future<void> finalizar({
    required String janelaId,
    required String turno,
    required List<String> sairam,
    required List<String> naoVieram,
    required bool registrarOcorrencia,
  }) =>
      _salvar(EstadoPatio(
        posicoes: state.posicoes,
        finalizadas: {
          ...state.finalizadas,
          janelaId: Finalizacao(
            turno: turno,
            hora: _agora,
            sairam: sairam,
            naoVieram: naoVieram,
            registrarOcorrencia: registrarOcorrencia,
          ),
        },
      ));

  /// Desfaz uma finalização feita por engano.
  Future<void> reabrir(String janelaId) => _salvar(EstadoPatio(
        posicoes: state.posicoes,
        finalizadas: {...state.finalizadas}..remove(janelaId),
      ));
}
