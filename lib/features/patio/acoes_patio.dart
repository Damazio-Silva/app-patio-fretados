import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/guia.dart';
import 'patio_controller.dart';
import 'resumo_patio.dart';
import 'vaga_picker.dart';

/// Resumo do pátio de uma janela, sempre atualizado.
ResumoPatio observarResumo(WidgetRef ref, Janela janela) =>
    resumoDoPatio(janela, ref.watch(patioProvider));

/// Vaga sugerida para a linha: a atual, senão a do guia se estiver livre,
/// senão a primeira livre da faixa da transportadora.
int vagaSugerida(ResumoPatio resumo, VagaLinha linha) {
  final atual = resumo.itemDa(linha.linha);
  if (atual != null) return atual.vaga;
  final ocupadas = resumo.vagasOcupadas;
  if (!ocupadas.containsKey(linha.vaga)) return linha.vaga;
  final grupo = resumo.janela.grupoDaLinha(linha.linha);
  for (var v = grupo.primeira; v <= grupo.ultima; v++) {
    if (!ocupadas.containsKey(v)) return v;
  }
  return linha.vaga;
}

/// Abre a grade de vagas (tela 10) e salva a escolha.
Future<void> conferirVaga(BuildContext context, WidgetRef ref,
    ResumoPatio resumo, VagaLinha linha) async {
  final escolha = await escolherVaga(
    context,
    janela: resumo.janela,
    linha: linha,
    vagaAtual: vagaSugerida(resumo, linha),
    ocupadas: resumo.vagasOcupadas,
    podeTirar: resumo.itemDa(linha.linha) != null,
  );
  final janelaId = resumo.janela.id;
  switch (escolha) {
    case VagaEscolhida(:final vaga):
      await ref
          .read(patioProvider.notifier)
          .definirVaga(janelaId, linha.linha, vaga);
    case TirarDoPatio():
      await ref.read(patioProvider.notifier).removerVaga(janelaId, linha.linha);
    case null:
      break;
  }
}
