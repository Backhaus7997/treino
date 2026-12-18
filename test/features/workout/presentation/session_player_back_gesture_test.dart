// El gesto de atrás del sistema sobre el player de sesión (video de device
// 2026-12-15).
//
// Android: el player abierto desde el Día 1 de una rutina se cerraba con el
// gesto de atrás sin el diálogo de abandono. Con el detalle de ejercicio
// abierto arriba, un solo gesto sacaba tres pantallas: detalle, player y Día 1.
//
// La causa no estaba en el player. Con el back predictivo, cada página con
// `PredictiveBackPageTransitionsBuilder` toma el gesto si es `isCurrent` en SU
// navigator, y el Día 1 —tope del navigator del ShellRoute— lo sigue siendo
// aunque el player lo tape. `WidgetsBinding` le entrega el gesto a todos los
// que lo aceptan: se sacaba el Día 1 de abajo y go_router se llevaba la sesión
// empujada encima. El `PopScope` del player nunca se enteraba.
//
// Por eso estos tests mandan el gesto por `flutter/backgesture`, como Android.
// Los del #1755 (`session_player_screen_test.dart`) usan `handlePopRoute`, que
// es el camino que SÍ respeta el PopScope: con ellos el bug no se ve.
//
// iOS: `CupertinoPageRoute` apaga su swipe con un `PopScope(canPop: false)`,
// así que en el player no había gesto de atrás. Ahora el swipe desde el borde
// abre el mismo diálogo.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:treino/app/theme/app_theme.dart';
import 'package:treino/features/workout/application/exercise_providers.dart';
import 'package:treino/features/workout/application/routine_providers.dart';
import 'package:treino/features/workout/application/session_init.dart';
import 'package:treino/features/workout/application/session_notifier.dart';
import 'package:treino/features/workout/application/session_providers.dart';
import 'package:treino/features/workout/application/session_state.dart';
import 'package:treino/features/workout/presentation/exercise_detail_screen.dart';
import 'package:treino/features/workout/presentation/session_player_screen.dart';
import 'package:treino/l10n/app_l10n.dart';

import '../../../features/workout/application/stub_factories.dart';

const _kInit = FreshSession(routineId: 'r1', dayNumber: 1);
const _confirmacion = '¿Seguro que querés abandonar?';

class _StubNotifier extends SessionNotifier {
  _StubNotifier(this._state);
  final SessionState _state;

  @override
  Future<SessionState> build(SessionInit arg) async => _state;
}

SessionState _estado() => SessionState(
      session: makeSession(),
      day: makeDay(
        dayNumber: 1,
        slots: [
          makeSlot(
            exerciseId: 'e1',
            exerciseName: 'Dominada supina',
            targetSets: 3,
          ),
        ],
      ),
      setLogs: const [],
      currentExerciseIndex: 0,
      elapsedSeconds: 0,
    );

