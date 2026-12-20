import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final module = createModule(
  register: (c) {
    c
      ..route('/', child: (ctx, s) => const Text('home'))
      ..route('/detail', child: (ctx, s) => const Text('detail'))
      ..route('/other', child: (ctx, s) => const Text('other'))
      ..route(
        '/side-host',
        child: (ctx, s) => const Row(
          children: [
            Text('side host'),
            Expanded(child: RouterOutlet(name: 'side')),
          ],
        ),
      );
    c.outlet('sheet')
      ..route('/cards/:id', child: (ctx, s) => Text('card ${s['id']}'))
      ..route(
        '/draft',
        child: (ctx, s) =>
            const PopScope<Object?>(canPop: false, child: Text('draft')),
      )
      ..route(
        '/tabs',
        child: (ctx, s) => const RouterOutlet(),
        children: (sub) => sub
          ..route('/', child: (ctx, s) => const Text('tab a'))
          ..route('/b', child: (ctx, s) => const Text('tab b'))
          ..route(
            '/draft',
            child: (ctx, s) => const PopScope<Object?>(
              canPop: false,
              child: Text('tab draft'),
            ),
          ),
      )
      // Its page holds back until the test lets it go.
      ..route(
        '/slow',
        // The only page-level way to keep a pop request pending.
        // ignore: deprecated_member_use
        child: (ctx, s) => WillPopScope(
          onWillPop: () => slowPageMayPop.future,
          child: const Text('slow'),
        ),
      );
    c.outlet('panel').route('/help', child: (ctx, s) => const Text('help'));
    c.outlet('side').route('/note', child: (ctx, s) => const Text('note'));
    // No RouterOutlet ever shows `ghost`.
    c.outlet('ghost').route('/ghost', child: (ctx, s) => const Text('ghost'));
  },
);

/// Completes when the `/slow` page lets a pending back go on.
Completer<bool> slowPageMayPop = Completer<bool>();

bool? reportedCanHandlePop;

