import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

String? authGuard(RouteState state) =>
    '/login'; // always redirect, for the test

final guardedModule = createModule(
  register: (c) {
    c
      ..route('/', child: (ctx, s) => const Text('home'))
      ..route(
        '/admin',
        guards: [authGuard],
        child: (ctx, s) => const Text('admin'),
      )
      ..route('/login', child: (ctx, s) => const Text('login'));
  },
);

void main() {
  testWidgets('a guard redirects before the page is shown', (tester) async {
    final boot = bootstrapModule(guardedModule);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: modularRouterConfig(boot.routes, initialRoute: '/admin'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('login'), findsOneWidget);
    expect(find.text('admin'), findsNothing);
  });

  testWidgets('unguarded route is shown normally', (tester) async {
    final boot = bootstrapModule(guardedModule);
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: modularRouterConfig(boot.routes)),
    );
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
  });

  testWidgets(
    'navigate detaches outgoing feature binds before running destination '
    'guards',
    (tester) async {
      var editing = false;
      final events = <String>[];
      final editorModule = createModule(
        path: '/editor',
        register: (c) => c
          ..addSingleton<_EditSession>(
            () => _EditSession(
              onEnter: () {
                editing = true;
                events.add('enter');
              },
              onDispose: () {
                editing = false;
                events.add('dispose');
              },
            ),
          )
          ..route(
            '/',
            child: (ctx, s) {
              inject<_EditSession>();
              return const Text('editor');
            },
          ),
      );
      final appModule = createModule(
        register: (c) => c
          ..module(editorModule)
          ..route(
            '/target',
            guards: [
              (state) {
                events.add('guard:editing=$editing');
                return editing ? '/blocked' : null;
              },
            ],
            child: (ctx, s) => const Text('target'),
          )
          ..route('/blocked', child: (ctx, s) => const Text('blocked')),
      );

      final boot = bootstrapModule(appModule);
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: modularRouterConfig(
            boot.routes,
            injector: boot.injector,
            manager: boot.manager,
            initialRoute: '/editor',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('editor'), findsOneWidget);
      expect(editing, isTrue);

      tester.element(find.text('editor')).navigate('/target');
      await tester.pumpAndSettle();

      expect(find.text('target'), findsOneWidget);
      expect(find.text('blocked'), findsNothing);
      expect(events, ['enter', 'dispose', 'guard:editing=false']);
    },
  );
}

class _EditSession implements Disposable {
  _EditSession({required void Function() onEnter, required this.onDispose}) {
    onEnter();
  }

  final void Function() onDispose;

  @override
  void dispose() => onDispose();
}
