import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/theme.dart';
import '../data/guia.dart';
import '../data/guia_provider.dart';
import '../features/jornada/jornada_controller.dart';
import 'componentes.dart';

/// Espera o guia e a jornada carregarem antes de montar a tela.
class ComGuia extends ConsumerWidget {
  const ComGuia({super.key, required this.builder});

  final Widget Function(BuildContext context, Guia guia, Jornada jornada)
      builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jornada = ref.watch(jornadaProvider);
    if (jornada == null) {
      return const Scaffold(body: Center(child: Text('Nenhuma jornada aberta')));
    }
    return ref.watch(guiaProvider).when(
          data: (guia) => builder(context, guia, jornada),
          loading: () => const Scaffold(
              body: Center(child: CircularProgressIndicator())),
          error: (e, _) =>
              Scaffold(body: Center(child: Text('Erro ao ler o guia: $e'))),
        );
  }
}

/// Cabeçalho das telas internas: voltar · rótulo + título · início.
class Cabecalho extends StatelessWidget {
  const Cabecalho({
    super.key,
    required this.rotulo,
    required this.titulo,
    this.corRotulo = AppColors.primaria,
    this.voltar = true,
  });

  final String rotulo;
  final String titulo;
  final Color corRotulo;
  final bool voltar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (voltar && context.canPop()) ...[
            _BotaoQuadrado(
              icone: Icons.chevron_left,
              cor: AppColors.texto,
              onTap: () => context.pop(),
            ),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rotulo,
                    style: AppText.rotulo(cor: corRotulo),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(titulo, style: AppText.titulo(28), maxLines: 1),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const BotaoInicio(),
        ],
      ),
    );
  }
}

class _BotaoQuadrado extends StatelessWidget {
  const _BotaoQuadrado(
      {required this.icone, required this.cor, required this.onTap});

  final IconData icone;
  final Color cor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
            width: 56, height: 56, child: Icon(icone, color: cor, size: 30)),
      ),
    );
  }
}

/// Bolinha colorida + nome da transportadora em caixa alta.
class EtiquetaTransportadora extends StatelessWidget {
  const EtiquetaTransportadora(this.transportadora, {super.key});

  final Transportadora transportadora;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
              color: transportadora.cor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            transportadora.nome.toUpperCase(),
            style: AppText.mono(12, cor: AppColors.textoSuave),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Título de uma transportadora, como no guia de bolso:
/// bolinha colorida · **Exclusiva** · vagas 1–3 (e, opcional, uma contagem).
class CabecalhoEmpresa extends StatelessWidget {
  const CabecalhoEmpresa({super.key, required this.grupo, this.contagem});

  final GrupoVagas grupo;

  /// Ex.: "3 de 3". Fica antes da faixa de vagas.
  final String? contagem;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: grupo.transportadora.cor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(grupo.nome,
                    style: AppText.titulo(19),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
              if (contagem != null) ...[
                Text(contagem!,
                    style: AppText.mono(13, cor: AppColors.textoSuave)),
                const SizedBox(width: 10),
              ],
              Text('vagas ${grupo.faixaVagas}',
                  style: AppText.mono(14,
                      cor: AppColors.primaria, peso: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 8),
          Container(height: 2, color: AppColors.cardBorda),
        ],
      ),
    );
  }
}

/// Cartão de uma linha: vaga do guia · número · bairro/cidade · [direita].
///
/// [marcada] pinta o cartão com um tom leve da cor da transportadora.
/// [corAlerta] troca a borda (ex.: laranja para "não veio").
class CartaoLinha extends StatelessWidget {
  const CartaoLinha({
    super.key,
    required this.linha,
    this.onTap,
    this.direita,
    this.marcada = false,
    this.corAlerta,
    this.detalhe,
  });

  final VagaLinha linha;
  final VoidCallback? onTap;
  final Widget? direita;
  final bool marcada;
  final Color? corAlerta;

  /// Texto no lugar da cidade (ex.: "APRENDIZ · sai 15:15").
  final Widget? detalhe;

  @override
  Widget build(BuildContext context) {
    final cor = linha.transportadora.cor;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Cartao(
        onTap: onTap,
        cor: corAlerta != null
            ? AppColors.alertaFundo
            : (marcada
                ? Color.alphaBlend(cor.withValues(alpha: 0.12), AppColors.card)
                : null),
        corBorda: corAlerta?.withValues(alpha: 0.6) ??
            (marcada ? cor.withValues(alpha: 0.55) : null),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.superficie,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('${linha.vaga}',
                  style: AppText.mono(15, cor: AppColors.textoSuave)),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 66,
              child: Text(linha.linha, style: AppText.titulo(24)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(linha.bairro,
                      style: AppText.corpo(15, peso: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  detalhe ??
                      Text(
                        linha.cidade ?? ' ',
                        style: AppText.corpo(13, cor: AppColors.textoSuave),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                ],
              ),
            ),
            if (direita != null) ...[const SizedBox(width: 8), direita!],
          ],
        ),
      ),
    );
  }
}