Future<void> _pump(WidgetTester tester) async {
  reportedCanHandlePop = null;
  final boot = bootstrapModule(module);
  await tester.pumpWidget(
    MaterialApp.router(
      onNavigationNotification: (notification) {
        reportedCanHandlePop = notification.canHandlePop;
        return true;
      },
      routerConfig: modularRouterConfig(
        boot.routes,
        injector: boot.injector,
        manager: boot.manager,
        shellBuilder: (context, child) => Row(
          children: [
            Expanded(child: child),
            const Expanded(child: RouterOutlet(name: 'sheet')),
            const Expanded(child: RouterOutlet(name: 'panel')),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

String? _reportedUrl(WidgetTester tester) {
  final router =
      tester.widget(find.byWidgetPredicate((w) => w is Router)) as Router;
  return router.routeInformationProvider?.value.uri.toString();
}

Future<bool> _systemBack(WidgetTester tester) async {
  final handled = await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
  return handled;
}

Future<void> _predictiveBack(WidgetTester tester, {bool cancel = false}) async {
  Future<void> send(String method, [Object? args]) async {
    final message = const StandardMethodCodec().encodeMethodCall(
      MethodCall(method, args),
    );
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter/backgesture',
      message,
      (_) {},
    );
  }

  await send('startBackGesture', <String, dynamic>{
    'touchOffset': <double>[5, 300],
    'progress': 0.0,
    'swipeEdge': 0,
  });
  await tester.pump();
  await send('updateBackGestureProgress', <String, dynamic>{
    'touchOffset': <double>[100, 300],
    'progress': 0.5,
    'swipeEdge': 0,
  });
  await tester.pump();
  await send(cancel ? 'cancelBackGesture' : 'commitBackGesture');
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'back pops dialogs and pages above, then the outlet, then exits',
    (tester) async {
      await _pump(tester);
      tester.element(find.text('home')).navigateOutlets({'sheet': '/cards/1'});
      await tester.pumpAndSettle();
      unawaited(tester.element(find.text('card 1')).pushNamed('/cards/2'));
      await tester.pumpAndSettle();
      unawaited(tester.element(find.text('home')).pushNamed('/detail'));
      await tester.pumpAndSettle();
      unawaited(
        showDialog<void>(
          context: tester.element(find.text('detail')),
          builder: (context) => const Text('dialog'),
        ),
      );
      await tester.pumpAndSettle();

      expect(await _systemBack(tester), isTrue);
      expect(find.text('dialog'), findsNothing);
      expect(find.text('detail'), findsOneWidget);

      expect(await _systemBack(tester), isTrue);
      expect(find.text('detail'), findsNothing);
      expect(find.text('card 2'), findsOneWidget);

      expect(await _systemBack(tester), isTrue);
      expect(find.text('card 2'), findsNothing);
      expect(find.text('card 1'), findsOneWidget);
      expect(_reportedUrl(tester), '/(sheet:cards/1)');

      expect(await _systemBack(tester), isTrue);
      expect(find.text('card 1'), findsNothing);
      expect(find.text('home'), findsOneWidget);
      expect(_reportedUrl(tester), '/');

      expect(await _systemBack(tester), isFalse); // the platform takes over
    },
  );

  testWidgets('an open outlet tells the platform that Flutter handles back', (
    tester,
  ) async {
    await _pump(tester);
    expect(reportedCanHandlePop, isNot(isTrue));

    tester.element(find.text('home')).navigateOutlets({'sheet': '/cards/1'});
    await tester.pumpAndSettle();
    expect(reportedCanHandlePop, isTrue);

    await _systemBack(tester);
    expect(find.text('card 1'), findsNothing);
    expect(reportedCanHandlePop, isFalse);
  });

  testWidgets("back respects a PopScope on the outlet's top page", (
    tester,
  ) async {
    await _pump(tester);
    tester.element(find.text('home')).navigateOutlets({'sheet': '/cards/1'});
    await tester.pumpAndSettle();
    unawaited(tester.element(find.text('card 1')).pushNamed('/draft'));
    await tester.pumpAndSettle();

    expect(await _systemBack(tester), isTrue); // handled, but vetoed
    expect(find.text('draft'), findsOneWidget);
    expect(_reportedUrl(tester), '/(sheet:draft)');
  });

  testWidgets('with two outlets open, one back press reaches only the one '
      'changed most recently', (tester) async {
    await _pump(tester);
    tester.element(find.text('home')).navigateOutlets({'sheet': '/cards/1'});
    await tester.pumpAndSettle();
    tester.element(find.text('home')).navigateOutlets({'panel': '/help'});
    await tester.pumpAndSettle();

    expect(await _systemBack(tester), isTrue);
    expect(find.text('help'), findsNothing);
    expect(find.text('card 1'), findsOneWidget);
    expect(_reportedUrl(tester), '/(sheet:cards/1)');

    // Activity inside an outlet changes back priority.
    tester.element(find.text('home')).navigateOutlets({'panel': '/help'});
    await tester.pumpAndSettle();
    unawaited(tester.element(find.text('card 1')).pushNamed('/cards/2'));
    await tester.pumpAndSettle();

    expect(await _systemBack(tester), isTrue);
    expect(find.text('card 1'), findsOneWidget);
    expect(find.text('help'), findsOneWidget);

    expect(await _systemBack(tester), isTrue);
    expect(find.text('card 1'), findsNothing);
    expect(find.text('help'), findsOneWidget);

    expect(await _systemBack(tester), isTrue);
    expect(find.text('help'), findsNothing);
    expect(_reportedUrl(tester), '/');
  });

  testWidgets('back goes to an outlet on the page being popped', (
    tester,
  ) async {
    await _pump(tester);
    unawaited(tester.element(find.text('home')).pushNamed('/side-host'));
    await tester.pumpAndSettle();
    tester.element(find.text('side host')).navigateOutlets({'side': '/note'});
    await tester.pumpAndSettle();
    // The sheet changes last, but it sits on the page below.
    tester.element(find.text('side host')).navigateOutlets({
      'sheet': '/cards/1',
    });
    await tester.pumpAndSettle();

    expect(await _systemBack(tester), isTrue);
    expect(find.text('note'), findsNothing);
    expect(find.text('side host'), findsOneWidget);

    expect(await _systemBack(tester), isTrue);
    expect(find.text('side host'), findsNothing);
    expect(find.text('card 1'), findsOneWidget);

    // An outlet nobody shows never takes back.
    tester.element(find.text('home')).navigateOutlets({'ghost': '/ghost'});
    await tester.pumpAndSettle();
    expect(await _systemBack(tester), isTrue);
    expect(find.text('card 1'), findsNothing);
  });

  testWidgets('back enters a nested outlet in the sheet before closing it', (
    tester,
  ) async {
    await _pump(tester);
    tester.element(find.text('home')).navigateOutlets({'sheet': '/tabs'});
    await tester.pumpAndSettle();
    tester.element(find.text('home')).navigateOutlets({'panel': '/help'});
    await tester.pumpAndSettle();
    unawaited(tester.element(find.text('tab a')).pushNamed('/tabs/b'));
    await tester.pumpAndSettle();

    expect(await _systemBack(tester), isTrue);
    expect(find.text('tab b'), findsNothing);
    expect(find.text('tab a'), findsOneWidget);
    expect(find.text('help'), findsOneWidget);

    unawaited(tester.element(find.text('tab a')).pushNamed('/tabs/draft'));
    await tester.pumpAndSettle();
    expect(await _systemBack(tester), isTrue);
    expect(find.text('tab draft'), findsOneWidget);
  });

  testWidgets('back respects a single nested page veto and a nested dialog', (
    tester,
  ) async {
    await _pump(tester);
    tester.element(find.text('home')).navigateOutlets({'sheet': '/tabs/draft'});
    await tester.pumpAndSettle();

    expect(await _systemBack(tester), isTrue);
    expect(find.text('tab draft'), findsOneWidget); // vetoed, sheet open

    tester.element(find.text('home')).navigateOutlets({'sheet': '/tabs'});
    await tester.pumpAndSettle();
    unawaited(
      showDialog<void>(
        context: tester.element(find.text('tab a')),
        useRootNavigator: false,
        builder: (context) => const Text('nested dialog'),
      ),
    );
    await tester.pumpAndSettle();
    expect(await _systemBack(tester), isTrue);
    expect(find.text('nested dialog'), findsNothing);
    expect(find.text('tab a'), findsOneWidget);
  });

  testWidgets('a back still pending never pops the page that replaced it', (
    tester,
  ) async {
    slowPageMayPop = Completer<bool>();
    await _pump(tester);
    tester.element(find.text('home')).navigateOutlets({'sheet': '/slow'});
    await tester.pumpAndSettle();

    unawaited(tester.binding.handlePopRoute());
    await tester.pump(); // back now waits on the slow page
    tester.element(find.text('slow')).navigate('/cards/9');
    slowPageMayPop.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('card 9'), findsOneWidget);
    expect(_reportedUrl(tester), '/(sheet:cards/9)');
  });

  testWidgets("a back still pending on a named outlet's only page never "
      'closes the page replacing it in place', (tester) async {
    slowPageMayPop = Completer<bool>();
    await _pump(tester);
    tester.element(find.text('home')).navigateOutlets({'sheet': '/slow'});
    await tester.pumpAndSettle();

    unawaited(tester.binding.handlePopRoute());
    await tester.pump(); // back now waits on the slow page
    unawaited(tester.element(find.text('slow')).replaceInPlace('/cards/9'));
    slowPageMayPop.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('card 9'), findsOneWidget);
    expect(_reportedUrl(tester), '/(sheet:cards/9)');
  });

  testWidgets('a back still pending never cancels an outside navigation', (
    tester,
  ) async {
    slowPageMayPop = Completer<bool>();
    await _pump(tester);
    tester.element(find.text('home')).navigateOutlets({'sheet': '/slow'});
    await tester.pumpAndSettle();

    unawaited(tester.binding.handlePopRoute());
    await tester.pump(); // back now waits on the slow page
    tester.element(find.text('home')).navigateOutlets({'sheet': '/cards/9'});
    slowPageMayPop.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('card 9'), findsOneWidget);
    expect(_reportedUrl(tester), '/(sheet:cards/9)');
  });

  testWidgets('a back pending above another card never cancels an outside '
      'navigation', (tester) async {
    slowPageMayPop = Completer<bool>();
    await _pump(tester);
    tester.element(find.text('home')).navigateOutlets({'sheet': '/cards/1'});
    await tester.pumpAndSettle();
    unawaited(tester.element(find.text('card 1')).pushNamed('/slow'));
    await tester.pumpAndSettle();

    unawaited(tester.binding.handlePopRoute());
    await tester.pump(); // back now waits on the slow page
    tester.element(find.text('home')).navigateOutlets({'sheet': '/cards/9'});
    slowPageMayPop.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('card 9'), findsOneWidget);
    expect(find.text('card 1', skipOffstage: false), findsNothing);
    expect(_reportedUrl(tester), '/(sheet:cards/9)');
  });

  testWidgets('back closing a named outlet does not fire a PopScope on the '
      'base page, and dialogs above still pop first', (tester) async {
    var basePopInvocations = 0;
    reportedCanHandlePop = null;
    final guardedModule = createModule(
      register: (c) {
        c.route(
          '/',
          child: (ctx, s) => PopScope<Object?>(
            canPop: false,
            onPopInvokedWithResult: (didPop, result) => basePopInvocations++,
            child: const Text('home'),
          ),
        );
        c
            .outlet('sheet')
            .route('/cards/:id', child: (ctx, s) => Text('card ${s['id']}'));
      },
    );
    final boot = bootstrapModule(guardedModule);
    await tester.pumpWidget(
      MaterialApp.router(
        onNavigationNotification: (notification) {
          reportedCanHandlePop = notification.canHandlePop;
          return true;
        },
        routerConfig: modularRouterConfig(
          boot.routes,
          injector: boot.injector,
          manager: boot.manager,
          shellBuilder: (context, child) => Row(
            children: [
              Expanded(child: child),
              const Expanded(child: RouterOutlet(name: 'sheet')),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    tester.element(find.text('home')).navigateOutlets({'sheet': '/cards/1'});
    await tester.pumpAndSettle();
    unawaited(
      showDialog<void>(
        context: tester.element(find.text('home')),
        builder: (context) => const Text('dialog'),
      ),
    );
    await tester.pumpAndSettle();

    // Dialog above the base page still pops first.
    expect(await _systemBack(tester), isTrue);
    expect(find.text('dialog'), findsNothing);
    expect(find.text('card 1'), findsOneWidget);
    expect(basePopInvocations, 0);

    // Next back closes the sheet without invoking the base page's PopScope.
    expect(await _systemBack(tester), isTrue);
    expect(find.text('card 1'), findsNothing);
    expect(basePopInvocations, 0);
    expect(reportedCanHandlePop, isTrue); // base PopScope still blocks

    // With no outlet open, back reaches the base page's PopScope as upstream.
    expect(await _systemBack(tester), isTrue);
    expect(basePopInvocations, 1);
  });

  testWidgets('a base WillPopScope returning false does not block back from '
      'closing a named outlet', (tester) async {
    var willPopCalls = 0;
    reportedCanHandlePop = null;
    final guardedModule = createModule(
      register: (c) {
        c.route(
          '/',
          // ignore: deprecated_member_use
          child: (ctx, s) => WillPopScope(
            onWillPop: () async {
              willPopCalls++;
              return false;
            },
            child: const Text('home'),
          ),
        );
        c
            .outlet('sheet')
            .route('/cards/:id', child: (ctx, s) => Text('card ${s['id']}'));
      },
    );
    final boot = bootstrapModule(guardedModule);
    await tester.pumpWidget(
      MaterialApp.router(
        onNavigationNotification: (notification) {
          reportedCanHandlePop = notification.canHandlePop;
          return true;
        },
        routerConfig: modularRouterConfig(
          boot.routes,
          injector: boot.injector,
          manager: boot.manager,
          shellBuilder: (context, child) => Row(
            children: [
              Expanded(child: child),
              const Expanded(child: RouterOutlet(name: 'sheet')),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    tester.element(find.text('home')).navigateOutlets({'sheet': '/cards/1'});
    await tester.pumpAndSettle();
    expect(reportedCanHandlePop, isTrue);

    expect(await _systemBack(tester), isTrue);
    expect(find.text('card 1'), findsNothing);
    expect(willPopCalls, 0);
    // Base WillPopScope still vetoes, so Android must still hear true.
    expect(reportedCanHandlePop, isTrue);

    // With no outlet open, back reaches WillPopScope as upstream.
    expect(await _systemBack(tester), isTrue);
    expect(willPopCalls, 1);
  });

  testWidgets('Android predictive back closes an outlet on a pushed host page '
      'before popping the host', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final predictiveModule = createModule(
      register: (c) {
        c
          ..route('/', child: (ctx, s) => const Text('home'))
          ..route(
            '/side-host',
            child: (ctx, s) => const Row(
              children: [
                Text('side host'),
                Expanded(child: RouterOutlet(name: 'side')),
                Expanded(child: RouterOutlet(name: 'extra')),
              ],
            ),
          );
        c.outlet('side').route('/note', child: (ctx, s) => const Text('note'));
        c.outlet('extra').route('/info', child: (ctx, s) => const Text('info'));
      },
    );
    final boot = bootstrapModule(predictiveModule);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: ThemeData(
          pageTransitionsTheme: const PageTransitionsTheme(
            builders: {
              TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
            },
          ),
        ),
        routerConfig: modularRouterConfig(
          boot.routes,
          injector: boot.injector,
          manager: boot.manager,
        ),
      ),
    );
    await tester.pumpAndSettle();

    unawaited(tester.element(find.text('home')).pushNamed('/side-host'));
    await tester.pumpAndSettle();
    tester.element(find.text('side host')).navigateOutlets({
      'side': '/note',
      'extra': '/info',
    });
    await tester.pumpAndSettle();

    // Cancelling leaves both outlets and the host untouched.
    await _predictiveBack(tester, cancel: true);
    expect(find.text('side host'), findsOneWidget);
    expect(find.text('note'), findsOneWidget);
    expect(find.text('info'), findsOneWidget);

    // First commit closes the most recently active outlet only.
    await _predictiveBack(tester);
    expect(find.text('side host'), findsOneWidget);
    expect(find.text('info'), findsNothing);
    expect(find.text('note'), findsOneWidget);

    // Second commit closes the remaining outlet, keeping the host.
    await _predictiveBack(tester);
    expect(find.text('side host'), findsOneWidget);
    expect(find.text('note'), findsNothing);

    // Third commit pops the host page back to home.
    await _predictiveBack(tester);
    expect(find.text('side host'), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('a named outlet inside a nested Navigator does not intercept '
      'back above a root dialog', (tester) async {
    final nestedNavModule = createModule(
      register: (c) {
        c.route(
          '/',
          child: (ctx, s) => Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => const Row(
                children: [
                  Text('nested home'),
                  Expanded(child: RouterOutlet(name: 'side')),
                ],
              ),
            ),
          ),
        );
        c.outlet('side').route('/note', child: (ctx, s) => const Text('note'));
      },
    );
    final boot = bootstrapModule(nestedNavModule);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: modularRouterConfig(
          boot.routes,
          injector: boot.injector,
          manager: boot.manager,
        ),
      ),
    );
    await tester.pumpAndSettle();

    tester.element(find.text('nested home')).navigateOutlets({'side': '/note'});
    await tester.pumpAndSettle();
    expect(find.text('note'), findsOneWidget);

    unawaited(
      showDialog<void>(
        context: tester.element(find.text('nested home')),
        builder: (context) => const Text('root dialog'),
      ),
    );
    await tester.pumpAndSettle();

    expect(await _systemBack(tester), isTrue);
    expect(find.text('root dialog'), findsNothing);
    expect(find.text('note'), findsOneWidget);
  });

  testWidgets('a named outlet hosted on a pushed page closes when that page '
      'leaves the stack', (tester) async {
    await _pump(tester);
    tester.element(find.text('home')).navigateOutlets({'sheet': '/cards/1'});
    await tester.pumpAndSettle();

    // Popping the host closes its outlet while keeping the base shell's outlet.
    unawaited(tester.element(find.text('home')).pushNamed('/side-host'));
    await tester.pumpAndSettle();
    tester.element(find.text('side host')).navigateOutlets({'side': '/note'});
    await tester.pumpAndSettle();
    expect(find.text('note'), findsOneWidget);
    expect(_reportedUrl(tester), '/(sheet:cards/1//side:note)');

    tester.element(find.text('side host')).pop();
    await tester.pumpAndSettle();
    expect(find.text('side host'), findsNothing);
    expect(_reportedUrl(tester), '/(sheet:cards/1)');
    expect(
      tester.element(find.text('home')).routeState(listen: false).outlets,
      {'sheet': Uri.parse('/cards/1')},
    );

    // Re-pushing the host does not zombie-reopen the closed outlet.
    unawaited(tester.element(find.text('home')).pushNamed('/side-host'));
    await tester.pumpAndSettle();
    expect(find.text('note'), findsNothing);

    // Replacing the host (both replace and replaceInPlace) closes its outlet.
    tester.element(find.text('side host')).navigateOutlets({'side': '/note'});
    await tester.pumpAndSettle();
    expect(find.text('note'), findsOneWidget);
    unawaited(tester.element(find.text('side host')).replace('/detail'));
    await tester.pumpAndSettle();
    expect(_reportedUrl(tester), '/(sheet:cards/1)');
    expect(
      tester.element(find.text('detail')).routeState(listen: false).outlets,
      {'sheet': Uri.parse('/cards/1')},
    );
    tester.element(find.text('detail')).pop();
    await tester.pumpAndSettle();

    unawaited(tester.element(find.text('home')).pushNamed('/side-host'));
    await tester.pumpAndSettle();
    tester.element(find.text('side host')).navigateOutlets({'side': '/note'});
    await tester.pumpAndSettle();
    unawaited(tester.element(find.text('side host')).replaceInPlace('/detail'));
    await tester.pumpAndSettle();
    expect(_reportedUrl(tester), '/(sheet:cards/1)');
    expect(
      tester.element(find.text('detail')).routeState(listen: false).outlets,
      {'sheet': Uri.parse('/cards/1')},
    );
  });

  testWidgets('a no-op popUntil inside a named outlet does not steal back '
      'priority', (tester) async {
    await _pump(tester);
    tester.element(find.text('home')).navigateOutlets({'sheet': '/cards/1'});
    await tester.pumpAndSettle();
    tester.element(find.text('home')).navigateOutlets({'panel': '/help'});
    await tester.pumpAndSettle();

    // Already satisfies the predicate: nothing pops, so panel keeps priority.
    tester.element(find.text('card 1')).popUntil((_) => true);
    await tester.pumpAndSettle();

    expect(await _systemBack(tester), isTrue);
    expect(find.text('help'), findsNothing);
    expect(find.text('card 1'), findsOneWidget);
  });

  testWidgets('shellBuilder outlets survive replacing the base page', (
    tester,
  ) async {
    await _pump(tester);
    tester.element(find.text('home')).navigateOutlets({'sheet': '/cards/1'});
    await tester.pumpAndSettle();

    unawaited(tester.element(find.text('home')).replace('/other'));
    await tester.pumpAndSettle();
    expect(find.text('other'), findsOneWidget);
    expect(find.text('card 1'), findsOneWidget);
    expect(_reportedUrl(tester), '/other(sheet:cards/1)');

    unawaited(tester.element(find.text('other')).popAndPushNamed('/detail'));
    await tester.pumpAndSettle();
    expect(find.text('detail'), findsOneWidget);
    expect(find.text('card 1'), findsOneWidget);
    expect(_reportedUrl(tester), '/detail(sheet:cards/1)');

    unawaited(
      tester
          .element(find.text('detail'))
          .pushNamedAndRemoveUntil('/other', (_) => false),
    );
    await tester.pumpAndSettle();
    expect(find.text('other'), findsOneWidget);
    expect(find.text('card 1'), findsOneWidget);
    expect(_reportedUrl(tester), '/other(sheet:cards/1)');

    unawaited(tester.element(find.text('other')).replaceInPlace('/'));
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    expect(find.text('card 1'), findsOneWidget);
    expect(_reportedUrl(tester), '/(sheet:cards/1)');
  });

  testWidgets('popping multiple pushed hosts at once closes their shared '
      'outlet', (tester) async {
    await _pump(tester);
    unawaited(tester.element(find.text('home')).pushNamed('/side-host'));
    await tester.pumpAndSettle();
    unawaited(tester.element(find.text('side host')).pushNamed('/side-host'));
    await tester.pumpAndSettle();
    tester.element(find.text('side host').last).navigateOutlets({
      'side': '/note',
    });
    await tester.pumpAndSettle();
    expect(find.text('note'), findsOneWidget);
    expect(_reportedUrl(tester), '/(side:note)');

    // Popping both hosts in one popUntil leaves no host and closes `side`.
    tester
        .element(find.text('side host').last)
        .popUntil((s) => s.uri.path == '/');
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    expect(find.text('note'), findsNothing);
    expect(_reportedUrl(tester), '/');
    expect(
      tester.element(find.text('home')).routeState(listen: false).outlets,
      isEmpty,
    );
  });

  testWidgets('a throwing guard on replaceInPlace or pushNamedAndRemoveUntil '
      'keeps the surviving host outlet open', (tester) async {
    final guardedHostModule = createModule(
      register: (c) {
        c
          ..route('/', child: (ctx, s) => const Text('home'))
          ..route('/other', child: (ctx, s) => const Text('other'))
          ..route(
            '/side-host',
            child: (ctx, s) => const Row(
              children: [
                Text('side host'),
                Expanded(child: RouterOutlet(name: 'side')),
              ],
            ),
          )
          ..route(
            '/fail',
            guards: [(_) => throw StateError('blocked')],
            child: (ctx, s) => const Text('fail'),
          );
        c.outlet('side').route('/note', child: (ctx, s) => const Text('note'));
      },
    );
    final boot = bootstrapModule(guardedHostModule);
    final config = modularRouterConfig(
      boot.routes,
      injector: boot.injector,
      manager: boot.manager,
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: config));
    await tester.pumpAndSettle();

    unawaited(tester.element(find.text('home')).pushNamed('/side-host'));
    await tester.pumpAndSettle();
    tester.element(find.text('side host')).navigateOutlets({'side': '/note'});
    await tester.pumpAndSettle();
    expect(find.text('note'), findsOneWidget);
    expect(
      config.routerDelegate.currentConfiguration!.location.toString(),
      '/(side:note)',
    );

    expect(
      () => tester.element(find.text('side host')).replaceInPlace('/fail'),
      throwsStateError,
    );
    await tester.pumpAndSettle();
    expect(find.text('note'), findsOneWidget);
    expect(
      config.routerDelegate.currentConfiguration!.location.toString(),
      '/(side:note)',
    );

    expect(
      () => tester
          .element(find.text('side host'))
          .pushNamedAndRemoveUntil('/fail', (_) => false),
      throwsStateError,
    );
    await tester.pumpAndSettle();
    expect(find.text('note'), findsOneWidget);
    expect(
      config.routerDelegate.currentConfiguration!.location.toString(),
      '/(side:note)',
    );

    // Succeeding pushNamedAndRemoveUntil that drops the host closes its outlet.
    unawaited(
      tester
          .element(find.text('side host'))
          .pushNamedAndRemoveUntil('/other', (_) => false),
    );
    await tester.pumpAndSettle();
    expect(find.text('other'), findsOneWidget);
    expect(find.text('note'), findsNothing);
    expect(
      config.routerDelegate.currentConfiguration!.location.toString(),
      '/other',
    );
  });
}
