import '../../data/guia.dart';
import 'patio_controller.dart';

/// Uma linha que está no pátio agora.
class ItemPatio {
  const ItemPatio({
    required this.linha,
    required this.vaga,
    required this.hora,
    required this.grupo,
    required this.donoDaVaga,
  });

  final VagaLinha linha;

  /// Vaga onde o líder conferiu que o ônibus está.
  final int vaga;

  /// Hora em que foi conferido no pátio.
  final DateTime hora;

  /// Transportadora (grupo do guia) da linha.
  final GrupoVagas grupo;

  /// Transportadora dona da vaga em que ele está (null = vaga sem dono).
  final GrupoVagas? donoDaVaga;

  /// Está fora das vagas da própria transportadora?
  /// Qualquer vaga da faixa da empresa conta como certa.
  bool get foraDaVaga => !grupo.contem(vaga);
}

/// Situação do pátio numa janela de saída: quem está, quem falta, quem saiu.
class ResumoPatio {
  const ResumoPatio({
    required this.janela,
    required this.noPatio,
    required this.naoChegaram,
    required this.finalizacao,
  });

  final Janela janela;
  final List<ItemPatio> noPatio;
  final List<VagaLinha> naoChegaram;
  final Finalizacao? finalizacao;

  bool get finalizada => finalizacao != null;
  int get sairam => finalizacao?.sairam.length ?? 0;

  /// Vagas ocupadas → linha (para marcar na grade da tela 10).
  Map<int, String> get vagasOcupadas =>
      {for (final i in noPatio) i.vaga: i.linha.linha};

  /// Item no pátio de uma linha, se estiver lá.
  ItemPatio? itemDa(String linha) =>
      noPatio.where((i) => i.linha.linha == linha).firstOrNull;
}

/// Monta o pátio de uma janela a partir das vagas conferidas.
///
/// Uma linha está no pátio quando o líder confirmou em qual vaga ela está
/// (telas 09–11). Depois de finalizar a saída, o pátio fica zerado.
ResumoPatio resumoDoPatio(Janela janela, EstadoPatio patio) {
  final finalizacao = patio.finalizadas[janela.id];
  if (finalizacao != null) {
    return ResumoPatio(
      janela: janela,
      noPatio: const [],
      naoChegaram: const [],
      finalizacao: finalizacao,
    );
  }

  final noPatio = <ItemPatio>[];
  final naoChegaram = <VagaLinha>[];
  for (final linha in janela.vagas) {
    final posicao = patio.posicoes[chavePatio(janela.id, linha.linha)];
    if (posicao == null) {
      naoChegaram.add(linha);
    } else {
      noPatio.add(ItemPatio(
        linha: linha,
        vaga: posicao.vaga,
        hora: posicao.hora,
        grupo: janela.grupoDaLinha(linha.linha),
        donoDaVaga: janela.grupoDaVaga(posicao.vaga),
      ));
    }
  }
  return ResumoPatio(
    janela: janela,
    noPatio: noPatio,
    naoChegaram: naoChegaram,
    finalizacao: null,
  );
}

/// Texto do aviso para o grupo do SP06 (tela 12).
///
/// Uma empresa por bloco, com a bolinha da cor dela, e as linhas embaixo
/// (`*` vira negrito no WhatsApp):
///
///     ⚠️ *Pátio SP06 · Saída T1 16:15*
///     Estas linhas ainda não chegaram ao pátio:
///
///     🟠 *Gatti*
///     7707 Parque Suburbano/Itapevi
String textoAviso({
  required Janela janela,
  required List<VagaLinha> naoChegaram,
}) {
  final saida = janela.saidaPrincipal;
  final b = StringBuffer()
    ..writeln('⚠️ *Pátio SP06 · Saída ${saida.turno} ${saida.inicio}*')
    ..write('Estas linhas ainda não chegaram ao pátio:');
  for (final (grupo, linhas)
      in janela.separarPorGrupo(naoChegaram, (l) => l.linha)) {
    b
      ..writeln()
      ..writeln()
      ..write('${grupo.transportadora.emoji} *${grupo.nome}*');
    for (final l in linhas) {
      b
        ..writeln()
        ..write('${l.linha} ${l.bairro}'
            '${l.cidade == null ? '' : '/${l.cidade}'}');
    }
  }
  return b.toString();
}

/// Chave das vagas conferidas: "janela|linha".
String chavePatio(String janelaId, String linha) => '$janelaId|$linha';
