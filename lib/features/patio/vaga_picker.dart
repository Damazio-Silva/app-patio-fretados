import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../data/guia.dart';
import '../../widgets/componentes.dart';
import '../../widgets/tela_base.dart';

/// Resultado do pop-up 10.
sealed class EscolhaVaga {
  const EscolhaVaga();
}

class VagaEscolhida extends EscolhaVaga {
  const VagaEscolhida(this.vaga);
  final int vaga;
}

class TirarDoPatio extends EscolhaVaga {
  const TirarDoPatio();
}

/// Aviso sobre a vaga escolhida (null = tudo certo).
String? avisoDaVaga({
  required Janela janela,
  required VagaLinha linha,
  required int vaga,
  required Map<int, String> ocupadas,
}) {
  final ocupante = ocupadas[vaga];
  if (ocupante != null && ocupante != linha.linha) {
    return 'A vaga $vaga já está com a linha $ocupante.';
  }
  final minha = janela.grupoDaLinha(linha.linha);
  if (minha.contem(vaga)) return null;
  final dono = janela.grupoDaVaga(vaga);
  final certas = 'As vagas da ${minha.nome} são ${minha.faixaVagas}.';
  return dono == null
      ? 'A vaga $vaga não é de nenhuma empresa nesta saída. $certas'
      : 'A vaga $vaga é da ${dono.nome}. $certas';
}

/// Pop-up 10 · Está no pátio? Em qual vaga? (grade 1–44)
///
/// Qualquer vaga da faixa da transportadora está certa. As vagas dela
/// ficam contornadas na cor da empresa.
Future<EscolhaVaga?> escolherVaga(
  BuildContext context, {
  required Janela janela,
  required VagaLinha linha,
  required int vagaAtual,
  required Map<int, String> ocupadas,
  required bool podeTirar,
}) =>
    showModalBottomSheet<EscolhaVaga>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _GradeVagas(
        janela: janela,
        linha: linha,
        vagaInicial: vagaAtual,
        ocupadas: ocupadas,
        podeTirar: podeTirar,
      ),
    );

class _GradeVagas extends StatefulWidget {
  const _GradeVagas({
    required this.janela,
    required this.linha,
    required this.vagaInicial,
    required this.ocupadas,
    required this.podeTirar,
  });

  final Janela janela;
  final VagaLinha linha;
  final int vagaInicial;
  final Map<int, String> ocupadas;
  final bool podeTirar;

  @override
  State<_GradeVagas> createState() => _GradeVagasState();
}

class _GradeVagasState extends State<_GradeVagas> {
  late int _vaga = widget.vagaInicial;

  GrupoVagas get _grupo => widget.janela.grupoDaLinha(widget.linha.linha);

  @override
  Widget build(BuildContext context) {
    final l = widget.linha;
    final aviso = avisoDaVaga(
      janela: widget.janela,
      linha: l,
      vaga: _vaga,
      ocupadas: widget.ocupadas,
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ESTÁ NO PÁTIO? EM QUAL VAGA?', style: AppText.rotulo()),
            CabecalhoEmpresa(grupo: _grupo),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(l.linha, style: AppText.titulo(40)),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(l.destino,
                        style: AppText.corpo(15, cor: AppColors.textoSuave),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text('DIAGONAIS · 1–16', style: AppText.rotulo()),
            const SizedBox(height: 8),
            _grade(1, 16),
            const SizedBox(height: 14),
            Text('RETAS · 17–44', style: AppText.rotulo()),
            const SizedBox(height: 8),
            _grade(17, 44),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: aviso == null
                  ? Text('Vaga da ${_grupo.nome}. Tudo certo.',
                      style: AppText.corpo(14, cor: AppColors.destaque))
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            color: AppColors.alerta, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(aviso,
                              style: AppText.corpo(14, cor: AppColors.alerta)),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 8),
            BotaoPrimario(
              texto: aviso == null
                  ? 'Confirmar · vaga $_vaga'
                  : 'Confirmar mesmo assim · $_vaga',
              onPressed: () => Navigator.pop(context, VagaEscolhida(_vaga)),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Cancelar',
                      style: AppText.corpo(17, cor: AppColors.textoSuave)),
                ),
                if (widget.podeTirar)
                  TextButton(
                    onPressed: () =>
                        Navigator.pop(context, const TirarDoPatio()),
                    child: Text('Não está no pátio',
                        style: AppText.corpo(17, cor: AppColors.alerta)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _grade(int de, int ate) {
    return GridView.count(
      crossAxisCount: 8,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 6,
      crossAxisSpacing: 6,
      children: [
        for (var v = de; v <= ate; v++) _celula(v),
      ],
    );
  }

  Widget _celula(int v) {
    final selecionada = v == _vaga;
    final ocupante = widget.ocupadas[v];
    final ocupada = ocupante != null && ocupante != widget.linha.linha;
    final daEmpresa = _grupo.contem(v);
    final corEmpresa = _grupo.transportadora.cor;

    final Color fundo;
    if (selecionada) {
      fundo = daEmpresa ? AppColors.primaria : AppColors.alerta;
    } else if (ocupada) {
      fundo = AppColors.fundo;
    } else if (daEmpresa) {
      fundo = Color.alphaBlend(
          corEmpresa.withValues(alpha: 0.18), AppColors.superficie);
    } else {
      fundo = AppColors.superficie;
    }

    return Material(
      color: fundo,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: daEmpresa && !selecionada
            ? BorderSide(color: corEmpresa.withValues(alpha: 0.8), width: 1.5)
            : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() => _vaga = v),
        child: Center(
          child: Text(
            '$v',
            style: AppText.mono(15,
                cor: selecionada
                    ? AppColors.sobrePrimaria
                    : (ocupada
                        ? AppColors.textoSuave.withValues(alpha: 0.4)
                        : (daEmpresa ? AppColors.texto : AppColors.textoSuave)),
                peso: selecionada || daEmpresa
                    ? FontWeight.w700
                    : FontWeight.w400),
          ),
        ),
      ),
    );
  }
}
