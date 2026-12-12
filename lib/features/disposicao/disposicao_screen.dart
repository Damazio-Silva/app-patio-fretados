import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../data/guia.dart';
import '../../widgets/componentes.dart';
import '../../widgets/tela_base.dart';
import '../jornada/jornada_controller.dart';
import '../patio/patio_controller.dart';
import '../patio/patio_screen.dart';

/// Tela 14 · Disposição das vagas: quais vagas cada transportadora
/// ocupa em cada janela (T1–T5 = turno que sai na janela).
class DisposicaoScreen extends ConsumerStatefulWidget {
  const DisposicaoScreen({super.key});

  @override
  ConsumerState<DisposicaoScreen> createState() => _DisposicaoScreenState();
}

class _DisposicaoScreenState extends ConsumerState<DisposicaoScreen> {
  String? _janelaId;

  @override
  Widget build(BuildContext context) {
    final agora =
        ref.watch(agoraProvider).value ?? ref.read(relogioProvider)();

    return ComGuia(builder: (context, guia, jornada) {
      // Uma aba por turno, na ordem T1..T5, apontando para a janela
      // em que aquele turno sai.
      final abas = <String, Janela>{};
      for (final t in guia.turnos) {
        final j = guia.janelas
            .where((j) => j.saidaPrincipal.turno == t.id)
            .firstOrNull;
        if (j != null) abas[t.id] = j;
      }
      final janela = _janelaId != null
          ? guia.janelas.firstWhere((j) => j.id == _janelaId)
          : janelaDoMomento(guia, jornada, agora, ref.watch(patioProvider));
      final grupos = janela.grupos;

      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const Cabecalho(
                rotulo: 'DISPOSIÇÃO DAS VAGAS',
                titulo: 'Quem para onde',
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final MapEntry(key: turno, value: j)
                            in abas.entries)
                          ChoiceChip(
                            label: Text(turno),
                            selected: j.id == janela.id,
                            showCheckmark: false,
                            onSelected: (_) =>
                                setState(() => _janelaId = j.id),
                            labelStyle: AppText.mono(15,
                                cor: j.id == janela.id
                                    ? AppColors.sobrePrimaria
                                    : AppColors.textoSuave,
                                peso: FontWeight.w700),
                            selectedColor: AppColors.primaria,
                            backgroundColor: AppColors.card,
                            side: const BorderSide(color: AppColors.cardBorda),
                            shape: const StadiumBorder(),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Cartao(
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('JANELA ${janela.inicio} – ${janela.fim}',
                              style: AppText.mono(17,
                                  cor: AppColors.primaria,
                                  peso: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(janela.descricao,
                              style: AppText.corpo(15,
                                  cor: AppColors.textoSuave)),
                          const Divider(
                              height: 28, color: AppColors.cardBorda),
                          Row(
                            children: [
                              const SizedBox(width: 22),
                              Expanded(
                                  child: Text('TRANSPORTADORA',
                                      style: AppText.rotulo(tamanho: 11))),
                              Text('VAGAS', style: AppText.rotulo(tamanho: 11)),
                              const SizedBox(width: 16),
                              SizedBox(
                                width: 52,
                                child: Text('SAÍDA',
                                    textAlign: TextAlign.right,
                                    style: AppText.rotulo(tamanho: 11)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          for (final (i, g) in grupos.indexed) ...[
                            _LinhaGrupo(
                              grupo: g,
                              onTap: () => _verLinhas(context, janela, g),
                            ),
                            if (i < grupos.length - 1)
                              const Divider(
                                  height: 1, color: AppColors.cardBorda),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('Toque numa transportadora para ver as linhas.',
                        style: AppText.corpo(13, cor: AppColors.textoSuave)),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: const BoxDecoration(
                        color: AppColors.card,
                        border: Border(
                            left: BorderSide(
                                color: AppColors.primaria, width: 3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('SAÍDA EM FILA INDIANA', style: AppText.rotulo()),
                          const SizedBox(height: 8),
                          Text(guia.ordemSaida, style: AppText.mono(19)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: BotaoContorno(
                  texto: 'Ver quem já está no pátio',
                  onPressed: () => context.push('/patio/${janela.id}'),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  void _verLinhas(BuildContext context, Janela janela, GrupoVagas grupo) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PopupLinhas(janela: janela, grupo: grupo),
    );
  }
}

/// Pop-up com todas as linhas da transportadora, em letra grande e sem
/// cortar o nome do bairro ou da cidade (como no guia de bolso).
class _PopupLinhas extends StatelessWidget {
  const _PopupLinhas({required this.janela, required this.grupo});

  final Janela janela;
  final GrupoVagas grupo;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      'SAÍDA ${janela.saidaPrincipal.turno} · '
                      '${grupo.horariosSaida}',
                      style: AppText.rotulo()),
                  CabecalhoEmpresa(
                      grupo: grupo, contagem: '${grupo.vagas.length} linhas'),
                ],
              ),
            ),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                itemCount: grupo.vagas.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: AppColors.cardBorda),
                itemBuilder: (_, i) {
                  final v = grupo.vagas[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 34,
                          child: Text('${v.vaga}',
                              style:
                                  AppText.titulo(20, cor: AppColors.primaria)),
                        ),
                        SizedBox(
                          width: 70,
                          child: Text(v.linha, style: AppText.titulo(22)),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(v.bairro,
                                  style: AppText.corpo(17,
                                      peso: FontWeight.w700)),
                              if (v.cidade != null)
                                Text(v.cidade!,
                                    style: AppText.corpo(15,
                                        cor: AppColors.textoSuave,
                                        peso: FontWeight.w600)),
                              if (v.aprendiz)
                                Text('APRENDIZ',
                                    style: AppText.mono(12,
                                        cor: AppColors.alerta)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('${v.saida}',
                            style: AppText.mono(16, peso: FontWeight.w700)),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
              child: BotaoContorno(
                texto: 'Fechar',
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LinhaGrupo extends StatelessWidget {
  const _LinhaGrupo({
    required this.grupo,
    required this.onTap,
  });

  final GrupoVagas grupo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                      color: grupo.transportadora.cor, shape: BoxShape.circle),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(grupo.nome,
                      style: AppText.titulo(16),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
                Text(grupo.faixaVagas,
                    style: AppText.titulo(19, cor: AppColors.primaria)),
                const SizedBox(width: 16),
                SizedBox(
                  width: 52,
                  child: Text(
                    grupo.horariosSaida.split(' · ').first,
                    textAlign: TextAlign.right,
                    style: AppText.mono(15, cor: AppColors.textoSuave),
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textoSuave),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
