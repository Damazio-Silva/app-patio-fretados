import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/hora.dart';
import '../../core/turno_logic.dart';
import '../../data/guia.dart';
import '../../widgets/componentes.dart';
import '../../widgets/tela_base.dart';
import '../jornada/jornada_controller.dart';
import 'acoes_patio.dart';
import 'patio_controller.dart';
import 'resumo_patio.dart';

/// Janela que faz mais sentido mostrar agora: a aberta, senão a que já
/// tem ônibus no pátio, senão a próxima, senão a última.
Janela janelaDoMomento(
    Guia guia, Jornada jornada, DateTime agora, EstadoPatio patio) {
  final janelas = guia.janelasDo(jornada.periodo);
  bool aberta(Janela j) => !patio.finalizadas.containsKey(j.id);

  final ativa = janelas
      .where((j) => aberta(j) && janelaAtiva(j, jornada.inicio, agora))
      .firstOrNull;
  if (ativa != null) return ativa;

  final comOnibus = janelas.where((j) {
    if (!aberta(j)) return false;
    return resumoDoPatio(j, patio).noPatio.isNotEmpty;
  }).firstOrNull;
  if (comOnibus != null) return comOnibus;

  final proxima = janelas
      .where((j) =>
          aberta(j) && periodoAtivo(j, jornada.inicio).inicio.isAfter(agora))
      .firstOrNull;
  return proxima ?? janelas.last;
}

/// Tela 11 · Pátio ao vivo (+ 12 aviso de 30 min, + 13 finalizar saída).
class PatioScreen extends ConsumerStatefulWidget {
  const PatioScreen({super.key, this.janelaId});

  /// Null = escolher sozinho a janela do momento.
  final String? janelaId;

  @override
  ConsumerState<PatioScreen> createState() => _PatioScreenState();
}

class _PatioScreenState extends ConsumerState<PatioScreen> {
  String? _janelaId;
  String _busca = '';

  @override
  void initState() {
    super.initState();
    _janelaId = widget.janelaId;
  }

