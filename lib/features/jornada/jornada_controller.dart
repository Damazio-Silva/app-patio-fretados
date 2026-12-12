import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/jornada_logic.dart';
import '../../data/guia.dart';

/// SharedPreferences já carregado no `main()` (sobrescrito no ProviderScope).
final prefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('prefsProvider precisa ser sobrescrito'),
);

/// Relógio injetável (nos testes dá para fixar a hora).
final relogioProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Hora atual, atualizada a cada 20 s (para "chega em X min" etc.).
final agoraProvider = StreamProvider<DateTime>((ref) async* {
  final relogio = ref.watch(relogioProvider);
  yield relogio();
  yield* Stream.periodic(const Duration(seconds: 20), (_) => relogio());
});

/// Jornada em andamento do líder.
class Jornada {
  const Jornada({
    required this.lider,
    required this.periodo,
    required this.inicio,
  });

  final String lider;
  final Periodo periodo;
  final DateTime inicio;

  DateTime get fim => fimDaJornada(inicio);
  DateTime get dataRelatorio => dataDoRelatorio(inicio);

  /// Primeiro nome, para o "Olá, Damazio".
  String get primeiroNome => lider.trim().split(RegExp(r'\s+')).first;
}

const _kLider = 'lider_nome';
const _kPeriodo = 'jornada_periodo';
const _kInicio = 'jornada_inicio';

/// Nome do último líder que usou o app (fica salvo entre jornadas).
final ultimoLiderProvider = Provider<String?>(
  (ref) => ref.watch(prefsProvider).getString(_kLider),
);

final jornadaProvider =
    NotifierProvider<JornadaController, Jornada?>(JornadaController.new);

class JornadaController extends Notifier<Jornada?> {
  SharedPreferences get _prefs => ref.read(prefsProvider);

  @override
  Jornada? build() {
    final prefs = ref.watch(prefsProvider);
    final lider = prefs.getString(_kLider);
    final periodo = prefs.getString(_kPeriodo);
    final inicio = prefs.getString(_kInicio);
    if (lider == null || periodo == null || inicio == null) return null;
    return Jornada(
      lider: lider,
      periodo: Periodo.values.byName(periodo),
      inicio: DateTime.parse(inicio),
    );
  }

  Future<void> iniciar({required String lider, required Periodo periodo}) async {
    final agora = ref.read(relogioProvider)();
    final jornada = Jornada(
      lider: lider.trim(),
      periodo: periodo,
      inicio: inicioDaJornada(periodo, agora),
    );
    await _prefs.setString(_kLider, jornada.lider);
    await _prefs.setString(_kPeriodo, periodo.name);
    await _prefs.setString(_kInicio, jornada.inicio.toIso8601String());
    state = jornada;
  }

  /// Encerra a jornada e apaga os registros dela (chaves "reg_...").
  /// O nome do líder continua salvo para a próxima.
  Future<void> encerrar() async {
    await _prefs.remove(_kPeriodo);
    await _prefs.remove(_kInicio);
    for (final chave in _prefs.getKeys().where((k) => k.startsWith('reg_'))) {
      await _prefs.remove(chave);
    }
    state = null;
  }
}
