import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Cores do guia de bolso do SP06: fundo cinza bem claro, cartões brancos,
/// azul-marinho como cor principal, verde-água de destaque e vermelho
/// para alertas. Tema claro para enxergar bem no sol.
abstract final class AppColors {
  static const fundo = Color(0xFFEEF1F6);
  static const card = Color(0xFFFFFFFF);
  static const cardBorda = Color(0xFFDCE2EB);
  static const superficie = Color(0xFFF3F5F9);

  /// Azul-marinho do guia (cabeçalho "Guia do pátio").
  static const primaria = Color(0xFF0B2A5B);
  static const primariaFundo = Color(0xFFE6ECF7);
  static const sobrePrimaria = Color(0xFFFFFFFF);

  /// Verde-água do guia (tons de destaque e confirmação).
  static const destaque = Color(0xFF1C9C8D);

  static const alerta = Color(0xFFC9381E);
  static const alertaFundo = Color(0xFFFCEDEA);
  static const sucesso = Color(0xFF1E8C3A);

  static const texto = Color(0xFF13233F);
  static const textoSuave = Color(0xFF5D6A7E);
}

/// Fontes: títulos em Space Grotesk, texto em Work Sans,
/// números e rótulos em IBM Plex Mono.
abstract final class AppText {
  static TextStyle titulo(double tamanho, {Color cor = AppColors.texto}) =>
      GoogleFonts.spaceGrotesk(
        fontSize: tamanho,
        fontWeight: FontWeight.w700,
        color: cor,
        height: 1.1,
      );

  static TextStyle corpo(
    double tamanho, {
    Color cor = AppColors.texto,
    FontWeight peso = FontWeight.w400,
  }) =>
      GoogleFonts.workSans(fontSize: tamanho, color: cor, fontWeight: peso);

  static TextStyle mono(
    double tamanho, {
    Color cor = AppColors.texto,
    FontWeight peso = FontWeight.w400,
  }) =>
      GoogleFonts.ibmPlexMono(fontSize: tamanho, color: cor, fontWeight: peso);

  /// Rótulo pequeno em caixa alta, ex.: "LÍDER DE PÁTIO".
  static TextStyle rotulo(
          {Color cor = AppColors.textoSuave, double tamanho = 12}) =>
      GoogleFonts.ibmPlexMono(
        fontSize: tamanho,
        color: cor,
        letterSpacing: 1.2,
        fontWeight: FontWeight.w600,
      );
}

/// Barra de status com ícones escuros (tema claro).
const estiloBarras = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarColor: AppColors.fundo,
  systemNavigationBarIconBrightness: Brightness.dark,
);

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: GoogleFonts.workSans().fontFamily,
    brightness: Brightness.light,
    scaffoldBackgroundColor: AppColors.fundo,
    colorScheme: const ColorScheme.light(
      primary: AppColors.primaria,
      onPrimary: AppColors.sobrePrimaria,
      secondary: AppColors.destaque,
      onSecondary: AppColors.sobrePrimaria,
      error: AppColors.alerta,
      surface: AppColors.card,
      onSurface: AppColors.texto,
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.texto,
      displayColor: AppColors.texto,
    ),
    dialogTheme: const DialogThemeData(backgroundColor: AppColors.card),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.card,
      showDragHandle: true,
      dragHandleColor: AppColors.cardBorda,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.primaria,
      behavior: SnackBarBehavior.floating,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.superficie,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.cardBorda),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.cardBorda),
      ),
    ),
  );
}