/// Arma lo mismo que la app: lista de rutinas → Día 1 adentro del ShellRoute,
/// y el player como ruta top-level empujada encima (EMPEZAR hace `push`).
Future<GoRouter> _abrirElPlayer(WidgetTester tester) async {
  final router = GoRouter(
    initialLocation: '/dia',
    routes: [
      ShellRoute(
        builder: (_, __, child) => child,
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) =>
                const Scaffold(body: Center(child: Text('lista-stub'))),
            routes: [
              GoRoute(
                path: 'dia',
                builder: (_, __) =>
                    const Scaffold(body: Center(child: Text('dia-stub'))),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/player',
        builder: (_, __) => const SessionPlayerScreen(init: _kInit),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sessionNotifierProvider.overrideWith(() => _StubNotifier(_estado())),
        routineByIdProvider('r1').overrideWith((_) async => null),
        slotExerciseProvider((
          exerciseId: 'e1',
          ownerId: null,
          exerciseName: 'Dominada supina',
        )).overrideWith((ref) async => null),
      ],
      child: MaterialApp.router(
        // El tema de la app: es el que decide qué builder de transiciones
        // toma el gesto, que es justo lo que se está probando.
        theme: AppTheme.dark(),
        localizationsDelegates: AppL10n.localizationsDelegates,
        supportedLocales: AppL10n.supportedLocales,
        locale: const Locale('es', 'AR'),
        routerConfig: router,
      ),
    ),
  );
  await tester.pump();
  unawaited(router.push<void>('/player'));
  await _asentar(tester);
  expect(find.byType(SessionPlayerScreen), findsOneWidget);
  return router;
}

/// El player tiene timers vivos (cronómetro): `pumpAndSettle` no termina.
Future<void> _asentar(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

/// El gesto de atrás de Android con back predictivo: start → update → commit
/// por el canal `flutter/backgesture`, como lo manda el engine.
Future<void> _gestoDeAtrasAndroid(WidgetTester tester) async {
  const codec = StandardMethodCodec();
  Future<void> enviar(String metodo, [Object? args]) =>
      tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'flutter/backgesture',
        codec.encodeMethodCall(MethodCall(metodo, args)),
        (_) {},
      );

  await enviar('startBackGesture', <String, Object?>{
    'touchOffset': <double>[5.0, 300.0],
    'progress': 0.0,
    'swipeEdge': 0, // izquierda
  });
  await tester.pump();
  await enviar('updateBackGestureProgress', <String, Object?>{
    'touchOffset': <double>[150.0, 300.0],
    'progress': 0.5,
    'swipeEdge': 0,
  });
  await tester.pump();
  await enviar('commitBackGesture');
  await _asentar(tester);
}

void main() {
  test('Android no usa el builder de back predictivo', () {
    // Ver el dartdoc de `AppTheme._transiciones`: con ese builder, la página
    // tapada del ShellRoute se come el gesto de las rutas top-level.
    for (final tema in [AppTheme.dark(), AppTheme.light()]) {
      expect(
        tema.pageTransitionsTheme.builders[TargetPlatform.android],
        isA<FadeForwardsPageTransitionsBuilder>(),
      );
    }
  });

  testWidgets(
    'Android: el gesto de atrás pide confirmación y NO saca del player',
    (tester) async {
      await _abrirElPlayer(tester);

      await _gestoDeAtrasAndroid(tester);

      expect(find.textContaining(_confirmacion), findsOneWidget);
      expect(find.byType(SessionPlayerScreen), findsOneWidget);
      // El Día 1 de abajo sigue en la pila: no lo sacó nadie por atrás.
      expect(find.text('dia-stub', skipOffstage: false), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'Android: con el detalle de ejercicio arriba, un gesto cierra SÓLO el '
    'detalle y el siguiente pide confirmación',
    (tester) async {
      await _abrirElPlayer(tester);
      await tester.tap(find.text('DOMINADA SUPINA').first);
      await _asentar(tester);
      expect(find.byType(ExerciseDetailScreen), findsOneWidget);

      await _gestoDeAtrasAndroid(tester);

      expect(find.byType(ExerciseDetailScreen), findsNothing);
      expect(find.byType(SessionPlayerScreen), findsOneWidget);
      expect(find.textContaining(_confirmacion), findsNothing);
      expect(find.text('dia-stub', skipOffstage: false), findsOneWidget);

      await _gestoDeAtrasAndroid(tester);

      expect(find.textContaining(_confirmacion), findsOneWidget);
      expect(find.byType(SessionPlayerScreen), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'iOS: el swipe desde el borde izquierdo pide confirmación',
    (tester) async {
      await _abrirElPlayer(tester);

      await tester.dragFrom(const Offset(5, 300), const Offset(200, 0));
      await _asentar(tester);

      expect(find.textContaining(_confirmacion), findsOneWidget);
      expect(find.byType(SessionPlayerScreen), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'iOS: un roce corto del borde no abre el diálogo',
    (tester) async {
      await _abrirElPlayer(tester);

      // `dragFrom` sin velocidad de fling: 30 px quedan bajo el mínimo.
      final gesto = await tester.startGesture(const Offset(5, 300));
      await gesto.moveBy(const Offset(15, 0));
      await tester.pump(const Duration(milliseconds: 200));
      await gesto.moveBy(const Offset(15, 0));
      await tester.pump(const Duration(milliseconds: 200));
      await gesto.up();
      await _asentar(tester);

      expect(find.textContaining(_confirmacion), findsNothing);
      expect(find.byType(SessionPlayerScreen), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
