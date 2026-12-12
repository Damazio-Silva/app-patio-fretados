import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme.dart';
import '../../widgets/componentes.dart';
import '../../widgets/tela_base.dart';
import '../chegada/chegadas_controller.dart';
import '../ocorrencias/ocorrencias_controller.dart';
import '../patio/patio_controller.dart';
import 'relatorio.dart';
import 'relatorio_enviado.dart';

/// Tela 16 · Relatório de turno: texto pronto para o WhatsApp.
class RelatorioScreen extends ConsumerWidget {
  const RelatorioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tempo = ref.watch(tempoAntesProvider);

    return ComGuia(builder: (context, guia, jornada) {
      final texto = gerarRelatorio(
        guia: guia,
        lider: jornada.lider,
        periodo: jornada.periodo,
        dataRelatorio: jornada.dataRelatorio,
        chegadas: ref.watch(chegadasProvider),
        patio: ref.watch(patioProvider),
        ocorrencias: ref.watch(ocorrenciasProvider),
        tempoAntes: tempo,
      );
      final pronto = tempo != null;

      Future<void> copiar() async {
        await Clipboard.setData(ClipboardData(text: texto));
        await ref.read(relatorioEnviadoProvider.notifier).marcar();
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Relatório copiado. Cole no WhatsApp.')));
      }

      Future<void> abrirWhatsApp() async {
        final url =
            Uri.parse('https://wa.me/?text=${Uri.encodeComponent(texto)}');
        final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
        if (ok) await ref.read(relatorioEnviadoProvider.notifier).marcar();
        if (!ok && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text(
                  'Não consegui abrir o WhatsApp. Use "Copiar texto".')));
        }
      }

      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Cabecalho(
                rotulo:
                    'FIM DO TURNO · ${jornada.periodo.nomeRelatorio.toUpperCase()}',
                titulo: 'Relatório pronto',
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: [
                    Cartao(
                      corBorda: pronto
                          ? null
                          : AppColors.alerta.withValues(alpha: 0.6),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('PASSAGEIROS SAEM ANTES DA ABERTURA',
                              style: AppText.rotulo(
                                  tamanho: 11,
                                  cor: pronto
                                      ? AppColors.textoSuave
                                      : AppColors.alerta)),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              for (final (i, t)
                                  in TempoAntesAbertura.values.indexed) ...[
                                if (i > 0) const SizedBox(width: 8),
                                Expanded(
                                  child: _Opcao(
                                    texto: t.rotulo,
                                    selecionada: t == tempo,
                                    onTap: () => ref
                                        .read(tempoAntesProvider.notifier)
                                        .escolher(t),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Cartao(
                      padding: const EdgeInsets.all(20),
                      child: _TextoWhatsApp(texto),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: Column(
                  children: [
                    if (!pronto)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                            'Escolha acima quanto tempo antes os passageiros saem.',
                            style:
                                AppText.corpo(14, cor: AppColors.alerta)),
                      ),
                    BotaoPrimario(
                      texto: 'Copiar texto',
                      icone: Icons.copy,
                      onPressed: pronto ? copiar : null,
                    ),
                    const SizedBox(height: 12),
                    BotaoContorno(
                      texto: 'Abrir no WhatsApp',
                      onPressed: pronto ? abrirWhatsApp : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _Opcao extends StatelessWidget {
  const _Opcao(
      {required this.texto, required this.selecionada, required this.onTap});

  final String texto;
  final bool selecionada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selecionada ? AppColors.primaria : AppColors.fundo,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: selecionada ? AppColors.primaria : AppColors.cardBorda),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(texto,
              maxLines: 1,
              style: AppText.mono(13,
                  cor: selecionada
                      ? AppColors.sobrePrimaria
                      : AppColors.textoSuave,
                  peso: selecionada ? FontWeight.w700 : FontWeight.w400)),
          ),
        ),
      ),
    );
  }
}

/// Mostra o texto como fica no WhatsApp: trechos entre `_` em destaque.
class _TextoWhatsApp extends StatelessWidget {
  const _TextoWhatsApp(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    final spans = <TextSpan>[];
    final partes = texto.split('_');
    for (var i = 0; i < partes.length; i++) {
      final destaque = i.isOdd;
      spans.add(TextSpan(
        text: partes[i],
        style: destaque
            ? AppText.corpo(15, cor: AppColors.primaria, peso: FontWeight.w600)
            : AppText.corpo(15),
      ));
    }
    return SelectableText.rich(TextSpan(children: spans));
  }
}