  @override
  Widget build(BuildContext context) {
    final agora =
        ref.watch(agoraProvider).value ?? ref.read(relogioProvider)();

    return ComGuia(builder: (context, guia, jornada) {
      final janela = _janelaId != null
          ? guia.janelas.firstWhere((j) => j.id == _janelaId)
          : janelaDoMomento(guia, jornada, agora, ref.watch(patioProvider));
      final resumo = observarResumo(ref, janela);
      final saida = janela.saidaPrincipal;
      final horaSaida = naJornada(saida.inicio, jornada.inicio);
      final minutos = horaSaida.difference(agora).inMinutes;

      final busca = _busca.trim().toLowerCase();
      bool combina(VagaLinha l) =>
          busca.isEmpty ||
          l.linha.contains(busca) ||
          l.bairro.toLowerCase().contains(busca) ||
          (l.cidade?.toLowerCase().contains(busca) ?? false);

      final naoChegaram = resumo.naoChegaram.where(combina).toList();
      final noPatio = resumo.noPatio.where((i) => combina(i.linha)).toList();
      final janelasPeriodo = guia.janelasDo(jornada.periodo);

      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Cabecalho(
                rotulo: '${saida.turno} · SAÍDA ${saida.inicio}',
                titulo: 'Pátio ao vivo',
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: [
                    _SeletorJanela(
                      janelas: janelasPeriodo,
                      selecionada: janela.id,
                      onTap: (id) => setState(() => _janelaId = id),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _Contador(
                            numero: resumo.noPatio.length,
                            rotulo: 'NO PÁTIO',
                            cor: AppColors.sucesso),
                        const SizedBox(width: 10),
                        _Contador(
                            numero: resumo.naoChegaram.length,
                            rotulo: 'FALTAM',
                            cor: AppColors.alerta,
                            destaque: resumo.naoChegaram.isNotEmpty),
                        const SizedBox(width: 10),
                        _Contador(
                            numero: resumo.sairam,
                            rotulo: 'SAÍRAM',
                            cor: AppColors.textoSuave),
                      ],
                    ),
                    if (!resumo.finalizada &&
                        resumo.naoChegaram.isNotEmpty &&
                        minutos <= 40) ...[
                      const SizedBox(height: 14),
                      _CartaoAviso(
                        minutos: minutos,
                        faltam: resumo.naoChegaram.length,
                        onAvisar: () => _mostrarAviso(
                            context, janela, resumo.naoChegaram),
                      ),
                    ],
                    if (resumo.finalizada) ...[
                      const SizedBox(height: 14),
                      _CartaoFinalizada(
                        finalizacao: resumo.finalizacao!,
                        onReabrir: () => ref
                            .read(patioProvider.notifier)
                            .reabrir(janela.id),
                      ),
                    ] else ...[
                      const SizedBox(height: 14),
                      TextField(
                        onChanged: (v) => setState(() => _busca = v),
                        keyboardType: TextInputType.text,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search,
                              color: AppColors.textoSuave),
                          hintText: 'Buscar linha… ex: 5083',
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (naoChegaram.isNotEmpty) ...[
                        Text('NÃO CHEGARAM · ${naoChegaram.length}',
                            style: AppText.rotulo(cor: AppColors.alerta)),
                        const SizedBox(height: 10),
                        for (final (grupo, linhas) in janela.separarPorGrupo(
                            naoChegaram, (l) => l.linha)) ...[
                          CabecalhoEmpresa(
                              grupo: grupo,
                              contagem: 'faltam ${linhas.length}'),
                          for (final l in linhas)
                            _ItemLinha(
                              selo: _Selo.guia(l.vaga),
                              linha: l,
                              subtitulo: l.destino,
                              corBorda:
                                  AppColors.alerta.withValues(alpha: 0.5),
                              onTap: () =>
                                  conferirVaga(context, ref, resumo, l),
                            ),
                        ],
                        const SizedBox(height: 12),
                      ],
                      Text('NO PÁTIO · ${noPatio.length}',
                          style: AppText.rotulo()),
                      const SizedBox(height: 10),
                      if (noPatio.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text('Nenhum ônibus registrado ainda.',
                              style: AppText.corpo(15,
                                  cor: AppColors.textoSuave)),
                        ),
                      for (final (grupo, itens) in janela.separarPorGrupo(
                          noPatio, (i) => i.linha.linha)) ...[
                        CabecalhoEmpresa(
                          grupo: grupo,
                          contagem: '${itens.length} de ${grupo.vagas.length}',
                        ),
                        for (final i in itens)
                          _ItemLinha(
                            selo: _Selo.vaga(i.vaga, foraDaVaga: i.foraDaVaga),
                            linha: i.linha,
                            subtitulo: i.foraDaVaga
                                ? '${i.linha.bairro} · vaga da '
                                    '${i.donoDaVaga?.nome ?? 'nenhuma empresa'}'
                                : i.linha.destino,
                            hora: formatarHora(i.hora),
                            corEmpresa:
                                i.foraDaVaga ? null : grupo.transportadora.cor,
                            corBorda: i.foraDaVaga
                                ? AppColors.alerta.withValues(alpha: 0.6)
                                : null,
                            onTap: () =>
                                conferirVaga(context, ref, resumo, i.linha),
                          ),
                      ],
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
              if (!resumo.finalizada)
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                  decoration: const BoxDecoration(
                    border:
                        Border(top: BorderSide(color: AppColors.cardBorda)),
                  ),
                  child: BotaoPrimario(
                    texto: 'Finalizar saída do ${saida.turno}',
                    icone: Icons.check,
                    onPressed: () => _finalizar(context, janela, resumo),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }

  void _mostrarAviso(
      BuildContext context, Janela janela, List<VagaLinha> naoChegaram) {
    final texto = textoAviso(janela: janela, naoChegaram: naoChegaram);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _PopupAviso(texto: texto),
    );
  }

  Future<void> _finalizar(
      BuildContext context, Janela janela, ResumoPatio resumo) async {
    final registrar = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PopupFinalizar(naoChegaram: resumo.naoChegaram),
    );
    if (registrar == null) return;
    await ref.read(patioProvider.notifier).finalizar(
          janelaId: janela.id,
          turno: janela.saidaPrincipal.turno,
          sairam: [for (final i in resumo.noPatio) i.linha.linha],
          naoVieram: [for (final l in resumo.naoChegaram) l.linha],
          registrarOcorrencia: registrar,
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Saída do ${janela.saidaPrincipal.turno} finalizada. '
          'Pátio zerado.'),
    ));
    context.go('/inicio');
  }
}

class _SeletorJanela extends StatelessWidget {
  const _SeletorJanela({
    required this.janelas,
    required this.selecionada,
    required this.onTap,
  });

