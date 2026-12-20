---
sidebar_position: 5
---

# Nested routes & RouterOutlet

Some screens are **shells**: a persistent frame — a bottom bar, a sidebar, a tab bar —
whose body swaps as you move between sub‑destinations. Modular models this with nested
routes and a `RouterOutlet`.

## children vs. a flattened module

There are two ways routes nest, and they differ in one thing — whether a **shell
persists**:

- `c.module(other)` **flattens** the sub‑module's routes under its path. There is no
  visible frame around them; each route is a full page. This is the common case.
- A route's `children:` declares sub‑routes that render **inside a `RouterOutlet`** you
  place in that route's widget — so the parent stays mounted while the body changes.
  Use this when you want chrome that persists.

## A persistent shell

Declare the shell route with `children`, and render a `RouterOutlet` where the body
goes:

```dart
final dashboardModule = createModule(
  path: '/dashboard',
  register: (c) {
    c.route(
      '/',
      child: (ctx, state) => const DashboardShell(), // the frame (bottom bar)
      children: (sub) {
        sub
          ..route('/', child: (ctx, state) => const FeedPage())
          ..route('/search', child: (ctx, state) => const SearchPage())
          ..route('/profile', child: (ctx, state) => const ProfilePage())
          ..route('/item', child: (ctx, state) => const ItemPage());
      },
    );
  },
);
```

Mounted at `/dashboard`, the children resolve to `/dashboard` (Feed), `/dashboard/search`,
`/dashboard/profile`, `/dashboard/item`. The shell renders the matching child in its
outlet:

```dart
class DashboardShell extends StatefulWidget {
  const DashboardShell({super.key});
  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  // The bottom bar is a SIBLING of the outlet, so it drives it through a key
  // rather than RouterOutlet.of(context).
  final _outlet = GlobalKey<RouterOutletState>();

  static const _tabs = [
    '/dashboard',
    '/dashboard/search',
    '/dashboard/profile',
  ];

  @override
  Widget build(BuildContext context) {
    // The active tab is DERIVED from the route — never stored. routeState()
    // rebuilds this when the URL changes, so a deep link lights the right tab.
    final path = context.routeState().uri.path;
    final selected = _tabs.lastIndexWhere((t) => path == t || path.startsWith('$t/'));

    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: RouterOutlet(key: _outlet),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected < 0 ? 0 : selected,
        // A tab tap just navigates the outlet — no local state to flip.
        onDestinationSelected: (i) => _outlet.currentState?.navigate(_tabs[i]),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dynamic_feed), label: 'Feed'),
          NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}
```

`RouterOutlet` is a **real nested `Navigator`** with its own push/pop sub‑stack. The
shell (`DashboardShell`) builds once and stays mounted while the body swaps — its
`State` is preserved across tab switches.

## Tabs vs. stacking inside an outlet

The two navigation verbs mean different things inside an outlet:

- **`navigate(path)`** *replaces* the outlet's sub‑stack — a **tab switch** (no history
  to pop back through). That is what the bottom bar calls.
- **`pushNamed(path)`** *stacks* a page **inside** the same outlet, so the shell
  persists over it. Pop returns to the tab beneath.

From a widget **inside** the outlet you can use the `context` verbs directly — they
target the nearest outlet automatically:

```dart
// Inside a tab page — stacks /dashboard/item over the current tab, shell intact:
context.pushNamed('/dashboard/item');
```

The shell above drives the outlet through a `GlobalKey<RouterOutletState>` instead,
because the bottom bar is a **sibling** of the outlet (not a descendant), so there is no
enclosing outlet on its `context`.

## Back button on a shell's index page

A mounted module's index page is the sole entry of its outlet's nested `Navigator`, so
`AppBar`'s `automaticallyImplyLeading` cannot see the root stack underneath and shows no
arrow on its own. Use `context.canPop()` to decide whether to show one:

```dart
AppBar(
  leading: context.canPop()
      ? BackButton(onPressed: () => context.pop())
      : null,
);
```

## The URL follows the outlet

