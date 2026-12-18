import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:google_fonts/google_fonts.dart';
import 'package:treino/app/theme/tokens/tokens.dart';

import 'app_palette.dart';

class AppTheme {
  // ---------------------------------------------------------------------------
  // Private helpers shared by both factories (ADR-LM-010)
  // ---------------------------------------------------------------------------

  static TextTheme _buildTextTheme(AppPalette palette, TextTheme base) {
    final condensed = GoogleFonts.barlowCondensedTextTheme(base);
    return base.copyWith(
      displayLarge: condensed.displayLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
        color: palette.textPrimary,
      ),
      displayMedium: condensed.displayMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
        color: palette.textPrimary,
      ),
      headlineLarge: condensed.headlineLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
        color: palette.textPrimary,
      ),
      headlineMedium: condensed.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
        color: palette.textPrimary,
      ),
      headlineSmall: condensed.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
        color: palette.textPrimary,
      ),
      titleLarge: condensed.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
        color: palette.textPrimary,
      ),
    );
  }

  static InputDecorationTheme _buildInputDecoration(
    AppPalette palette,
    Color errorColor,
  ) {
    return InputDecorationTheme(
      filled: true,
      fillColor: palette.bgCard,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 18,
      ),
      labelStyle: GoogleFonts.barlow(
        color: palette.textMuted,
        fontWeight: FontWeight.w400,
      ),
      hintStyle: GoogleFonts.barlow(color: palette.textMuted),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: BorderSide(color: palette.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: BorderSide(color: palette.accent, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: BorderSide(color: errorColor),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: BorderSide(color: errorColor, width: 1.5),
      ),
      errorStyle: GoogleFonts.barlow(
        color: errorColor,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  // ---------------------------------------------------------------------------

  /// Estilo de la barra de estado (el color de los íconos de hora, wifi y
  /// batería) para un tema de [brightness]: íconos CLAROS sobre el tema oscuro,
  /// OSCUROS sobre el claro.
  ///
  /// Lo comparten dos consumidores y tienen que coincidir siempre:
  /// [ThemeWatcher], que lo aplica a toda la app, y el `AppBarTheme` de las dos
  /// fábricas de abajo. Si cada uno tuviera su propia copia del `if`, el día que
  /// cambie uno el otro se queda atrás y la barra de estado vuelve a bailar
  /// según haya o no un `AppBar` en pantalla.
  ///
  /// ## Por qué el `AppBarTheme` lo necesita (#1463)
  ///
  /// Un `AppBar` sin `systemOverlayStyle` NO hereda el de [ThemeWatcher]:
  /// envuelve su contenido en su propio `AnnotatedRegion`, que está más abajo en
  /// el árbol y por eso gana, y lo calcula estimando el brillo de su
  /// `backgroundColor`. Con `Colors.transparent` (`0x00000000`) la luminancia da
  /// negro, o sea «fondo oscuro» → íconos blancos, aunque detrás haya un fondo
  /// claro. En el tema claro eso dejaba hora, wifi y batería casi invisibles en
  /// el chat, las notificaciones y los perfiles.
  ///
  /// Poniéndolo en el tema, todo `AppBar` del árbol resuelve el estilo correcto
  /// sin que cada pantalla lo repita. Una pantalla con una superficie de color
  /// fijo (el visor de fotos) lo sigue pudiendo pisar con su propio
  /// `AppBar.systemOverlayStyle` o con un `Theme` propio.
  static SystemUiOverlayStyle systemOverlayStyleFor(Brightness brightness) =>
      brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark;

  // ---------------------------------------------------------------------------
  // Estados de interacción — los defaults de Material, tapados
  // ---------------------------------------------------------------------------

  /// Colores de hover / foco / pressed / splash derivados de la paleta.
  ///
  /// Sin esto rige el default de Material 3, que pinta el overlay con
  /// `colorScheme.onSurface` al 8%. Acá `onSurface` es `palette.textPrimary`,
  /// que **en el tema claro es casi negro**: pasar el mouse por un `ListTile`
  /// o un `TextButton` dibujaba un bloque gris que no pertenece a ninguna
  /// paleta del sistema. El PF lo reportó como «sale ese cuadrado negro de la
  /// nada» y como que el hover está mal «no sólo en esa pantalla, en general».
  ///
  /// Era general de verdad: `rg 'hoverColor|splashColor|highlightColor'` sobre
  /// `app_theme.dart` daba CERO. Los componentes del kit ya resuelven su
  /// propio hover con [TreinoInteractiveState]; esto cubre a todos los demás
  /// —`ListTile`, `InkWell`, `IconButton`, `TextButton`, `PopupMenuItem`—,
  /// que son la mayoría de los que el PF toca.
  ///
  /// El tinte es `accent` y no un gris: un hover tiene que decir «esto
  /// responde», y el acento es el color con el que el sistema ya dice eso en
  /// todos lados. Las alfas son bajas a propósito — es una insinuación de
  /// superficie, no un relleno.
  static ThemeData _conEstadosDeInteraccion(ThemeData t, AppPalette palette) =>
      t.copyWith(
        hoverColor: palette.accent.withValues(alpha: 0.08),
        focusColor: palette.accent.withValues(alpha: 0.12),
        highlightColor: palette.accent.withValues(alpha: 0.10),
        splashColor: palette.accent.withValues(alpha: 0.12),
        scrollbarTheme: ScrollbarThemeData(
          thumbColor: _ThumbDelScrollbar(palette.textMuted),
        ),
        // Sin esto `TextButton` pinta su texto con `colorScheme.primary`: mint
        // sobre blanco en claro (~1,6:1) — el Cancelar/ACEPTAR del time
        // picker, entre otros (#1494). `accentText` es el acento para TEXTO.
        textButtonTheme: TextButtonThemeData(
          style: ButtonStyle(
            foregroundColor: _TextoDeAcento(
              habilitado: palette.accentText,
              deshabilitado: palette.textPrimary.withValues(alpha: 0.38),
            ),
          ),
        ),
        // #1503: el switch APAGADO era el default de M3 — pulgar y contorno en
        // `colorScheme.outline`, que se lee casi negro y grueso, al lado del
        // encendido del kit. Sólo se toca el estado apagado (y habilitado): el
        // encendido lo siguen pintando los llamadores, y el deshabilitado
        // queda en el default.
        switchTheme: SwitchThemeData(
          thumbColor: _SoloApagado(palette.textMuted),
          trackColor: _SoloApagado(palette.bgCard),
          trackOutlineColor: _SoloApagado(palette.border),
        ),
        // #1558: sin esto los PopupMenuButton/showMenu (11 archivos) caían al
        // default de Material: caja cuadrada, sin borde, Barlow regular. Ahora
        // hablan el idioma del kit: superficie `bgCard`, contorno `border`,
        // radio `AppRadius.md` y Barlow 600. La sombra es sutil a propósito:
        // el menú flota sobre contenido y sin ella no se separa. Los ítems
        // destructivos usan `TreinoDestructiveMenuItem` (`dangerText`).
        popupMenuTheme: PopupMenuThemeData(
          color: palette.bgCard,
          surfaceTintColor: Colors.transparent,
          elevation: 6,
          shadowColor: Colors.black.withValues(alpha: 0.35),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: BorderSide(color: palette.border),
          ),
          textStyle: _itemDeMenu(palette.textPrimary),
          // Con `useMaterial3: true`, `PopupMenuItem` ignora `textStyle` y
          // sólo lee `labelTextStyle`: sin esto los ítems salían en el
          // `labelLarge` de M3 (w500). El deshabilitado baja el texto a 0,38,
          // igual que el `TextButton` del tema.
          labelTextStyle: _EstiloDeItemDeMenu(
            habilitado: _itemDeMenu(palette.textPrimary),
            deshabilitado:
                _itemDeMenu(palette.textPrimary.withValues(alpha: 0.38)),
          ),
        ),
        // #1513: sin estos dos, `FilledButton` y `OutlinedButton` caían al
        // default de Material — Barlow regular fina, y el outlined con texto
        // `primary` (mint sobre blanco, ~1,6:1) y borde `outline` casi negro.
        // LISTO/COMPARTIR del resumen y GUARDAR del check-in eran eso. Ahora
        // hablan el idioma del CTA mobile (`HomeCtaButton`): Barlow Condensed
        // 700 en mayúscula; el lleno con ink sobre acento (`onPrimary`), el
        // de borde como `secondaryAccent` del kit: `accentText` + `border`.
        filledButtonTheme: FilledButtonThemeData(
          style:
              ButtonStyle(textStyle: WidgetStatePropertyAll(_labelDeBoton())),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: ButtonStyle(
            textStyle: WidgetStatePropertyAll(_labelDeBoton()),
            foregroundColor: _TextoDeAcento(
              habilitado: palette.accentText,
              deshabilitado: palette.textPrimary.withValues(alpha: 0.38),
            ),
            side: WidgetStatePropertyAll(BorderSide(color: palette.border)),
          ),
        ),
      );

  static TextStyle _itemDeMenu(Color color) => GoogleFonts.barlow(
        fontWeight: AppFonts.w600,
        fontSize: AppTextSize.body,
        color: color,
      );

  static TextStyle _labelDeBoton() => GoogleFonts.barlowCondensed(
        fontWeight: FontWeight.w700,
        fontSize: AppTextSize.bodyLarge,
        letterSpacing: 1.0,
      );

  // Transiciones de página
  // ---------------------------------------------------------------------------

  /// Android usa [FadeForwardsPageTransitionsBuilder] y NO el default de
  /// Flutter, `PredictiveBackPageTransitionsBuilder`.
  ///
  /// Con el back predictivo (targetSdk 36), cada página arma un observer que
  /// toma el gesto si su ruta es `isCurrent` en SU navigator. El tope del
  /// navigator del `ShellRoute` sigue siendo `isCurrent` aunque una ruta
  /// top-level del raíz lo tape, y `WidgetsBinding` le entrega el gesto a
  /// TODOS los observers que lo acepten, no al primero.
  ///
  /// El síntoma: player de sesión abierto desde el Día 1 de una rutina → gesto
  /// de atrás → el `PopScope` del player nunca se entera (no es el que hace el
  /// pop), el gesto saca el Día 1 de abajo y go_router se lleva con él la
  /// sesión empujada encima. Se sale del entreno sin el diálogo de abandono.
  /// Con el detalle de ejercicio abierto arriba es peor: un solo gesto saca
  /// tres pantallas (detalle, player y Día 1).
  ///
  /// Sin el builder predictivo nadie toma el gesto, `WidgetsBinding` lo
  /// convierte en un pop común y go_router lo manda al navigator que de verdad
  /// está arriba, donde el `PopScope` sí lo intercepta. Las transiciones de
  /// push/pop no cambian: el builder predictivo ya usaba FadeForwards para
  /// todo lo que no es el gesto. Lo único que se pierde es la vista previa de
  /// la pantalla anterior mientras se arrastra.
  static const PageTransitionsTheme _transiciones = PageTransitionsTheme(
    builders: <TargetPlatform, PageTransitionsBuilder>{
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows: ZoomPageTransitionsBuilder(),
      TargetPlatform.linux: ZoomPageTransitionsBuilder(),
    },
  );

  // Public factories
  // ---------------------------------------------------------------------------

  static ThemeData dark({AppPalette palette = AppPalette.mintMagenta}) {
    final base = GoogleFonts.barlowTextTheme(ThemeData.dark().textTheme);
    final textTheme = _buildTextTheme(palette, base);
    final errorColor = const ColorScheme.dark().error;

    final tema = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: palette.bg,
      colorScheme: ColorScheme.dark(
        primary: palette.accent,
        // Ink, no `palette.bg`: lo que Material pinta sobre el acento (texto
        // de botón, número del picker, chip seleccionado) tiene que leerse en
        // las DOS paletas. `palette.bg` es blanco en claro → 1,57:1 (#1504).
        onPrimary: TreinoButtonTokens.ink,
        secondary: palette.highlight,
        onSecondary: palette.textPrimary,
        surface: palette.bgCard,
        onSurface: palette.textPrimary,
      ),
      inputDecorationTheme: _buildInputDecoration(palette, errorColor),
      appBarTheme: AppBarTheme(
        systemOverlayStyle: systemOverlayStyleFor(Brightness.dark),
        // Sin tinte de scrolled-under (#1559): sobre los AppBar transparentes
        // pintaba una banda que cortaba el contenido de abajo.
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      textTheme: textTheme,
      pageTransitionsTheme: _transiciones,
      extensions: [palette],
    );
    return _conEstadosDeInteraccion(tema, palette);
  }

  static ThemeData light({AppPalette palette = AppPalette.mintMagentaLight}) {
    final base = GoogleFonts.barlowTextTheme(ThemeData.light().textTheme);
    final textTheme = _buildTextTheme(palette, base);

    final tema = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: palette.bg,
      colorScheme: ColorScheme.light(
        primary: palette.accent,
        // Ink, no `palette.bg`: lo que Material pinta sobre el acento (texto
        // de botón, número del picker, chip seleccionado) tiene que leerse en
        // las DOS paletas. `palette.bg` es blanco en claro → 1,57:1 (#1504).
        onPrimary: TreinoButtonTokens.ink,
        secondary: palette.highlight,
        onSecondary: palette.textPrimary,
        surface: palette.bgCard,
        onSurface: palette.textPrimary,
        error: palette.danger,
        onError: palette.onDanger,
      ),
      inputDecorationTheme: _buildInputDecoration(palette, palette.danger),
      appBarTheme: AppBarTheme(
        systemOverlayStyle: systemOverlayStyleFor(Brightness.light),
        // Sin tinte de scrolled-under (#1559): sobre los AppBar transparentes
        // pintaba una banda que cortaba el contenido de abajo.
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      textTheme: textTheme,
      pageTransitionsTheme: _transiciones,
      extensions: [palette],
    );
    return _conEstadosDeInteraccion(tema, palette);
  }
}

/// Color del texto de `TextButton`, con igualdad de VALOR — por lo mismo que
/// [_ThumbDelScrollbar]: una closure de `resolveWith` en el tema lo haría
/// rebuildear en cada frame.
@immutable
class _TextoDeAcento implements WidgetStateProperty<Color> {
  const _TextoDeAcento({required this.habilitado, required this.deshabilitado});

  final Color habilitado;
  final Color deshabilitado;

  @override
  Color resolve(Set<WidgetState> states) =>
      states.contains(WidgetState.disabled) ? deshabilitado : habilitado;

  @override
  bool operator ==(Object other) =>
      other is _TextoDeAcento &&
      other.habilitado == habilitado &&
      other.deshabilitado == deshabilitado;

  @override
  int get hashCode => Object.hash(habilitado, deshabilitado);
}

/// Estilo de los ítems de menú emergente, con igualdad de VALOR — por lo
/// mismo que [_TextoDeAcento].
@immutable
class _EstiloDeItemDeMenu implements WidgetStateProperty<TextStyle> {
  const _EstiloDeItemDeMenu({
    required this.habilitado,
    required this.deshabilitado,
  });

  final TextStyle habilitado;
  final TextStyle deshabilitado;

  @override
  TextStyle resolve(Set<WidgetState> states) =>
      states.contains(WidgetState.disabled) ? deshabilitado : habilitado;

  @override
  bool operator ==(Object other) =>
      other is _EstiloDeItemDeMenu &&
      other.habilitado == habilitado &&
      other.deshabilitado == deshabilitado;

  @override
  int get hashCode => Object.hash(habilitado, deshabilitado);
}

/// Color sólo para el switch APAGADO y habilitado; en cualquier otro estado
/// devuelve null y rige el default (o lo que pase el llamador). Con igualdad
/// de VALOR, por la misma razón que [_TextoDeAcento].
class _SoloApagado implements WidgetStateProperty<Color?> {
  const _SoloApagado(this.color);

  final Color color;

  @override
  Color? resolve(Set<WidgetState> states) =>
      states.contains(WidgetState.selected) ||
              states.contains(WidgetState.disabled)
          ? null
          : color;

  @override
  bool operator ==(Object other) =>
      other is _SoloApagado && other.color == color;

  @override
  int get hashCode => color.hashCode;
}

/// Color del thumb del scrollbar, con igualdad de VALOR.
///
/// Existe por una razón muy concreta y muy cara. La forma natural de escribir
/// esto es:
///
/// ```dart
/// thumbColor: WidgetStateProperty.resolveWith((states) => ...)
/// ```
///
/// y eso deja la app rebuildeando para siempre. `resolveWith` devuelve un
/// `_WidgetStatePropertyWith` que **no define `==`**, así que cada
/// construcción del tema produce una instancia nueva, el `ThemeData` nunca
/// compara igual con el anterior, y todo lo que depende del tema se
/// reconstruye en cada frame. Los controllers de animación se reinician con
/// él: cuatro tests de `core/widgets/motion` pasaron a rojo con
/// `hasRunningAnimations` en `true` para siempre. El test rojo fue el síntoma
/// barato; el caro es la regla 6 de AGENTS.md —cero rebuilds innecesarios—
/// rota en TODA la app desde el tema.
///
/// Con `==` y `hashCode` sobre el color base, dos temas construidos con la
/// misma paleta vuelven a compararse iguales.
@immutable
class _ThumbDelScrollbar implements WidgetStateProperty<Color> {
  const _ThumbDelScrollbar(this.base);

  final Color base;

  /// Se marca al pasar el mouse: un thumb que no reacciona no dice que se
  /// puede agarrar.
  @override
  Color resolve(Set<WidgetState> states) => base.withValues(
        alpha: states.contains(WidgetState.hovered) ? 0.5 : 0.28,
      );

  @override
  bool operator ==(Object other) =>
      other is _ThumbDelScrollbar && other.base == base;

  @override
  int get hashCode => base.hashCode;
}
