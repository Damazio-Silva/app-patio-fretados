import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/hora.dart';
import '../../core/turno_logic.dart';
import '../../data/guia.dart';
import '../../widgets/componentes.dart';
import '../../widgets/tela_base.dart';
import '../jornada/jornada_controller.dart';
import 'chegadas_controller.dart';

/// Telas 05–08 · Chegada do turno.
///
/// Todas as linhas contam como chegadas no horário. O líder só toca na
/// linha que chegou depois do limite (abre o motivo do atraso) ou que
/// não veio.
class ChegadasScreen extends ConsumerWidget {
  const ChegadasScreen({super.key, required this.turnoId});

  final String turnoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final excecoes = ref.watch(chegadasProvider);
    final agora =
        ref.watch(agoraProvider).value ?? ref.read(relogioProvider)();

    return ComGuia(builder: (context, guia, jornada) {
      final turno = guia.turno(turnoId);
      final janela = guia.janelaDoTurno(turnoId);
      final limite = limiteDeChegada(turno, jornada.inicio);
      final passou = !agora.isBefore(limite);

      RegistroChegada? excecaoDa(VagaLinha l) =>
          excecoes[chaveChegada(turno.id, l.linha)];

      final total = janela.vagas.length;
      final comExcecao = janela.vagas.where((l) => excecaoDa(l) != null).length;
      final faltamMin = limite.difference(agora).inMinutes;

      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Cabecalho(
                rotulo: '${turno.id} · CHEGADA ${turno.chegada.faixa}',
                titulo: 'Linhas chegando',
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          passou
                              ? 'Limite ${formatarHora(limite)} · passou'
                              : 'Limite ${formatarHora(limite)} · faltam '
                                  '${formatarDuracao(faltamMin)}',
                          style: AppText.mono(14,
                              cor: passou
                                  ? AppColors.alerta
                                  : AppColors.textoSuave),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text.rich(TextSpan(children: [
                        TextSpan(
                            text: '${total - comExcecao}',
                            style: AppText.mono(17,
                                cor: AppColors.primaria,
                                peso: FontWeight.w700)),
                        TextSpan(
                            text: ' / $total',
                            style: AppText.mono(17, peso: FontWeight.w700)),
                      ])),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
                child: Text(
                  'Todas contam como chegadas no horário. Toque só na linha '
                  'que chegar atrasada ou não vier.',
                  style: AppText.corpo(14, cor: AppColors.textoSuave),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  children: [
                    for (final (grupo, linhas)
                        in janela.separarPorGrupo(janela.vagas, (l) => l.linha)) ...[
                      CabecalhoEmpresa(
                        grupo: grupo,
                        contagem: '${linhas.where((l) => excecaoDa(l) == null).length}'
                            ' de ${linhas.length}',
                      ),
                      for (final l in linhas)
                        _CartaoChegada(
                          linha: l,
                          excecao: excecaoDa(l),
                          passou: passou,
                          onTap: () => _acoes(
                              context, ref, turno, l, excecaoDa(l), limite),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Future<void> _acoes(BuildContext context, WidgetRef ref, Turno turno,
      VagaLinha linha, RegistroChegada? excecao, DateTime limite) async {
    final acao = await showModalBottomSheet<_Acao>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PopupChegada(
        turno: turno,
        linha: linha,
        excecao: excecao,
        limite: limite,
        horaInicial: ref.read(relogioProvider)(),
      ),
    );
    if (acao == null || !context.mounted) return;
    final notifier = ref.read(chegadasProvider.notifier);
    final chave = chaveChegada(turno.id, linha.linha);
    final rota = '/chegada/${turno.id}/atraso/${linha.linha}';

    switch (acao) {
      case _Atrasada(:final hora):
        final r = await notifier.registrarAtraso(
            turno: turno, linha: linha, hora: hora);
        if (!context.mounted) return;
        if (r == null) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('Chegou até ${formatarHora(limite)}: '
                  'está no horário, nada a registrar.')));
        } else {
          context.push(rota);
        }
      case _NaoVeio(:final hora):
        await notifier.marcarNaoVeio(turno: turno, linha: linha, hora: hora);
      case _EditarMotivo():
        context.push(rota);
      case _NoHorario():
        await notifier.desfazer(chave);
    }
  }
}

class _CartaoChegada extends StatelessWidget {
  const _CartaoChegada({
    required this.linha,
    required this.excecao,
    required this.passou,
    required this.onTap,
  });

  final VagaLinha linha;
  final RegistroChegada? excecao;
  final bool passou;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final e = excecao;
    Widget? direita;
    if (e != null && e.naoVeio) {
      direita = Text('NÃO\nVEIO',
          textAlign: TextAlign.right,
          style: AppText.mono(12, cor: AppColors.alerta, peso: FontWeight.w700));
    } else if (e != null) {
      direita = Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('+${formatarDuracao(e.atrasoMin)}',
              style: AppText.mono(13,
                  cor: AppColors.alerta, peso: FontWeight.w700)),
          Text(formatarHora(e.hora),
              style: AppText.mono(12, cor: AppColors.textoSuave)),
        ],
      );
    } else if (passou) {
      direita = const Icon(Icons.check, color: AppColors.destaque);
    }

    return CartaoLinha(
      linha: linha,
      onTap: onTap,
      marcada: e == null && passou,
      corAlerta: e != null ? AppColors.alerta : null,
      direita: direita,
      detalhe: e?.atrasada == true
          ? Text(e!.motivo ?? 'sem motivo · toque para preencher',
              style: AppText.corpo(13, cor: AppColors.alerta),
              maxLines: 1,
              overflow: TextOverflow.ellipsis)
          : null,
    );
  }
}

