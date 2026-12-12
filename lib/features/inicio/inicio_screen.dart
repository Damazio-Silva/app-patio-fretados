import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/hora.dart';
import '../../widgets/componentes.dart';
import '../jornada/jornada_controller.dart';
import '../relatorio/relatorio_enviado.dart';

/// Tela 02 · Início: menu principal da jornada.
class InicioScreen extends ConsumerWidget {
  const InicioScreen({super.key});

  Future<void> _encerrar(BuildContext context, WidgetRef ref) async {
    final enviado = ref.read(relatorioEnviadoProvider);
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Encerrar jornada?', style: AppText.titulo(22)),
        content: Text(
          enviado
              ? 'Todos os registros desta jornada serão apagados do celular. '
                  'Depois de encerrar, a jornada não pode ser reaberta.'
              : 'Você ainda não copiou o relatório desta jornada. '
                  'Se encerrar agora, todos os registros serão apagados '
                  'e o relatório se perde.',
          style: AppText.corpo(16,
              cor: enviado ? AppColors.textoSuave : AppColors.alerta),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          if (!enviado)
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
                context.push('/relatorio');
              },
              child: const Text('Ver relatório'),
            ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.alerta),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Encerrar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    await ref.read(jornadaProvider.notifier).encerrar();
    if (context.mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jornada = ref.watch(jornadaProvider);
    if (jornada == null) return const SizedBox.shrink();
    final agora =
        ref.watch(agoraProvider).value ?? ref.read(relogioProvider)();
    final faltamMin = jornada.fim.difference(agora).inMinutes;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  Text('PÁTIO SP06 · ARAÇARIGUAMA',
                      style: AppText.rotulo(cor: AppColors.primaria)),
                  const SizedBox(width: 16),
                  Text(
                    '${jornada.periodo.nome.toUpperCase()} · DESDE '
                    '${formatarHora(jornada.inicio)}',
                    style: AppText.rotulo(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text('Olá, ${jornada.primeiroNome}', style: AppText.titulo(38)),
            const SizedBox(height: 24),
            // Perto do fim (ou depois), lembra do relatório e de encerrar.
            if (faltamMin <= 60) ...[
              Cartao(
                cor: AppColors.alertaFundo,
                corBorda: AppColors.alerta.withValues(alpha: 0.6),
                onTap: () => context.push('/relatorio'),
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.schedule, color: AppColors.alerta),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        faltamMin > 0
                            ? 'A jornada termina às ${formatarHora(jornada.fim)}. '
                                'Gere o relatório depois da última saída.'
                            : 'Sua jornada terminou às ${formatarHora(jornada.fim)}. '
                                'Envie o relatório e encerre.',
                        style: AppText.corpo(15, cor: AppColors.alerta),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            _ItemMenu(
              destaque: true,
              icone: Icons.directions_bus_outlined,
              titulo: 'Registrar turno',
              subtitulo: 'Chegada e saída das linhas',
              onTap: () => context.push('/turnos'),
            ),
            _ItemMenu(
              icone: Icons.call_outlined,
              corIcone: AppColors.alerta,
              titulo: 'Contatos',
              subtitulo: 'Suporte, emergência e grupo SP06',
              onTap: () => context.push('/contatos'),
            ),
            _ItemMenu(
              icone: Icons.location_on_outlined,
              titulo: 'Pátio ao vivo',
              subtitulo: 'Qual linha está em qual vaga',
              onTap: () => context.push('/patio'),
            ),
            _ItemMenu(
              icone: Icons.space_dashboard_outlined,
              titulo: 'Disposição das vagas',
              subtitulo: 'Quais vagas cada empresa ocupa',
              onTap: () => context.push('/disposicao'),
            ),
            _ItemMenu(
              icone: Icons.warning_amber_rounded,
              corIcone: AppColors.alerta,
              titulo: 'Ocorrências',
              subtitulo: 'Caminhão, velocidade, quase acidente',
              onTap: () => context.push('/ocorrencias'),
            ),
            _ItemMenu(
              icone: Icons.description_outlined,
              titulo: 'Gerar relatório',
              subtitulo: 'Texto pronto para o WhatsApp',
              onTap: () => context.push('/relatorio'),
            ),
            const SizedBox(height: 40),
            BotaoContorno(
              texto: 'Encerrar jornada',
              icone: Icons.power_settings_new,
              cor: AppColors.alerta,
              onPressed: () => _encerrar(context, ref),
            ),
            const SizedBox(height: 14),
            Center(
              child: Text.rich(
                TextSpan(
                  style: AppText.corpo(15, cor: AppColors.textoSuave),
                  children: [
                    TextSpan(text: '${jornada.lider} · termina às '),
                    TextSpan(
                      text: formatarHora(jornada.fim),
                      style: AppText.mono(16),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemMenu extends StatelessWidget {
  const _ItemMenu({
    required this.icone,
    required this.titulo,
    required this.subtitulo,
    required this.onTap,
    this.destaque = false,
    this.corIcone = AppColors.primaria,
  });

  final IconData icone;
  final String titulo;
  final String subtitulo;
  final VoidCallback onTap;
  final bool destaque;
  final Color corIcone;

  @override
  Widget build(BuildContext context) {
    final corTexto = destaque ? AppColors.sobrePrimaria : AppColors.texto;
    final corSub = destaque
        ? AppColors.sobrePrimaria.withValues(alpha: 0.8)
        : AppColors.textoSuave;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Cartao(
        cor: destaque ? AppColors.primaria : null,
        corBorda: destaque ? AppColors.primaria : null,
        onTap: onTap,
        padding: EdgeInsets.symmetric(
            horizontal: 20, vertical: destaque ? 34 : 22),
        child: Row(
          children: [
            Icon(icone,
                size: 30, color: destaque ? AppColors.sobrePrimaria : corIcone),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo,
                      style: AppText.titulo(destaque ? 24 : 21, cor: corTexto)),
                  const SizedBox(height: 4),
                  Text(subtitulo, style: AppText.corpo(15, cor: corSub)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
