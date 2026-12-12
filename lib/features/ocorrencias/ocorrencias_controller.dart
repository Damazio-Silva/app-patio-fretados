import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../jornada/jornada_controller.dart';

/// Tipos de ocorrência da tela 15.
///
/// [itemRelatorio] diz em qual pergunta do relatório ela entra
/// (null = registro interno, fora do relatório; 0 = observações).
enum TipoOcorrencia {
  caminhao('Caminhão desrespeitou a saída', Icons.local_shipping_outlined, 1),
  velocidade('Ônibus em alta velocidade', Icons.speed, 2),
  quaseAcidenteTransportador(
      'Quase acidente transportador', Icons.warning_amber_rounded, 4),
  quaseAcidentePassageiro(
      'Quase acidente passageiro', Icons.person_outline, 5),
  motoristaReclamou('Motorista reclamou', Icons.feedback_outlined, 5),
  outro('Outro', Icons.notes, 0),
  veiculoQuebrou('Veículo quebrou', Icons.build_outlined, null),
  passageiroPassouMal('Passageiro passou mal', Icons.healing_outlined, null),
  linhaNaoChegou('Linha não chegou', Icons.bus_alert_outlined, null);

  const TipoOcorrencia(this.nome, this.icone, this.itemRelatorio);

  final String nome;
  final IconData icone;
  final int? itemRelatorio;

  bool get noRelatorio => itemRelatorio != null;

  /// Pede transportadora / prefixo / motorista no formulário?
  bool get pedeVeiculo => switch (this) {
        velocidade || quaseAcidenteTransportador || veiculoQuebrou ||
        linhaNaoChegou =>
          true,
        _ => false,
      };

  /// Sugestões rápidas para a descrição.
  List<String> get sugestoes => switch (this) {
        caminhao => [
            'Caminhão entrou no pátio, saiu após o pedido',
            'Não saiu após o pedido · foto no grupo',
          ],
        velocidade => ['Entrando no pátio', 'Saindo do pátio'],
        motoristaReclamou => ['Passageiro saiu antes da abertura'],
        _ => const [],
      };
}

class Ocorrencia {
  const Ocorrencia({
    required this.id,
    required this.tipo,
    required this.hora,
    this.descricao,
    this.transportadora,
    this.prefixo,
    this.motorista,
  });

  final String id;
  final TipoOcorrencia tipo;
  final DateTime hora;
  final String? descricao;
  final String? transportadora;
  final String? prefixo;
  final String? motorista;

  Map<String, dynamic> toJson() => {
        'id': id,
        'tipo': tipo.name,
        'hora': hora.toIso8601String(),
        'descricao': descricao,
        'transportadora': transportadora,
        'prefixo': prefixo,
        'motorista': motorista,
      };

  factory Ocorrencia.fromJson(Map<String, dynamic> json) => Ocorrencia(
        id: json['id'] as String,
        tipo: TipoOcorrencia.values.byName(json['tipo'] as String),
        hora: DateTime.parse(json['hora'] as String),
        descricao: json['descricao'] as String?,
        transportadora: json['transportadora'] as String?,
        prefixo: json['prefixo'] as String?,
        motorista: json['motorista'] as String?,
      );
}

const kOcorrencias = 'reg_ocorrencias';

/// Ocorrências da jornada, da mais antiga para a mais nova.
final ocorrenciasProvider =
    NotifierProvider<OcorrenciasController, List<Ocorrencia>>(
        OcorrenciasController.new);

class OcorrenciasController extends Notifier<List<Ocorrencia>> {
  @override
  List<Ocorrencia> build() {
    final jornada = ref.watch(jornadaProvider);
    if (jornada == null) return const [];
    final texto = ref.read(prefsProvider).getString(kOcorrencias);
    if (texto == null) return const [];
    return (jsonDecode(texto) as List)
        .map((e) => Ocorrencia.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _salvar(List<Ocorrencia> nova) async {
    nova.sort((a, b) => a.hora.compareTo(b.hora));
    state = nova;
    await ref.read(prefsProvider).setString(
        kOcorrencias, jsonEncode([for (final o in nova) o.toJson()]));
  }

  /// Cria ou atualiza (mesmo id).
  Future<void> salvar(Ocorrencia o) =>
      _salvar([...state.where((x) => x.id != o.id), o]);

  Future<void> apagar(String id) =>
      _salvar(state.where((x) => x.id != id).toList());
}

/// Resposta da pergunta 3 do relatório (tela 16).
enum TempoAntesAbertura {
  meiaHora('30 min', 'em média 30 minutos antes da abertura das portas'),
  quarentaUmaHora(
      '40 min – 1 h', 'em média de 40 minutos a 1 hora antes da abertura das portas'),
  maisDeUmaHora('+ de 1 h', 'mais de 1 hora antes da abertura das portas');

  const TempoAntesAbertura(this.rotulo, this.frase);
  final String rotulo;
  final String frase;
}

const kTempoAntes = 'reg_tempo_antes_abertura';

final tempoAntesProvider =
    NotifierProvider<TempoAntesController, TempoAntesAbertura?>(
        TempoAntesController.new);

class TempoAntesController extends Notifier<TempoAntesAbertura?> {
  @override
  TempoAntesAbertura? build() {
    ref.watch(jornadaProvider);
    final v = ref.read(prefsProvider).getString(kTempoAntes);
    return v == null ? null : TempoAntesAbertura.values.byName(v);
  }

  Future<void> escolher(TempoAntesAbertura t) async {
    state = t;
    await ref.read(prefsProvider).setString(kTempoAntes, t.name);
  }
}
