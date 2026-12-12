import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/hora.dart';
import '../../core/jornada_logic.dart';
import '../../data/guia.dart';
import '../../widgets/componentes.dart';
import 'jornada_controller.dart';

/// Tela 01 · Entrada do líder: nome + escala (diurno/noturno).
class EntradaScreen extends ConsumerStatefulWidget {
  const EntradaScreen({super.key});

  @override
  ConsumerState<EntradaScreen> createState() => _EntradaScreenState();
}

class _EntradaScreenState extends ConsumerState<EntradaScreen> {
  String? _lider;
  late Periodo _periodo;
  late DateTime _agora;

  @override
  void initState() {
    super.initState();
    _agora = ref.read(relogioProvider)();
    _periodo = periodoSugerido(_agora);
    _lider = ref.read(ultimoLiderProvider);
  }

  Future<void> _trocarLider() async {
    final controller = TextEditingController(text: _lider);
    final nome = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Líder de pátio', style: AppText.titulo(22)),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Seu nome'),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (nome != null && nome.trim().isNotEmpty) {
      setState(() => _lider = nome.trim());
    }
  }

  Future<void> _entrar() async {
    await ref
        .read(jornadaProvider.notifier)
        .iniciar(lider: _lider!, periodo: _periodo);
    if (mounted) context.go('/inicio');
  }

  @override
  Widget build(BuildContext context) {
    final sugerido = periodoSugerido(_agora);
    final inicio = inicioDaJornada(_periodo, _agora);
    final dataRel = dataDoRelatorio(inicio);
    final dataCurta = formatarData(dataRel).substring(0, 5);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('PÁTIO SP06 · ARAÇARIGUAMA',
                  style: AppText.rotulo(cor: AppColors.primaria)),
              const SizedBox(height: 12),
              Text('Quem está\nno pátio hoje?', style: AppText.titulo(38)),
              const SizedBox(height: 32),
              Text('LÍDER DE PÁTIO', style: AppText.rotulo()),
              const SizedBox(height: 10),
              Cartao(
                cor: AppColors.superficie,
                onTap: _trocarLider,
                child: Row(
                  children: [
                    const Icon(Icons.person_outline,
                        color: AppColors.textoSuave),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        _lider ?? 'Toque para digitar seu nome',
                        style: _lider == null
                            ? AppText.corpo(18, cor: AppColors.textoSuave)
                            : AppText.titulo(22),
                      ),
                    ),
                    Text(_lider == null ? 'DIGITAR' : 'TROCAR',
                        style: AppText.rotulo(cor: AppColors.primaria)),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Text('TURNO DE HOJE', style: AppText.rotulo()),
              const SizedBox(height: 10),
              _OpcaoPeriodo(
                periodo: Periodo.dia,
                icone: Icons.wb_sunny_outlined,
                horario: '08:00 → 20:00',
                selecionado: _periodo == Periodo.dia,
                onTap: () => setState(() => _periodo = Periodo.dia),
              ),
              const SizedBox(height: 12),
              _OpcaoPeriodo(
                periodo: Periodo.noite,
                icone: Icons.nightlight_outlined,
                horario: '20:00 → 08:00',
                selecionado: _periodo == Periodo.noite,
                onTap: () => setState(() => _periodo = Periodo.noite),
              ),
              const SizedBox(height: 16),
              Text(
                _periodo == sugerido
                    ? 'São ${formatarHora(_agora)}, então o app já marcou o '
                        '${_periodo.nome.toLowerCase()}. É só confirmar.'
                    : 'Você trocou para o ${_periodo.nome.toLowerCase()}.',
                style: AppText.corpo(16, cor: AppColors.textoSuave),
              ),
              const Spacer(),
              BotaoPrimario(
                texto: 'Entrar no pátio',
                icone: Icons.arrow_forward,
                iconeDepois: true,
                onPressed: _lider == null ? null : _entrar,
              ),
              const SizedBox(height: 14),
              Center(
                child: Text.rich(
                  TextSpan(
                    style: AppText.corpo(15, cor: AppColors.textoSuave),
                    children: [
                      const TextSpan(text: 'O relatório sai com a data de '),
                      TextSpan(
                        text: dataCurta,
                        style: AppText.corpo(15),
                      ),
                      TextSpan(
                        text: _periodo == Periodo.noite
                            ? ',\nmesmo se for gerado depois da meia-noite.'
                            : '.',
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OpcaoPeriodo extends StatelessWidget {
  const _OpcaoPeriodo({
    required this.periodo,
    required this.icone,
    required this.horario,
    required this.selecionado,
    required this.onTap,
  });

  final Periodo periodo;
  final IconData icone;
  final String horario;
  final bool selecionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cor = selecionado ? AppColors.primaria : AppColors.textoSuave;
    return Cartao(
      selecionado: selecionado,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
      child: Row(
        children: [
          Icon(icone, color: cor, size: 30),
          const SizedBox(width: 28),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(periodo.nome,
                    style: AppText.titulo(24,
                        cor: selecionado
                            ? AppColors.primaria
                            : AppColors.texto)),
                const SizedBox(height: 4),
                Text(horario,
                    style: AppText.mono(17,
                        cor: selecionado
                            ? AppColors.texto
                            : AppColors.textoSuave)),
              ],
            ),
          ),
          Icon(
            selecionado ? Icons.check_circle : Icons.circle_outlined,
            color: selecionado ? AppColors.primaria : AppColors.cardBorda,
            size: 32,
          ),
        ],
      ),
    );
  }
}