sealed class _Acao {
  const _Acao();
}

class _Atrasada extends _Acao {
  const _Atrasada(this.hora);
  final DateTime hora;
}

class _NaoVeio extends _Acao {
  const _NaoVeio(this.hora);
  final DateTime hora;
}

class _EditarMotivo extends _Acao {
  const _EditarMotivo();
}

class _NoHorario extends _Acao {
  const _NoHorario();
}

/// Pop-up ao tocar numa linha: chegou atrasada / não veio
/// (ou, se já tem exceção, editar motivo / voltar para no horário).
class _PopupChegada extends StatefulWidget {
  const _PopupChegada({
    required this.turno,
    required this.linha,
    required this.excecao,
    required this.limite,
    required this.horaInicial,
  });

  final Turno turno;
  final VagaLinha linha;
  final RegistroChegada? excecao;
  final DateTime limite;
  final DateTime horaInicial;

  @override
  State<_PopupChegada> createState() => _PopupChegadaState();
}

class _PopupChegadaState extends State<_PopupChegada> {
  late DateTime _hora = widget.horaInicial;

  Future<void> _ajustarHora() async {
    final escolhida = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_hora),
      helpText: 'Hora em que o ônibus chegou',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (escolhida == null) return;
    var nova = DateTime(_hora.year, _hora.month, _hora.day, escolhida.hour,
        escolhida.minute);
    // Hora "no futuro" (ex.: 23:50 escolhido às 00:10) = dia anterior.
    if (nova.isAfter(widget.horaInicial.add(const Duration(minutes: 5)))) {
      nova = nova.subtract(const Duration(days: 1));
    }
    setState(() => _hora = nova);
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.linha;
    final e = widget.excecao;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('CHEGADA · ${widget.turno.id} · LIMITE ${formatarHora(widget.limite)}',
                style: AppText.rotulo()),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text(l.linha, style: AppText.titulo(52))),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    EtiquetaTransportadora(l.transportadora),
                    const SizedBox(height: 6),
                    Text('VAGA ${l.vaga}',
                        style: AppText.mono(14, cor: AppColors.textoSuave)),
                  ],
                ),
              ],
            ),
            Text(l.destino,
                style: AppText.corpo(17, cor: AppColors.textoSuave)),
            const SizedBox(height: 20),
            if (e == null) ...[
              Material(
                color: AppColors.superficie,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _ajustarHora,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 22, vertical: 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Hora da chegada',
                                  style: AppText.corpo(17,
                                      cor: AppColors.textoSuave)),
                              Text('toque para corrigir',
                                  style: AppText.mono(11,
                                      cor: AppColors.textoSuave)),
                            ],
                          ),
                        ),
                        Text(formatarHora(_hora),
                            style: AppText.mono(36,
                                cor: AppColors.alerta,
                                peso: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              BotaoPrimario(
                texto: 'Chegou atrasada',
                icone: Icons.schedule,
                onPressed: () => Navigator.pop(context, _Atrasada(_hora)),
              ),
              const SizedBox(height: 10),
              BotaoContorno(
                texto: 'Não veio',
                icone: Icons.block,
                cor: AppColors.alerta,
                onPressed: () => Navigator.pop(context, _NaoVeio(_hora)),
              ),
            ] else ...[
              Text(
                e.naoVeio
                    ? 'Marcada como NÃO VEIO.'
                    : 'Chegou ${formatarHora(e.hora)} · '
                        '${formatarDuracao(e.atrasoMin)} de atraso'
                        '${e.motivo == null ? '' : ' (${e.motivo})'}.',
                style: AppText.corpo(17, cor: AppColors.alerta),
              ),
              const SizedBox(height: 20),
              if (e.atrasada) ...[
                BotaoPrimario(
                  texto: 'Editar motivo',
                  onPressed: () =>
                      Navigator.pop(context, const _EditarMotivo()),
                ),
                const SizedBox(height: 10),
              ],
              BotaoContorno(
                texto: 'Voltar para "no horário"',
                icone: Icons.undo,
                onPressed: () => Navigator.pop(context, const _NoHorario()),
              ),
            ],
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
