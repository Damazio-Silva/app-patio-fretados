import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme.dart';
import '../../widgets/componentes.dart';
import '../../widgets/tela_base.dart';

/// Contatos do guia de bolso (páginas "Contatos" e "Emergência").
/// Para trocar um número, é só mudar aqui.
abstract final class Contatos {
  static const fretadaoTelefone = '(11) 4858-1340';
  static const fretadaoWhatsApp = '(11) 99686-7473';
  static const helena = '(11) 94287-7146';
  static const grupoSp06 = 'SP06 Mercado Livre - Araçariguama (My Tribe/Fretadão)';
}

/// Só os dígitos, com o 55 do Brasil (para wa.me).
String _digitos(String numero) => numero.replaceAll(RegExp(r'\D'), '');

Future<void> _ligar(BuildContext context, String numero) async {
  final ok = await launchUrl(Uri(scheme: 'tel', path: _digitos(numero)));
  if (!ok && context.mounted) _avisar(context, 'Não consegui abrir o telefone.');
}

Future<void> _whatsApp(BuildContext context, String numero) async {
  final ok = await launchUrl(
    Uri.parse('https://wa.me/55${_digitos(numero)}'),
    mode: LaunchMode.externalApplication,
  );
  if (!ok && context.mounted) _avisar(context, 'Não consegui abrir o WhatsApp.');
}

Future<void> _copiar(BuildContext context, String numero) async {
  await Clipboard.setData(ClipboardData(text: numero));
  if (context.mounted) _avisar(context, 'Número $numero copiado.');
}

void _avisar(BuildContext context, String texto) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));

/// Contatos de suporte e emergência, sempre à mão.
class ContatosScreen extends StatelessWidget {
  const ContatosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const Cabecalho(rotulo: 'CONTATOS', titulo: 'Quem chamar'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                children: [
                  Text('Toque no número para ligar. Segure para copiar.',
                      style: AppText.corpo(14, cor: AppColors.textoSuave)),
                  const SizedBox(height: 14),

                  // Emergência
                  Cartao(
                    corBorda: AppColors.alerta,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ACIDENTE · LIGUE NA HORA',
                            style: AppText.rotulo(cor: AppColors.alerta)),
                        const SizedBox(height: 12),
                        const _Numero(
                          ordem: '1',
                          nome: 'Fretadão',
                          numero: Contatos.fretadaoTelefone,
                          emergencia: true,
                        ),
                        const SizedBox(height: 10),
                        const _Numero(
                          ordem: '2',
                          nome: 'Helena',
                          numero: Contatos.helena,
                          emergencia: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Atendimento ao passageiro
                  Cartao(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Atendimento ao passageiro',
                            style: AppText.titulo(20)),
                        Text('Fretadão',
                            style:
                                AppText.corpo(15, cor: AppColors.textoSuave)),
                        const SizedBox(height: 12),
                        const _Numero(
                          nome: 'Telefone · mais rápido',
                          numero: Contatos.fretadaoTelefone,
                        ),
                        const SizedBox(height: 10),
                        const _Numero(
                          nome: 'WhatsApp',
                          numero: Contatos.fretadaoWhatsApp,
                          whatsApp: true,
                        ),
                        const SizedBox(height: 14),
                        Text('AJUDA COM', style: AppText.rotulo()),
                        const SizedBox(height: 8),
                        const _Etiquetas([
                          'Acidente',
                          'Voucher de Uber',
                          'Reclamação',
                          'Fretado atrasado',
                          'Dúvida de passageiro',
                        ], cor: AppColors.alerta),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Grupo do SP06
                  Cartao(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.groups_outlined,
                                color: AppColors.destaque),
                            const SizedBox(width: 10),
                            Text('Grupo de WhatsApp · time interno',
                                style: AppText.rotulo()),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(Contatos.grupoSp06, style: AppText.titulo(18)),
                        const SizedBox(height: 6),
                        Text(
                          'Time que cuida dos transportadores e tira as '
                          'dúvidas de quem está em campo.',
                          style: AppText.corpo(15, cor: AppColors.textoSuave),
                        ),
                        const SizedBox(height: 10),
                        const _Etiquetas([
                          'Dúvidas do time',
                          'Transportadores',
                          'Ocorrências',
                          'Foto de caminhão',
                        ], cor: AppColors.destaque),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  const _Passos(
                    titulo: 'Veículo quebrou',
                    icone: Icons.build_outlined,
                    passos: [
                      'Passageiros aguardam juntos',
                      'Tire os outros fretados com segurança',
                      'Avise no grupo do SP06',
                      'Outro veículo? Espere 5 min',
                    ],
                  ),
                  const SizedBox(height: 12),
                  const _Passos(
                    titulo: 'Passageiro passou mal',
                    icone: Icons.healing_outlined,
                    passos: [
                      'Leve ao ambulatório',
                      'Voltou? O motorista pode levar',
                      'Anote o nome e mande no grupo',
                    ],
                  ),
                  const SizedBox(height: 12),
                  const _Passos(
                    titulo: 'Caminhão no pátio',
                    icone: Icons.local_shipping_outlined,
                    passos: [
                      'Peça com gentileza que retire o veículo',
                      'Não saiu? Tire uma foto e envie no grupo',
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Um número com botão de ligar (ou de WhatsApp).
class _Numero extends StatelessWidget {
  const _Numero({
    required this.nome,
    required this.numero,
    this.ordem,
    this.emergencia = false,
    this.whatsApp = false,
  });

  final String nome;
  final String numero;
  final String? ordem;
  final bool emergencia;
  final bool whatsApp;

  @override
  Widget build(BuildContext context) {
    final cor = emergencia ? AppColors.alerta : AppColors.primaria;
    return Material(
      color: emergencia ? AppColors.alertaFundo : AppColors.superficie,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () =>
            whatsApp ? _whatsApp(context, numero) : _ligar(context, numero),
        onLongPress: () => _copiar(context, numero),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              if (ordem != null) ...[
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: cor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(ordem!,
                      style: AppText.titulo(20, cor: AppColors.sobrePrimaria)),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nome.toUpperCase(),
                        style: AppText.rotulo(tamanho: 11)),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(numero, style: AppText.titulo(24)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: whatsApp ? AppColors.sucesso : cor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  whatsApp ? Icons.chat_outlined : Icons.call,
                  color: AppColors.sobrePrimaria,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Etiquetas extends StatelessWidget {
  const _Etiquetas(this.textos, {required this.cor});

  final List<String> textos;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final t in textos)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: cor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(t,
                style: AppText.corpo(14, cor: cor, peso: FontWeight.w600)),
          ),
      ],
    );
  }
}

class _Passos extends StatelessWidget {
  const _Passos({
    required this.titulo,
    required this.icone,
    required this.passos,
  });

  final String titulo;
  final IconData icone;
  final List<String> passos;

  @override
  Widget build(BuildContext context) {
    return Cartao(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icone, color: AppColors.alerta),
              const SizedBox(width: 10),
              Text(titulo.toUpperCase(), style: AppText.rotulo()),
            ],
          ),
          const SizedBox(height: 10),
          for (final p in passos)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('•  ', style: AppText.corpo(16, cor: AppColors.alerta)),
                  Expanded(child: Text(p, style: AppText.corpo(16))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
