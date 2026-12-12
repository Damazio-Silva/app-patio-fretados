import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app/theme.dart';

/// Botão grande verde-água (ex.: "Entrar no pátio").
class BotaoPrimario extends StatelessWidget {
  const BotaoPrimario({
    super.key,
    required this.texto,
    required this.onPressed,
    this.icone,
    this.iconeDepois = false,
  });

  final String texto;
  final VoidCallback? onPressed;
  final IconData? icone;

  /// Ícone depois do texto (seta) em vez de antes (check).
  final bool iconeDepois;

  @override
  Widget build(BuildContext context) {
    final icon = icone == null
        ? null
        : Icon(icone,
            color: onPressed == null
                ? AppColors.textoSuave
                : AppColors.sobrePrimaria,
            size: 26);
    return SizedBox(
      width: double.infinity,
      height: 68,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaria,
          disabledBackgroundColor: AppColors.superficie,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null && !iconeDepois) ...[icon, const SizedBox(width: 12)],
            Text(
              texto,
              style: AppText.titulo(20,
                  cor: onPressed == null
                      ? AppColors.textoSuave
                      : AppColors.sobrePrimaria),
            ),
            if (icon != null && iconeDepois) ...[const SizedBox(width: 12), icon],
          ],
        ),
      ),
    );
  }
}

/// Botão contornado (ex.: "Encerrar jornada", "Abrir no WhatsApp").
class BotaoContorno extends StatelessWidget {
  const BotaoContorno({
    super.key,
    required this.texto,
    required this.onPressed,
    this.icone,
    this.cor = AppColors.texto,
  });

  final String texto;
  final VoidCallback? onPressed;
  final IconData? icone;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    final cor = onPressed == null ? AppColors.textoSuave : this.cor;
    final borda = cor == AppColors.texto || onPressed == null
        ? AppColors.cardBorda
        : cor.withValues(alpha: 0.6);
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: borda),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icone != null) ...[
              Icon(icone, color: cor, size: 22),
              const SizedBox(width: 10),
            ],
            Text(texto, style: AppText.titulo(18, cor: cor)),
          ],
        ),
      ),
    );
  }
}

/// Quadradinho com a casinha que volta para o Início.
class BotaoInicio extends StatelessWidget {
  const BotaoInicio({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.superficie,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.cardBorda),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.go('/inicio'),
        child: const SizedBox(
          width: 56,
          height: 56,
          child: Icon(Icons.home_outlined, color: AppColors.primaria),
        ),
      ),
    );
  }
}

/// Cartão base com borda, usado em listas e menus.
class Cartao extends StatelessWidget {
  const Cartao({
    super.key,
    required this.child,
    this.onTap,
    this.selecionado = false,
    this.corBorda,
    this.cor,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool selecionado;
  final Color? corBorda;
  final Color? cor;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cor ?? (selecionado ? AppColors.primariaFundo : AppColors.card),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: corBorda ??
              (selecionado ? AppColors.primaria : AppColors.cardBorda),
          width: selecionado ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
