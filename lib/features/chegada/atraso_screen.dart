import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/hora.dart';
import '../../core/turno_logic.dart';
import '../../widgets/componentes.dart';
import '../../widgets/tela_base.dart';
import 'chegadas_controller.dart';

/// Motivos rápidos da tela 07 (o último abre um campo de texto).
const motivosAtraso = [
  'Trânsito',
  'Pneu / mecânica',
  'Acidente na via',
  'Motorista',
  'Chuva forte',
];

/// Tela 07 · Motivo do atraso (opcional, tem "pular").
class AtrasoScreen extends ConsumerStatefulWidget {
  const AtrasoScreen({super.key, required this.turnoId, required this.linha});

  final String turnoId;
  final String linha;

  @override
  ConsumerState<AtrasoScreen> createState() => _AtrasoScreenState();
}

class _AtrasoScreenState extends ConsumerState<AtrasoScreen> {
  String? _motivo;
  bool _outro = false;
  final _outroCtrl = TextEditingController();
  final _prefixoCtrl = TextEditingController();
  bool _carregado = false;

  String get _chave => chaveChegada(widget.turnoId, widget.linha);

  @override
  void dispose() {
    _outroCtrl.dispose();
    _prefixoCtrl.dispose();
    super.dispose();
  }

  /// Preenche com o que já foi salvo (quando volta para editar).
  void _carregar(RegistroChegada registro) {
    if (_carregado) return;
    _carregado = true;
    final m = registro.motivo;
    if (m != null) {
      if (motivosAtraso.contains(m)) {
        _motivo = m;
      } else {
        _outro = true;
        _outroCtrl.text = m;
      }
    }
    _prefixoCtrl.text = registro.prefixo ?? '';
  }

  Future<void> _salvar() async {
    final motivo = _outro ? _outroCtrl.text.trim() : _motivo;
    final prefixo = _prefixoCtrl.text.trim();
    await ref.read(chegadasProvider.notifier).salvarMotivo(
          _chave,
          motivo: (motivo == null || motivo.isEmpty) ? null : motivo,
          prefixo: prefixo.isEmpty ? null : prefixo,
        );
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final registro = ref.watch(chegadasProvider)[_chave];

    return ComGuia(builder: (context, guia, jornada) {
      if (registro == null) {
        return const Scaffold(
            body: Center(child: Text('Chegada não encontrada')));
      }
      _carregar(registro);
      final limite =
          limiteDeChegada(guia.turno(widget.turnoId), jornada.inicio);

      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Cabecalho(
                rotulo: 'CHEGADA REGISTRADA · ${registro.linha}',
                corRotulo: AppColors.sucesso,
                titulo: 'Chegou ${formatarDuracao(registro.atrasoMin)} atrasada',
                voltar: false,
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: [
                    Text.rich(TextSpan(
                      style: AppText.corpo(17, cor: AppColors.textoSuave),
                      children: [
                        const TextSpan(text: 'Previsto até '),
                        TextSpan(
                            text: formatarHora(limite),
                            style: AppText.mono(17)),
                        const TextSpan(text: ' · chegou '),
                        TextSpan(
                            text: formatarHora(registro.hora),
                            style: AppText.mono(17, cor: AppColors.alerta)),
                      ],
                    )),
                    const SizedBox(height: 24),
                    Text('MOTIVO · OPCIONAL', style: AppText.rotulo()),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 2.2,
                      children: [
                        for (final m in motivosAtraso)
                          _BotaoMotivo(
                            texto: m,
                            selecionado: !_outro && _motivo == m,
                            onTap: () => setState(() {
                              _outro = false;
                              _motivo = _motivo == m ? null : m;
                            }),
                          ),
                        _BotaoMotivo(
                          texto: 'Outro (digitar)',
                          tracejado: true,
                          selecionado: _outro,
                          onTap: () => setState(() {
                            _outro = !_outro;
                            _motivo = null;
                          }),
                        ),
                      ],
                    ),
                    if (_outro) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _outroCtrl,
                        autofocus: true,
                        textCapitalization: TextCapitalization.sentences,
                        decoration:
                            const InputDecoration(hintText: 'Qual foi o motivo?'),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Text('PREFIXO DO ÔNIBUS · OPCIONAL',
                        style: AppText.rotulo()),
                    const SizedBox(height: 4),
                    Text('Vai no item 6 do relatório.',
                        style: AppText.corpo(14, cor: AppColors.textoSuave)),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _prefixoCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(hintText: 'Ex.: 12345'),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: Column(
                  children: [
                    BotaoPrimario(texto: 'Salvar motivo', onPressed: _salvar),
                    const SizedBox(height: 12),
                    BotaoContorno(
                      texto: 'Pular · registrar depois',
                      onPressed: () => context.pop(),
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

class _BotaoMotivo extends StatelessWidget {
  const _BotaoMotivo({
    required this.texto,
    required this.selecionado,
    required this.onTap,
    this.tracejado = false,
  });

  final String texto;
  final bool selecionado;
  final VoidCallback onTap;
  final bool tracejado;

  @override
  Widget build(BuildContext context) {
    return Cartao(
      selecionado: selecionado,
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Align(
        alignment: Alignment.topLeft,
        child: Text(
          texto,
          style: AppText.titulo(18,
              cor: selecionado
                  ? AppColors.primaria
                  : (tracejado ? AppColors.textoSuave : AppColors.texto)),
        ),
      ),
    );
  }
}