Switching tabs changes the URL (`/dashboard` → `/dashboard/search`) because the outlet
reports its **base** sub‑route to the root delegate. A `pushNamed` *inside* the outlet
leaves that base unchanged, so — consistent with the [stack‑base URL
model](./navigation.md#the-url-reflects-the-stack-base) — a stacked page stays out of the
URL while a tab switch shows up in it.

:::tip One outlet, one job
Reach for `RouterOutlet` only when you want a frame that **persists** across child
routes. If each destination is a full page with no shared chrome, plain `module(...)`
flattening is simpler.
:::

## Named outlets

A **named outlet** — Angular's `<router-outlet name>` — displays a route *beside* the
primary page (a side sheet, detail drawer, inspector, or help panel) instead of replacing
it.

### Declaring named-outlet routes

Use `c.outlet(name)` at the top level of a module's `register` callback to declare routes
in a named outlet, or to include an existing module unchanged so the same pages work both
full screen and in the outlet:

```dart
final appModule = createModule(
  register: (c) {
    c
      ..route('/', child: (ctx, state) => const HomePage())
      ..module(productsModule);                   // /products/42 → full page
    c.outlet('sheet').module(productsModule);     // /(sheet:products/42) → in sheet
    c.outlet('panel').route('/help', child: (ctx, state) => const HelpPage());
  },
);
```

A module mounted in both primary and a named outlet registers once and shares one set of
feature binds; module deduplication is tracked per `(module, outlet)`. Outlet names must
match `^[\w-]+$` (invalid names, mounting a `RouterOutlet(name:)` for an undeclared
outlet, or opening an undeclared outlet with `navigateOutlets` throw `ArgumentError`;
closing an absent valid name is a no-op). A custom `ModularContext` decorator supports
`c.outlet(name)` by implementing `NamedOutletRegistrar`.

### Placing `RouterOutlet(name:)` with `shellBuilder`

Render `RouterOutlet(name: 'sheet')` inside `ModularApp.shellBuilder` to show the outlet
beside the base page:

```dart
ModularApp(
  module: appModule,
  shellBuilder: (context, child) => Row(
    children: [
      Expanded(child: child),
      const SizedBox(width: 360, child: RouterOutlet(name: 'sheet')),
    ],
  ),
  child: const AppRoot(),
);
```

`shellBuilder` wraps the root stack's **base** page inside its route:

- Pages pushed above the base page (`context.pushNamed`) cover the shell.
- Replacing the base page (`context.replace`, `context.replaceInPlace`,
  `context.popAndPushNamed`, `context.pushNamedAndRemoveUntil`) keeps outlets hosted in
  `shellBuilder` open.
- `context.navigate(...)` creates a new base page and a fresh shell, replacing the open
  outlets with those listed in the target location.
- `RouterOutlet(name:)` also accepts an optional `builder: (context, entries)` callback
  when you want to present the stack yourself (for example, as a sheet or overlay) rather
  than inside a nested `Navigator`.
- A named outlet hosted on a pushed page (or inside a route's page body rather than
  `shellBuilder`) closes automatically when that host page leaves the stack while the
  outlet is still mounted on it.

### Opening, navigating, and closing

Drive named outlets from any widget with `navigateOutlets` and `closeOutlet`:

```dart
// Open or reset one or more outlets; null closes an outlet.
// Unlisted outlets and the primary stack stay as they are.
context.navigateOutlets({'sheet': '/products/42'});
context.navigateOutlets({'sheet': '/products/42', 'panel': '/help'});
context.navigateOutlets({'sheet': null});

// Shorthand to close by name, or close the enclosing named outlet from inside it:
context.closeOutlet('sheet');
context.closeOutlet();
```

Inside a named outlet's page, the regular navigation verbs (`pushNamed`, `navigate`,
`replace`, `replaceInPlace`, `popAndPushNamed`, `pushNamedAndRemoveUntil`) stay inside
that outlet when the destination matches a route declared in it; unmatched destinations
fall back to the primary routes. Pop verbs (`pop`, `maybePop`, `canPop`, `popUntil`) stay
scoped to the outlet — calling `context.pop()` on its last page closes the outlet rather
than popping the page underneath.

To replace the primary page *and* set the open outlets in one step, pass a full location
to `context.navigate('/home(sheet:products/42)')` — any outlet not listed closes.

### URL form

Open named outlets are encoded in a trailing parenthesized group on the URL, separated by
`//`:

```text
/home(sheet:products/42)
/home(sheet:products/42//panel:help)?tab=2#top
```

Unlike primary `pushNamed`, **each change to a named outlet's top page adds a browser
history entry** — except `replaceInPlace` (which replaces the current entry), navigating
to the same location, or multiple navigations in the same frame (which coalesce into one
report) — so browser Back and Forward step through the outlet's stack (and a refresh
restores the top page alone). Query and fragment stay on the primary route.

A trailing `(...)` group is parsed as named outlets only when **every** name in it is a
declared outlet in the app's route table. Paths such as `/files/meeting(10:30)` remain
normal primary paths when `10` is not a declared outlet, and apps with no named-outlet
routes keep all URLs unchanged.

### System back behaviour

System back follows the visual stack from top to bottom:

1. Imperative routes (dialogs, modal sheets) and pushed primary pages above the host page
   pop first.
2. When the host page is current and has one or more open named outlets, system back
   (the platform back button, `popRoute`) targets the most recently active outlet on that
   page — stepping through its nested stack (and respecting any `PopScope` inside a
   `Navigator`-backed outlet; custom `builder:` outlets do not consult entry `PopScope`s)
   without invoking `PopScope` or `WillPopScope` handlers on the host page. An explicit
   `Navigator.maybePop()` on the root `Navigator` also pops the active outlet, but still
   runs the host page's `PopScope`/`WillPopScope` handlers.
3. Once no named outlet on the current page can pop, back reaches the host page's own pop
   handlers or exits the app as usual.

### Known limits

- **Query strings and fragments are dropped from outlet locations:** outlet paths are
  canonicalized to their path segments alone, so `state.query` is always empty in
  named-outlet routes.
- **`context.routeState().uri` is the primary page:** it never switches to a named
  outlet's path. Read an open outlet's top path from `context.routeState().outlets['sheet']`,
  or read the outlet route's own `state` inside its builder.
- **Navigating to a path the outlet also handles stays in that outlet:** if a module is
  mounted both in primary and in `'sheet'`, calling `context.pushNamed('/products/42')` or
  `context.navigate('/products/42')` from inside `'sheet'` resolves inside `'sheet'`
  rather than opening it full screen.
- **Custom `builder:` outlets and system back:** because `RouterOutlet(builder: ...)`
  does not mount a nested `Navigator`, a `PopScope` inside an entry cannot veto system
  back, and system back does not step into a nested unnamed `RouterOutlet()` inside a
  named outlet that uses a custom `builder:` — nor into a nested unnamed
  `RouterOutlet(builder: ...)` inside a `Navigator`-backed named outlet.
- **Module route lists are cached on first mount:** registration and route lists are
  cached per module the first time it is mounted, so if a child module was deduplicated
  out during a parent's first mount (in primary or in a named outlet), mounting that
  parent again in primary or another outlet reuses the cached list without the child.
  Mount the child explicitly in that target (or mount the parent before the child).
- **Root-level outlets only:** `c.outlet(name)` cannot be called inside a route's
  `children:`, a module mounted into a named outlet cannot declare another named outlet,
  and `RouterOutlet(name: ...)` cannot be placed inside another outlet's page.
- **Guards during in-place or bulk replacement see closing outlets:** a guard run by
  `replaceInPlace` or `pushNamedAndRemoveUntil` still sees a page-body outlet whose host
  is about to be detached in `state.outlets`.
- **Predictive back with several multi-page outlets:** when multiple `Navigator`-backed
  named outlets each hold more than one page, Android predictive back gestures can be
  handled directly by a lower-priority outlet's `Navigator` rather than only the most
  recently active one.
- **One mounted host per outlet name:** mount at most one `RouterOutlet(name: ...)` per
  name at a time; multiple simultaneous hosts for the same name do not synchronize
  internal pops.
- **Named outlets live in pages of the root Modular stack:** place `RouterOutlet(name: ...)`
  in `shellBuilder` or a page of the root Modular `Navigator`, not inside another
  `Navigator`.
- **An outlet removed early keeps its URL entry:** removing a page-body
  `RouterOutlet(name: ...)` from the widget tree before its host page leaves the stack
  leaves its URL entry open until closed explicitly or replaced.
