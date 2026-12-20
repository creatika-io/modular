import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final tModule = createModule(
  register: (c) {
    c.route(
      '/',
      transition: TransitionType.fade,
      child: (ctx, s) => const Text('faded'),
    );
  },
);

/// A user-supplied transition that owns the whole Page — proving the
/// [PageTransition] contract is open, not limited to the presets.
class _SlidePage extends PageTransition {
  const _SlidePage();

  @override
  Page<void> buildPage(LocalKey key, Widget child) =>
      _Slide(key: key, child: child);
}

class _Slide extends Page<void> {
  const _Slide({required super.key, required this.child});
  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => PageRouteBuilder<void>(
    settings: this,
    pageBuilder: (context, _, __) =>
        (ModalRoute.settingsOf(context)! as _Slide).child,
    transitionsBuilder: (_, animation, __, c) => SlideTransition(
      position: animation.drive(
        Tween(begin: const Offset(1, 0), end: Offset.zero),
      ),
      child: c,
    ),
  );
}

/// A theme's page transition that marks the page it wraps, so a test can see
/// that a material route animates with the app theme's transitions.
class _MarkedTransitionsBuilder extends PageTransitionsBuilder {
  const _MarkedTransitionsBuilder();

  static const marker = Key('app-theme-transition');

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => KeyedSubtree(key: marker, child: child);
}

/// The active route hosting [finder]'s element. The material preset yields a
/// route with [MaterialRouteTransitionMixin]; the fade/none presets and any
/// [CustomTransition] yield a [PageRouteBuilder] — a clean way to tell which
/// transition actually drove the page.
ModalRoute<dynamic>? _routeOf(WidgetTester tester, Finder finder) =>
    ModalRoute.of(tester.element(finder));

