import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/turno_logic.dart';
import '../../data/guia.dart';
import '../../widgets/componentes.dart';
import '../../widgets/tela_base.dart';
import '../jornada/jornada_controller.dart';

/// Tela 03 · Qual turno? (T1 a T5) + pop-up 04 · Chegada ou saída.
class TurnosScreen extends ConsumerWidget {
  const TurnosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agora =
        ref.watch(agoraProvider).value ?? ref.read(relogioProvider)();

    return ComGuia(builder: (context, guia, jornada) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const Cabecalho(
                rotulo: 'PÁTIO SP06 · ARAÇARIGUAMA',
                titulo: 'Qual turno?',
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'O horário mostra a chegada e a saída dos fretados.',
                  style: AppText.corpo(16, cor: AppColors.textoSuave),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: [
                    for (final turno in guia.turnos)
                      _CartaoTurno(
                        turno: turno,
                        status: statusDoTurno(
                          guia: guia,
                          turno: turno,
                          periodo: jornada.periodo,
                          inicioJornada: jornada.inicio,
                          fimJornada: jornada.fim,
                          agora: agora,
                        ),
                        onTap: () => _escolher(context, guia, jornada, turno),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.cardBorda),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Text.rich(TextSpan(
                  style: AppText.corpo(16, cor: AppColors.textoSuave),
                  children: [
                    const TextSpan(text: 'Operador: '),
                    TextSpan(
                        text: jornada.lider, style: AppText.corpo(16)),
                  ],
                )),
              ),
            ],
          ),
        ),
      );
    });
  }

  void _escolher(
      BuildContext context, Guia guia, Jornada jornada, Turno turno) {
    final chegadaAqui =
        chegadaNaJornada(turno, jornada.inicio, jornada.fim);
    final saida = saidaNaJornada(guia, jornada.periodo, turno.id);
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => _PopupChegadaSaida(
        turno: turno,
        linhas: guia.janelaDoTurno(turno.id),
        chegadaAqui: chegadaAqui,
        saida: saida,
        periodo: jornada.periodo,
        onChegada: () {
          Navigator.pop(context);
          context.push('/chegada/${turno.id}');
        },
        onSaida: () {
          Navigator.pop(context);
          context.push('/saida/${saida!.id}');
        },
      ),
    );
  }
}

class _CartaoTurno extends StatelessWidget {
  const _CartaoTurno({
    required this.turno,
    required this.status,
    required this.onTap,
  });

  final Turno turno;
  final StatusTurno status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final agora = status.tipo == TipoStatus.agora;
    final corStatus = switch (status.tipo) {
      TipoStatus.agora => AppColors.primaria,
      TipoStatus.noPatio => AppColors.sucesso,
      _ => AppColors.textoSuave,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Cartao(
        selecionado: agora,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        child: Row(
          children: [
            SizedBox(
              width: 76,
              child: Text(turno.id,
                  style: AppText.titulo(40,
                      cor: agora ? AppColors.primaria : AppColors.texto)),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (agora) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primaria,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text('AGORA',
                          style: AppText.mono(12,
                              cor: AppColors.sobrePrimaria,
                              peso: FontWeight.w700)),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Text('${turno.inicio} → ${turno.fim}',
                      style: AppText.mono(18)),
                  const SizedBox(height: 4),
                  Text(status.resumo,
                      style: AppText.corpo(15, cor: corStatus)),
                ],
              ),
            ),
            Icon(Icons.chevron_right,
                color: agora ? AppColors.primaria : AppColors.textoSuave),
          ],
        ),
      ),
    );
  }
}

/// Pop-up 04 · O que você vai registrar? Chegada ou saída.
class _PopupChegadaSaida extends StatelessWidget {
  const _PopupChegadaSaida({
    required this.turno,
    required this.linhas,
    required this.chegadaAqui,
    required this.saida,
    required this.periodo,
    required this.onChegada,
    required this.onSaida,
  });

  final Turno turno;

  /// Janela com as linhas do turno.
  final Janela linhas;
  final bool chegadaAqui;
  final Janela? saida;
  final Periodo periodo;
  final VoidCallback onChegada;
  final VoidCallback onSaida;

  @override
  Widget build(BuildContext context) {
    final saidaDoTurno =
        linhas.saidas.firstWhere((s) => s.turno == turno.id);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(TextSpan(children: [
              TextSpan(
                  text: '${turno.id}  ',
                  style: AppText.titulo(22, cor: AppColors.primaria)),
              TextSpan(
                text: periodo == Periodo.dia ? 'jornada do dia' : 'jornada da noite',
                style: AppText.mono(14, cor: AppColors.textoSuave),
              ),
            ])),
            const SizedBox(height: 12),
            Text('O que você vai registrar?', style: AppText.titulo(26)),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _OpcaoGrande(
                    destaque: true,
                    icone: Icons.arrow_upward,
                    titulo: 'Chegada',
                    detalhe: chegadaAqui
                        ? '${turno.chegada.faixa} · ${linhas.vagas.length} linhas'
                        : 'às ${turno.chegada.inicio} · outra jornada',
                    onTap: chegadaAqui ? onChegada : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _OpcaoGrande(
                    icone: Icons.arrow_downward,
                    titulo: 'Saída',
                    detalhe: saida == null
                        ? 'às ${saidaDoTurno.inicio} · outra jornada'
                        : '${saidaDoTurno.inicio} · portas ${saidaDoTurno.portas}',
                    onTap: saida == null ? null : onSaida,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Cancelar',
                    style: AppText.corpo(18, cor: AppColors.textoSuave)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OpcaoGrande extends StatelessWidget {
  const _OpcaoGrande({
    required this.icone,
    required this.titulo,
    required this.detalhe,
    required this.onTap,
    this.destaque = false,
  });

  final IconData icone;
  final String titulo;
  final String detalhe;
  final VoidCallback? onTap;
  final bool destaque;

  @override
  Widget build(BuildContext context) {
    final ativo = onTap != null;
    final cheio = destaque && ativo;
    final corTexto = cheio
        ? AppColors.sobrePrimaria
        : (ativo ? AppColors.texto : AppColors.textoSuave);
    return Cartao(
      cor: cheio ? AppColors.primaria : AppColors.card,
      corBorda: cheio ? AppColors.primaria : null,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      child: Column(
        children: [
          Icon(icone, color: corTexto, size: 30),
          const SizedBox(height: 10),
          Text(titulo, style: AppText.titulo(22, cor: corTexto)),
          const SizedBox(height: 6),
          Text(detalhe,
              textAlign: TextAlign.center,
              style: AppText.mono(12,
                  cor: cheio
                      ? AppColors.sobrePrimaria.withValues(alpha: 0.8)
                      : AppColors.textoSuave)),
        ],
      ),
    );
  }
}