  final List<Janela> janelas;
  final String selecionada;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final j in janelas)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(
                    '${j.saidaPrincipal.turno} · ${j.saidaPrincipal.inicio}'),
                selected: j.id == selecionada,
                onSelected: (_) => onTap(j.id),
                showCheckmark: false,
                labelStyle: AppText.mono(13,
                    cor: j.id == selecionada
                        ? AppColors.sobrePrimaria
                        : AppColors.textoSuave,
                    peso: FontWeight.w600),
                selectedColor: AppColors.primaria,
                backgroundColor: AppColors.card,
                side: const BorderSide(color: AppColors.cardBorda),
                shape: const StadiumBorder(),
              ),
            ),
        ],
      ),
    );
  }
}

class _Contador extends StatelessWidget {
  const _Contador({
    required this.numero,
    required this.rotulo,
    required this.cor,
    this.destaque = false,
  });

  final int numero;
  final String rotulo;
  final Color cor;
  final bool destaque;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Cartao(
        corBorda: destaque ? AppColors.alerta.withValues(alpha: 0.6) : null,
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            Text('$numero',
                style: AppText.mono(32, cor: cor, peso: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(rotulo, style: AppText.rotulo(tamanho: 11)),
          ],
        ),
      ),
    );
  }
}

class _CartaoAviso extends StatelessWidget {
  const _CartaoAviso({
    required this.minutos,
    required this.faltam,
    required this.onAvisar,
  });

  final int minutos;
  final int faltam;
  final VoidCallback onAvisar;

  @override
  Widget build(BuildContext context) {
    final titulo = minutos > 0
        ? 'Faltam $minutos min para a saída'
        : 'Já é hora da saída';
    return Cartao(
      cor: AppColors.alertaFundo,
      corBorda: AppColors.alerta.withValues(alpha: 0.6),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          const Icon(Icons.schedule, color: AppColors.alerta),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: AppText.titulo(17, cor: AppColors.alerta)),
                const SizedBox(height: 2),
                Text(
                  faltam == 1
                      ? '1 linha ainda não chegou'
                      : '$faltam linhas ainda não chegaram',
                  style: AppText.corpo(14, cor: AppColors.textoSuave),
                ),
              ],
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.alerta,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: onAvisar,
            child: Text('AVISAR',
                style: AppText.mono(13,
                    cor: AppColors.sobrePrimaria, peso: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _CartaoFinalizada extends StatelessWidget {
  const _CartaoFinalizada({required this.finalizacao, required this.onReabrir});

  final Finalizacao finalizacao;
  final VoidCallback onReabrir;

  @override
  Widget build(BuildContext context) {
    final f = finalizacao;
    return Cartao(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Saída do ${f.turno} finalizada às ${formatarHora(f.hora)}',
              style: AppText.titulo(18)),
          const SizedBox(height: 6),
          Text(
            f.naoVieram.isEmpty
                ? 'Todas as linhas saíram.'
                : 'Não vieram: ${f.naoVieram.join(', ')}'
                    '${f.registrarOcorrencia ? ' (no relatório)' : ''}',
            style: AppText.corpo(15, cor: AppColors.textoSuave),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: onReabrir,
            child: Text('Desfazer finalização',
                style: AppText.corpo(15, cor: AppColors.primaria)),
          ),
        ],
      ),
    );
  }
}

/// Selo à esquerda do item: "GUIA 4" (cinza) ou "VAGA 6" (cor).
class _Selo extends StatelessWidget {
  const _Selo.guia(this.numero)
      : rotulo = 'GUIA',
        cor = AppColors.superficie,
        corTexto = AppColors.textoSuave;

  const _Selo.vaga(this.numero, {required bool foraDaVaga})
      : rotulo = 'VAGA',
        cor = foraDaVaga ? AppColors.alerta : AppColors.primaria,
        corTexto = AppColors.sobrePrimaria;

  final int numero;
  final String rotulo;
  final Color cor;
  final Color corTexto;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      height: 58,
      decoration:
          BoxDecoration(color: cor, borderRadius: BorderRadius.circular(8)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(rotulo, style: AppText.mono(11, cor: corTexto)),
          Text('$numero', style: AppText.titulo(22, cor: corTexto)),
        ],
      ),
    );
  }
}

class _ItemLinha extends StatelessWidget {
  const _ItemLinha({
    required this.selo,
    required this.linha,
    required this.subtitulo,
    required this.onTap,
    this.hora,
    this.corBorda,
    this.corEmpresa,
  });

  final Widget selo;
  final VagaLinha linha;
  final String subtitulo;
  final String? hora;
  final Color? corBorda;