void main() {
  testWidgets('a route renders with a preset (fade) transition', (
    tester,
  ) async {
    final boot = bootstrapModule(tModule);
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: modularRouterConfig(boot.routes)),
    );
    await tester.pumpAndSettle();

    expect(find.text('faded'), findsOneWidget);
    expect(_routeOf(tester, find.text('faded')), isA<PageRouteBuilder>());
  });

  testWidgets('CustomTransition drives the supplied animation', (tester) async {
    final module = createModule(
      register: (c) {
        c.route(
          '/',
          transition: CustomTransition(
            transitionsBuilder: (context, animation, secondary, child) =>
                SlideTransition(
                  position: animation.drive(
                    Tween(begin: const Offset(1, 0), end: Offset.zero),
                  ),
                  child: child,
                ),
          ),
          child: (ctx, s) => const Text('slid'),
        );
      },
    );
    final boot = bootstrapModule(module);
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: modularRouterConfig(boot.routes)),
    );
    await tester.pumpAndSettle();

    expect(find.text('slid'), findsOneWidget);
    expect(find.byType(SlideTransition), findsWidgets);
    expect(_routeOf(tester, find.text('slid')), isA<PageRouteBuilder>());
  });

  testWidgets('a custom PageTransition implementation owns its Page', (
    tester,
  ) async {
    final module = createModule(
      register: (c) {
        c.route(
          '/',
          transition: const _SlidePage(),
          child: (ctx, s) => const Text('own'),
        );
      },
    );
    final boot = bootstrapModule(module);
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: modularRouterConfig(boot.routes)),
    );
    await tester.pumpAndSettle();

    expect(find.text('own'), findsOneWidget);
    expect(find.byType(SlideTransition), findsWidgets);
  });

  testWidgets('a custom Page whose route builds from its current settings '
      'shows the page replaced in place', (tester) async {
    final module = createModule(
      register: (c) {
        c.route(
          '/:id',
          transition: const _SlidePage(),
          child: (ctx, s) => Text('own ${s['id']}'),
        );
      },
    );
    final boot = bootstrapModule(module);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: modularRouterConfig(boot.routes, initialRoute: '/a'),
      ),
    );
    await tester.pumpAndSettle();
    final route = _routeOf(tester, find.text('own a'));

    tester.element(find.text('own a')).replaceInPlace('/b').ignore();
    await tester.pumpAndSettle();

    expect(find.text('own a'), findsNothing);
    expect(_routeOf(tester, find.text('own b')), same(route));
  });

  testWidgets('CustomTransition sets the route flags', (tester) async {
    final module = createModule(
      register: (c) {
        c
          ..route('/', child: (ctx, s) => const Text('below'))
          ..route(
            '/overlay',
            transition: CustomTransition(
              transitionsBuilder: (context, animation, secondary, child) =>
                  child,
              reverseDuration: const Duration(milliseconds: 100),
              opaque: false,
              barrierColor: const Color(0x80000000),
              barrierDismissible: true,
              fullscreenDialog: true,
            ),
            child: (ctx, s) => const Text('overlay'),
          );
      },
    );
    final boot = bootstrapModule(module);
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: modularRouterConfig(boot.routes)),
    );
    await tester.pumpAndSettle();
    tester.element(find.text('below')).pushNamed<void>('/overlay').ignore();
    await tester.pumpAndSettle();

    final route = _routeOf(tester, find.text('overlay'))! as PageRouteBuilder;
    expect(route.transitionDuration, const Duration(milliseconds: 300));
    expect(route.reverseTransitionDuration, const Duration(milliseconds: 100));
    expect(route.opaque, isFalse);
    expect(route.barrierColor, const Color(0x80000000));
    expect(route.barrierDismissible, isTrue);
    expect(route.fullscreenDialog, isTrue);
    expect(route.maintainState, isTrue);
    expect(find.text('below'), findsOneWidget);
  });

  testWidgets('a route with no transition inherits the app-wide default', (
    tester,
  ) async {
    final module = createModule(
      register: (c) {
        c.route('/', child: (ctx, s) => const Text('default'));
      },
    );
    final boot = bootstrapModule(module);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: modularRouterConfig(
          boot.routes,
          defaultTransition: TransitionType.fade,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('default'), findsOneWidget);
    // The global fade applied: a PageRouteBuilder, not the material route.
    expect(_routeOf(tester, find.text('default')), isA<PageRouteBuilder>());
  });

  testWidgets('a local route transition overrides the app-wide default', (
    tester,
  ) async {
    final module = createModule(
      register: (c) {
        c.route(
          '/',
          transition: TransitionType.material,
          child: (ctx, s) => const Text('local'),
        );
      },
    );
    final boot = bootstrapModule(module);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: modularRouterConfig(
          boot.routes,
          defaultTransition: TransitionType.fade,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Local `material` wins over the global `fade`: a material route, not the
    // fade preset's PageRouteBuilder.
    expect(find.text('local'), findsOneWidget);
    final route = _routeOf(tester, find.text('local'));
    expect(route, isA<MaterialRouteTransitionMixin>());
    expect(route, isNot(isA<PageRouteBuilder>()));
  });

  testWidgets('the default-of-default is material', (tester) async {
    final module = createModule(
      register: (c) {
        c.route('/', child: (ctx, s) => const Text('material'));
      },
    );
    final boot = bootstrapModule(module);
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: modularRouterConfig(boot.routes)),
    );
    await tester.pumpAndSettle();

    expect(find.text('material'), findsOneWidget);
    final route = _routeOf(tester, find.text('material'));
    expect(route, isA<MaterialRouteTransitionMixin>());
    expect(route, isNot(isA<PageRouteBuilder>()));
  });

  testWidgets('the material preset animates with the app theme transitions', (
    tester,
  ) async {
    final module = createModule(
      register: (c) {
        c.route('/', child: (ctx, s) => const Text('themed'));
      },
    );
    final boot = bootstrapModule(module);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: ThemeData(
          pageTransitionsTheme: PageTransitionsTheme(
            builders: {
              for (final platform in TargetPlatform.values)
                platform: const _MarkedTransitionsBuilder(),
            },
          ),
        ),
        routerConfig: modularRouterConfig(boot.routes),
      ),
    );
    await tester.pumpAndSettle();

    // The route reads the `Theme` of the app's `material_ui`, not the
    // fallback theme of the deprecated `package:flutter/material.dart`.
    expect(
      find.descendant(
        of: find.byKey(_MarkedTransitionsBuilder.marker),
        matching: find.text('themed'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('replaceInPlace reuses the route when omitted and explicit '
      'reverseDuration match duration', (tester) async {
    Widget pass(
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondary,
      Widget child,
    ) => child;
    final module = createModule(
      register: (c) {
        c
          ..route(
            '/a',
            transition: CustomTransition(transitionsBuilder: pass),
            child: (ctx, s) => const Text('a'),
          )
          ..route(
            '/b',
            transition: CustomTransition(
              reverseDuration: const Duration(milliseconds: 300),
              transitionsBuilder: pass,
            ),
            child: (ctx, s) => const Text('b'),
          );
      },
    );
    final boot = bootstrapModule(module);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: modularRouterConfig(boot.routes, initialRoute: '/a'),
      ),
    );
    await tester.pumpAndSettle();
    final route = _routeOf(tester, find.text('a'));

    tester.element(find.text('a')).replaceInPlace('/b').ignore();
    await tester.pumpAndSettle();

    expect(find.text('b'), findsOneWidget);
    expect(_routeOf(tester, find.text('b')), same(route));
  });
}
