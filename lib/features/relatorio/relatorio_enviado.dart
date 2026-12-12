import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../jornada/jornada_controller.dart';

const kRelatorioEnviado = 'reg_relatorio_enviado';

/// O líder já copiou ou abriu o relatório no WhatsApp nesta jornada?
/// Usado para avisar ao encerrar a jornada.
final relatorioEnviadoProvider =
    NotifierProvider<RelatorioEnviadoController, bool>(
        RelatorioEnviadoController.new);

class RelatorioEnviadoController extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(jornadaProvider);
    return ref.read(prefsProvider).getBool(kRelatorioEnviado) ?? false;
  }

  Future<void> marcar() async {
    state = true;
    await ref.read(prefsProvider).setBool(kRelatorioEnviado, true);
  }
}
