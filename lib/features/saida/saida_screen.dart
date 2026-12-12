import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/hora.dart';
import '../../data/guia.dart';
import '../../widgets/componentes.dart';
import '../../widgets/tela_base.dart';
import '../patio/acoes_patio.dart';
import '../patio/resumo_patio.dart';

/// Tela 09 · Linhas da saída: o líder confere quem está no pátio e em
/// qual vaga (cada toque abre a grade da tela 10).
class SaidaScreen extends ConsumerWidget {
  const SaidaScreen({super.key, required this.janelaId});

  final String janelaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ComGuia(builder: (context, guia, jornada) {
      final janela = guia.janelas.firstWhere((j) => j.id == janelaId);
      final resumo = observarResumo(ref, janela);
      final saida = janela.saidaPrincipal;

      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Cabecalho(
                rotulo: '${saida.turno} · CONFERINDO SAÍDA ${saida.inicio}',
                titulo: 'Linhas da saída',
              ),
              if (resumo.finalizada)
                Expanded(child: _SaidaFinalizada(resumo: resumo))
              else ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: _Contagem(
                    texto: 'Portas ${saida.portas} · no pátio',
                    feitas: resumo.noPatio.length,
                    total: janela.vagas.length,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('NÚMERO À ESQUERDA = VAGA DO GUIA',
                        style: AppText.rotulo(tamanho: 11)),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    children: [
                      for (final (grupo, linhas) in janela.separarPorGrupo(
                          janela.vagas, (l) => l.linha)) ...[
                        CabecalhoEmpresa(
                          grupo: grupo,
                          contagem: '${linhas.where((l) => resumo.itemDa(l.linha) != null).length}'
                              ' de ${linhas.length}',
                        ),
                        for (final linha in linhas)
                          _LinhaSaida(
                            linha: linha,
                            item: resumo.itemDa(linha.linha),
                            onTap: () =>
                                conferirVaga(context, ref, resumo, linha),
                          ),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: BotaoPrimario(
                    texto: 'Ver pátio ao vivo',
                    icone: Icons.arrow_forward,
                    iconeDepois: true,
                    onPressed: () => context.push('/patio/${janela.id}'),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }
}

class _Contagem extends StatelessWidget {
  const _Contagem(
      {required this.texto, required this.feitas, required this.total});

  final String texto;
  final int feitas;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(texto,
                style: AppText.mono(14, cor: AppColors.textoSuave),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ),
          Text.rich(TextSpan(children: [
            TextSpan(
                text: '$feitas',
                style: AppText.mono(17,
                    cor: AppColors.primaria, peso: FontWeight.w700)),
            TextSpan(
                text: ' / $total',
                style: AppText.mono(17, peso: FontWeight.w700)),
          ])),
        ],
      ),
    );
  }
}

/// Cartão de uma linha na conferência da saída.
/// No pátio: tom leve da cor da empresa + selo da vaga
/// (laranja se estiver na vaga de outra empresa).
class _LinhaSaida extends StatelessWidget {
  const _LinhaSaida({
    required this.linha,
    required this.item,
    required this.onTap,
  });

  final VagaLinha linha;
  final ItemPatio? item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final i = item;
    return CartaoLinha(
      linha: linha,
      onTap: onTap,
      marcada: i != null,
      direita: i == null
          ? null
          : _SeloVaga(vaga: i.vaga, foraDaVaga: i.foraDaVaga),
      detalhe: linha.aprendiz
          ? Text('APRENDIZ · sai ${linha.saida}',
              style: AppText.mono(12, cor: AppColors.alerta))
          : null,
    );
  }
}

/// Selo "VAGA 6" (verde-água; laranja se estiver fora da vaga do guia).
class _SeloVaga extends StatelessWidget {
  const _SeloVaga({required this.vaga, required this.foraDaVaga});

  final int vaga;
  final bool foraDaVaga;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: foraDaVaga ? AppColors.alerta : AppColors.primaria,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text('VAGA',
              style: AppText.mono(10, cor: AppColors.sobrePrimaria)),
          Text('$vaga',
              style: AppText.titulo(20, cor: AppColors.sobrePrimaria)),
        ],
      ),
    );
  }
}

class _SaidaFinalizada extends ConsumerWidget {
  const _SaidaFinalizada({required this.resumo});

  final ResumoPatio resumo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = resumo.finalizacao!;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Saída finalizada às ${formatarHora(f.hora)}',
              style: AppText.titulo(24)),
          const SizedBox(height: 8),
          Text(
            '${f.sairam.length} linhas saíram'
            '${f.naoVieram.isEmpty ? '.' : ' · ${f.naoVieram.length} não vieram (${f.naoVieram.join(', ')}).'}',
            style: AppText.corpo(16, cor: AppColors.textoSuave),
          ),
          const Spacer(),
          BotaoContorno(
            texto: 'Abrir pátio ao vivo',
            onPressed: () => context.push('/patio/${resumo.janela.id}'),
          ),
        ],
      ),
    );
  }
}
