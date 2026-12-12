import 'package:go_router/go_router.dart';

import '../features/chegada/atraso_screen.dart';
import '../features/chegada/chegadas_screen.dart';
import '../features/contatos/contatos_screen.dart';
import '../features/disposicao/disposicao_screen.dart';
import '../features/ocorrencias/ocorrencias_screen.dart';
import '../features/relatorio/relatorio_screen.dart';
import '../features/inicio/inicio_screen.dart';
import '../features/jornada/entrada_screen.dart';
import '../features/patio/patio_screen.dart';
import '../features/saida/saida_screen.dart';
import '../features/turno/turnos_screen.dart';

/// Rotas do app. Se já existe jornada em andamento, abre direto no Início.
GoRouter criarRouter({required bool temJornada}) => GoRouter(
      initialLocation: temJornada ? '/inicio' : '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const EntradaScreen()),
        GoRoute(path: '/inicio', builder: (_, _) => const InicioScreen()),
        GoRoute(path: '/turnos', builder: (_, _) => const TurnosScreen()),
        GoRoute(
          path: '/chegada/:turno',
          builder: (_, state) =>
              ChegadasScreen(turnoId: state.pathParameters['turno']!),
        ),
        GoRoute(
          path: '/chegada/:turno/atraso/:linha',
          builder: (_, state) => AtrasoScreen(
            turnoId: state.pathParameters['turno']!,
            linha: state.pathParameters['linha']!,
          ),
        ),
        GoRoute(
          path: '/saida/:janela',
          builder: (_, state) =>
              SaidaScreen(janelaId: state.pathParameters['janela']!),
        ),
        GoRoute(path: '/patio', builder: (_, _) => const PatioScreen()),
        GoRoute(
          path: '/patio/:janela',
          builder: (_, state) =>
              PatioScreen(janelaId: state.pathParameters['janela']),
        ),
        GoRoute(
            path: '/disposicao',
            builder: (_, _) => const DisposicaoScreen()),
        GoRoute(
            path: '/ocorrencias',
            builder: (_, _) => const OcorrenciasScreen()),
        GoRoute(
            path: '/contatos', builder: (_, _) => const ContatosScreen()),
        GoRoute(
            path: '/relatorio', builder: (_, _) => const RelatorioScreen()),
      ],
    );
