import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/hora.dart';
import '../../data/guia.dart';
import '../../widgets/componentes.dart';
import '../../widgets/tela_base.dart';
import '../jornada/jornada_controller.dart';
import 'ocorrencias_controller.dart';

/// Tela 15 · Ocorrências: o que vai para o relatório e o que é só
/// registro interno.
class OcorrenciasScreen extends ConsumerWidget {
  const OcorrenciasScreen({super.key});

  static const _doRelatorio = [
    TipoOcorrencia.caminhao,
    TipoOcorrencia.velocidade,
    TipoOcorrencia.quaseAcidenteTransportador,
    TipoOcorrencia.quaseAcidentePassageiro,
    TipoOcorrencia.motoristaReclamou,
    TipoOcorrencia.outro,
  ];

  static const _internas = [
    TipoOcorrencia.veiculoQuebrou,
    TipoOcorrencia.passageiroPassouMal,
    TipoOcorrencia.linhaNaoChegou,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lista = ref.watch(ocorrenciasProvider);

    return ComGuia(builder: (context, guia, jornada) {
      void abrir(TipoOcorrencia tipo, [Ocorrencia? existente]) =>
          _abrirFormulario(context, ref, guia, tipo, existente);

      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const Cabecalho(
                rotulo: 'OCORRÊNCIAS',
                corRotulo: AppColors.alerta,
                titulo: 'O que aconteceu?',
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  children: [
                    Text('VAI PARA O RELATÓRIO DO TURNO',
                        style: AppText.rotulo()),
                    const SizedBox(height: 10),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.3,
                      children: [
                        for (final t in _doRelatorio)
                          _BotaoTipo(tipo: t, onTap: () => abrir(t)),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text('REGISTRO INTERNO · FORA DO RELATÓRIO',
                        style: AppText.rotulo()),
                    const SizedBox(height: 10),
                    for (final t in _internas)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Cartao(
                          onTap: () => abrir(t),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 16),
                          child: Row(
                            children: [
                              const Icon(Icons.circle,
                                  size: 10, color: AppColors.textoSuave),
                              const SizedBox(width: 14),
                              Text(t.nome, style: AppText.titulo(18)),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),
                    Text('REGISTRADAS NESTA JORNADA · ${lista.length}',
                        style: AppText.rotulo()),
                    const SizedBox(height: 10),
                    if (lista.isEmpty)
                      Text('Nenhuma ocorrência ainda.',
                          style:
                              AppText.corpo(15, cor: AppColors.textoSuave)),
                    for (final o in lista.reversed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Cartao(
                          onTap: () => abrir(o.tipo, o),
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Icon(Icons.circle,
                                  size: 10,
                                  color: o.tipo.noRelatorio
                                      ? AppColors.alerta
                                      : AppColors.textoSuave),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(o.tipo.nome,
                                        style: AppText.titulo(17)),
                                    if (_detalhe(o).isNotEmpty)
                                      Text(_detalhe(o),
                                          style: AppText.corpo(14,
                                              cor: AppColors.textoSuave),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(formatarHora(o.hora),
                                  style: AppText.mono(17,
                                      cor: AppColors.textoSuave)),
                            ],
                          ),
                        ),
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

  static String _detalhe(Ocorrencia o) => [
        o.transportadora,
        if (o.prefixo != null) 'prefixo ${o.prefixo}',
        if (o.motorista != null) 'motorista ${o.motorista}',
        o.descricao,
      ].nonNulls.join(' · ');

  void _abrirFormulario(BuildContext context, WidgetRef ref, Guia guia,
      TipoOcorrencia tipo, Ocorrencia? existente) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _Formulario(
        tipo: tipo,
        existente: existente,
        transportadoras: [
          for (final t in guia.transportadoras.values) t.nome,
        ],
        horaAgora: ref.read(relogioProvider)(),
      ),
    );
  }
}

class _BotaoTipo extends StatelessWidget {
  const _BotaoTipo({required this.tipo, required this.onTap});

  final TipoOcorrencia tipo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final outro = tipo == TipoOcorrencia.outro;
    return Cartao(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(tipo.icone,
              color: outro ? AppColors.textoSuave : AppColors.alerta),
          Text(
            outro ? 'Outro\n(digitar)' : tipo.nome,
            style: AppText.titulo(15,
                cor: outro ? AppColors.textoSuave : AppColors.texto),
            maxLines: 3,
          ),
        ],
      ),
    );
  }
}

/// Formulário da ocorrência (criar ou editar).
class _Formulario extends ConsumerStatefulWidget {
  const _Formulario({
    required this.tipo,
    required this.existente,
    required this.transportadoras,
    required this.horaAgora,
  });

  final TipoOcorrencia tipo;
  final Ocorrencia? existente;
  final List<String> transportadoras;
  final DateTime horaAgora;

  @override
  ConsumerState<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends ConsumerState<_Formulario> {
  late DateTime _hora = widget.existente?.hora ?? widget.horaAgora;
  late String? _transportadora = widget.existente?.transportadora;
  late final _descricao =
      TextEditingController(text: widget.existente?.descricao);
  late final _prefixo = TextEditingController(text: widget.existente?.prefixo);
  late final _motorista =
      TextEditingController(text: widget.existente?.motorista);

  @override
  void dispose() {
    _descricao.dispose();
    _prefixo.dispose();
    _motorista.dispose();
    super.dispose();
  }

  String? _limpo(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _ajustarHora() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_hora),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t == null) return;
    var nova = DateTime(_hora.year, _hora.month, _hora.day, t.hour, t.minute);
    if (nova.isAfter(widget.horaAgora.add(const Duration(minutes: 5)))) {
      nova = nova.subtract(const Duration(days: 1));
    }
    setState(() => _hora = nova);
  }

  Future<void> _salvar() async {
    await ref.read(ocorrenciasProvider.notifier).salvar(Ocorrencia(
          id: widget.existente?.id ??
              DateTime.now().microsecondsSinceEpoch.toString(),
          tipo: widget.tipo,
          hora: _hora,
          descricao: _limpo(_descricao),
          transportadora: _transportadora,
          prefixo: _limpo(_prefixo),
          motorista: _limpo(_motorista),
        ));
    if (mounted) Navigator.pop(context);
  }

  Future<void> _apagar() async {
    await ref
        .read(ocorrenciasProvider.notifier)
        .apagar(widget.existente!.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final tipo = widget.tipo;
    final pedeTexto = tipo == TipoOcorrencia.outro;
    final pedeMotorista = tipo == TipoOcorrencia.quaseAcidenteTransportador;

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tipo.noRelatorio
                    ? 'VAI PARA O RELATÓRIO'
                    : 'REGISTRO INTERNO · FORA DO RELATÓRIO',
                style: AppText.rotulo(
                    cor: tipo.noRelatorio
                        ? AppColors.alerta
                        : AppColors.textoSuave),
              ),
              const SizedBox(height: 6),
              Text(tipo.nome, style: AppText.titulo(24)),
              const SizedBox(height: 16),
              Material(
                color: AppColors.superficie,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _ajustarHora,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('Hora (toque para corrigir)',
                              style: AppText.corpo(15,
                                  cor: AppColors.textoSuave)),
                        ),
                        Text(formatarHora(_hora),
                            style: AppText.mono(26,
                                cor: AppColors.primaria,
                                peso: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
              ),
              if (tipo.pedeVeiculo) ...[
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _transportadora,
                  dropdownColor: AppColors.card,
                  decoration:
                      const InputDecoration(hintText: 'Transportadora'),
                  items: [
                    for (final t in widget.transportadoras)
                      DropdownMenuItem(value: t, child: Text(t)),
                  ],
                  onChanged: (v) => setState(() => _transportadora = v),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _prefixo,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                      hintText: 'Prefixo do ônibus (opcional)'),
                ),
              ],
              if (pedeMotorista) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _motorista,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                      hintText: 'Nome do motorista (opcional)'),
                ),
              ],
              const SizedBox(height: 14),
              if (tipo.sugestoes.isNotEmpty) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in tipo.sugestoes)
                      ActionChip(
                        label: Text(s, style: AppText.corpo(13)),
                        backgroundColor: AppColors.card,
                        side: const BorderSide(color: AppColors.cardBorda),
                        onPressed: () => setState(() => _descricao.text = s),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              TextField(
                controller: _descricao,
                autofocus: pedeTexto,
                onChanged: (_) => setState(() {}),
                minLines: 2,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: pedeTexto
                      ? 'O que aconteceu?'
                      : 'Detalhes (opcional)',
                ),
              ),
              const SizedBox(height: 18),
              BotaoPrimario(
                texto: widget.existente == null
                    ? 'Registrar ocorrência'
                    : 'Salvar alterações',
                onPressed: pedeTexto && _descricao.text.trim().isEmpty
                    ? null
                    : _salvar,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Cancelar',
                        style:
                            AppText.corpo(17, cor: AppColors.textoSuave)),
                  ),
                  if (widget.existente != null)
                    TextButton(
                      onPressed: _apagar,
                      child: Text('Apagar',
                          style: AppText.corpo(17, cor: AppColors.alerta)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