  /// Pinta o cartão com um tom leve da cor da transportadora.
  final Color? corEmpresa;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Cartao(
        corBorda: corBorda ?? corEmpresa?.withValues(alpha: 0.55),
        cor: corEmpresa == null
            ? null
            : Color.alphaBlend(
                corEmpresa!.withValues(alpha: 0.12), AppColors.card),
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            selo,
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(linha.linha, style: AppText.titulo(20)),
                  const SizedBox(height: 2),
                  Text(subtitulo,
                      style: AppText.corpo(14, cor: AppColors.textoSuave),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            if (hora != null) ...[
              const SizedBox(width: 8),
              Text(hora!, style: AppText.mono(15, cor: AppColors.textoSuave)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Pop-up 12 · Aviso de 30 minutos (texto para o grupo do SP06).
class _PopupAviso extends StatelessWidget {
  const _PopupAviso({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('AVISO DE 30 MINUTOS',
                style: AppText.rotulo(cor: AppColors.alerta)),
            const SizedBox(height: 6),
            Text('Mandar no grupo do SP06', style: AppText.titulo(24)),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.4),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.fundo,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorda),
              ),
              child: SingleChildScrollView(
                child: SelectableText(texto, style: AppText.corpo(15)),
              ),
            ),
            const SizedBox(height: 16),
            BotaoPrimario(
              texto: 'Copiar texto',
              icone: Icons.copy,
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: texto));
                if (!context.mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Texto copiado. Cole no grupo do SP06.')));
              },
            ),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Fechar',
                    style: AppText.corpo(17, cor: AppColors.textoSuave)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pop-up 13 · Finalizar saída. Devolve se as linhas que não vieram
/// entram no relatório (null = cancelou).
class _PopupFinalizar extends StatefulWidget {
  const _PopupFinalizar({required this.naoChegaram});

  final List<VagaLinha> naoChegaram;

  @override
  State<_PopupFinalizar> createState() => _PopupFinalizarState();
}

class _PopupFinalizarState extends State<_PopupFinalizar> {
  bool _registrar = true;

  @override
  Widget build(BuildContext context) {
    final faltam = widget.naoChegaram;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              faltam.isEmpty
                  ? 'TODAS AS LINHAS VIERAM'
                  : 'FALTOU ${faltam.length} ${faltam.length == 1 ? 'LINHA' : 'LINHAS'}',
              style: AppText.rotulo(
                  cor: faltam.isEmpty ? AppColors.primaria : AppColors.alerta),
            ),
            const SizedBox(height: 6),
            Text(
                faltam.isEmpty ? 'Finalizar a saída?' : 'Finalizar assim mesmo?',
                style: AppText.titulo(26)),
            const SizedBox(height: 16),
            if (faltam.isNotEmpty) ...[
              ConstrainedBox(
                constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.3),
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final l in faltam)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Cartao(
                          cor: AppColors.alertaFundo,
                          corBorda: AppColors.alerta.withValues(alpha: 0.6),
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              const Icon(Icons.circle,
                                  size: 10, color: AppColors.alerta),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(l.linha, style: AppText.titulo(18)),
                                    Text(
                                        '${l.destino} · ${l.transportadora.nome}',
                                        style: AppText.corpo(13,
                                            cor: AppColors.textoSuave),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis),
                                  ],
                                ),
                              ),
                              Text('NÃO VEIO',
                                  style: AppText.mono(12,
                                      cor: AppColors.alerta)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Material(
                color: AppColors.superficie,
                borderRadius: BorderRadius.circular(14),
                child: CheckboxListTile(
                  value: _registrar,
                  onChanged: (v) => setState(() => _registrar = v ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: AppColors.primaria,
                  checkColor: AppColors.sobrePrimaria,
                  title: Text.rich(TextSpan(children: [
                    TextSpan(
                        text: 'Registrar como ocorrência',
                        style: AppText.corpo(15)),
                    TextSpan(
                        text: ' — entra no relatório do turno',
                        style: AppText.corpo(15, cor: AppColors.textoSuave)),
                  ])),
                ),
              ),
            ] else
              Text('O pátio desta janela vai ser zerado.',
                  style: AppText.corpo(16, cor: AppColors.textoSuave)),
            const SizedBox(height: 20),
            BotaoPrimario(
              texto: 'Finalizar e zerar o pátio',
              onPressed: () =>
                  Navigator.pop(context, faltam.isNotEmpty && _registrar),
            ),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Cancelar',
                    style: AppText.corpo(17, cor: AppColors.textoSuave)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
