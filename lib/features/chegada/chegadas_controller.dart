import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/turno_logic.dart';
import '../../data/guia.dart';
import '../jornada/jornada_controller.dart';

/// Exceção na chegada de uma linha.
///
/// Por padrão todas as linhas de um turno contam como chegadas no horário.
/// O líder só registra a que chegou atrasada ou a que não veio.
class RegistroChegada {
  const RegistroChegada({
    required this.turno,
    required this.linha,
    required this.hora,
    required this.atrasoMin,
    this.naoVeio = false,
    this.motivo,
    this.prefixo,
  });

  final String turno;
  final String linha;

  /// Hora em que chegou (ou em que foi marcada como "não veio").
  final DateTime hora;

  /// Minutos depois do horário-limite (0 = no horário).
  final int atrasoMin;

  /// A linha não veio.
  final bool naoVeio;

  /// Motivo do atraso (opcional, pode ser preenchido depois).
  final String? motivo;

  /// Prefixo do ônibus (vai no item 6 do relatório).
  final String? prefixo;

  bool get atrasada => !naoVeio && atrasoMin > 0;
  String get chave => chaveChegada(turno, linha);

  RegistroChegada copyWith({String? motivo, String? prefixo}) =>
      RegistroChegada(
        turno: turno,
        linha: linha,
        hora: hora,
        atrasoMin: atrasoMin,
        naoVeio: naoVeio,
        motivo: motivo,
        prefixo: prefixo,
      );

  Map<String, dynamic> toJson() => {
        'turno': turno,
        'linha': linha,
        'hora': hora.toIso8601String(),
        'atrasoMin': atrasoMin,
        'naoVeio': naoVeio,
        'motivo': motivo,
        'prefixo': prefixo,
      };

  factory RegistroChegada.fromJson(Map<String, dynamic> json) =>
      RegistroChegada(
        turno: json['turno'] as String,
        linha: json['linha'] as String,
        hora: DateTime.parse(json['hora'] as String),
        atrasoMin: json['atrasoMin'] as int,
        naoVeio: json['naoVeio'] as bool? ?? false,
        motivo: json['motivo'] as String?,
        prefixo: json['prefixo'] as String?,
      );
}

String chaveChegada(String turno, String linha) => '$turno|$linha';

/// Chave no SharedPreferences. Começa com "reg_" para ser apagada
/// junto com a jornada (ver `JornadaController.encerrar`).
const kChegadas = 'reg_chegadas_v2';

/// Exceções de chegada da jornada atual, por chave "turno|linha".
final chegadasProvider =
    NotifierProvider<ChegadasController, Map<String, RegistroChegada>>(
        ChegadasController.new);

class ChegadasController extends Notifier<Map<String, RegistroChegada>> {
  @override
  Map<String, RegistroChegada> build() {
    // Recarrega quando a jornada muda (ex.: encerrou e começou outra).
    final jornada = ref.watch(jornadaProvider);
    if (jornada == null) return {};
    final texto = ref.read(prefsProvider).getString(kChegadas);
    if (texto == null) return {};
    final lista = (jsonDecode(texto) as List)
        .map((item) => RegistroChegada.fromJson(item as Map<String, dynamic>));
    return {for (final r in lista) r.chave: r};
  }

  Future<void> _salvar(Map<String, RegistroChegada> novo) async {
    state = novo;
    await ref.read(prefsProvider).setString(
          kChegadas,
          jsonEncode([for (final r in novo.values) r.toJson()]),
        );
  }

  /// Registra que a linha chegou às [hora] e calcula o atraso pelo guia.
  ///
  /// Se chegou até o limite, não há o que registrar: devolve null.
  Future<RegistroChegada?> registrarAtraso({
    required Turno turno,
    required VagaLinha linha,
    required DateTime hora,
  }) async {
    final jornada = ref.read(jornadaProvider)!;
    final atraso = minutosDeAtraso(turno, jornada.inicio, hora);
    if (atraso == 0) return null;
    final registro = RegistroChegada(
      turno: turno.id,
      linha: linha.linha,
      hora: hora,
      atrasoMin: atraso,
    );
    await _salvar({...state, registro.chave: registro});
    return registro;
  }

  Future<void> marcarNaoVeio({
    required Turno turno,
    required VagaLinha linha,
    required DateTime hora,
  }) async {
    final registro = RegistroChegada(
      turno: turno.id,
      linha: linha.linha,
      hora: hora,
      atrasoMin: 0,
      naoVeio: true,
    );
    await _salvar({...state, registro.chave: registro});
  }

  Future<void> salvarMotivo(String chave,
      {required String? motivo, required String? prefixo}) async {
    final atual = state[chave];
    if (atual == null) return;
    await _salvar({
      ...state,
      chave: atual.copyWith(motivo: motivo, prefixo: prefixo),
    });
  }

  /// Volta a linha para "chegou no horário".
  Future<void> desfazer(String chave) async {
    await _salvar({...state}..remove(chave));
  }
}
