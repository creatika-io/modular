<a name="readme-top"></a>

<!--
*** This template was base on othneildrew's Best-README-Template. If you have a suggestion that would make this better, please fork the repo and create a pull request if it's for the template as whole. 

If it's for the Flutterando version of the template just send a message to us (our contacts are below)

*** Don't forget to give his project a star, he deserves it!
*** Thanks for your support! 
-->


<!-- PROJECT LOGO & BRAND -->
<br />
<div align="center">
  <a href="https://modular.flutterando.com.br">
    <img src="art/modular-logo.png" alt="Modular" width="120">
  </a>

  <h1 align="center" style="letter-spacing: -0.02em;">Flutter Modular</h1>

  <p align="center">
    <strong>A smart, modular project structure</strong>
    <br />
    Route management, dependency injection and scoped state — organized by feature, the Flutter way.
  </p>

  <p align="center">
    <a href="https://pub.dev/packages/flutter_modular"><img src="https://img.shields.io/badge/flutter__modular-v7-a77b00?style=for-the-badge&labelColor=241606" alt="flutter_modular v7"></a>
    <a href="https://pub.dev/packages/flutter_modular"><img src="https://img.shields.io/pub/v/flutter_modular?style=for-the-badge&label=pub&color=a77b00&labelColor=241606" alt="pub version"></a>
    <a href="https://github.com/Flutterando/modular/blob/master/LICENSE"><img src="https://img.shields.io/github/license/Flutterando/modular?style=for-the-badge&color=a77b00&labelColor=241606" alt="license"></a>
  </p>

  <p align="center">
    <a href="https://modular.flutterando.com.br/docs/intro">Documentation</a>
    ·
    <a href="https://github.com/Flutterando/modular/issues">Report Bug</a>
    ·
    <a href="https://github.com/Flutterando/modular/issues">Request Feature</a>
  </p>

  <sub>Maintained by <a href="https://www.flutterando.com.br">Flutterando</a></sub>
</div>

<br>

---


<!-- TABLE OF CONTENTS -->

<details>
  <summary>Table of Contents</summary>
  <ol>
    <li><a href="#about-the-project">About The Project</a></li>
    <ol>
      <li><a href="#what-is-modular?">What is Modular?</a></li>
      <li><a href="#ready-to-get-started">Ready to get started?</a></li>
      <li><a href="#common-questions">Common questions</a></li>
    </ol>
  </li>
    <li><a href="#usage">Usage</a></li>     
    <ol>
      <li><a href="#install">Install</a></li>
      <li><a href="#declare-a-module">Declare a module</a></li>
      <li><a href="#bootstrap-with-modularapp">Bootstrap with ModularApp</a></li>
      <li><a href="#navigate">Navigate</a></li>
      <li><a href="#named-outlets">Named outlets</a></li>
      <li><a href="#page-scoped-state">Page-scoped state</a></li>
    </ol>
  </li>
    <li><a href="#contributing">Contributing</a></li>
    <li><a href="#contact">Contact</a></li>
    <li><a href="#contributors">Contributors</a></li>
  </ol>
</details>

---

<br>

<!-- ABOUT THE PROJECT -->
## <div id="about-the-project">:memo: About The Project</div>


Let's find out how to implement a Modular structure in your project.

## <div id="what-is-modular?">What is Modular?</div>

Modular proposes to solve two problems:
- Modularized routes.
- Modularized Dependency Injection.

In a monolithic architecture, where we have our entire application as a single module, we design our software in a quick and
elegant way, taking advantage of all the amazing features of Flutter💙. However, producing a larger app in a "monolithic" way
can generate technical debt in both maintanance and scalability. With this in mind, developers adopted architectural strategies to better divide the code, minimizing the negative impacts on the project's maintainability and scalability..

By better dividing the scope of features, we gain:

- Improved understanding of features.
- Less breaking changes.
- Add new non-conflicting features.
- Less blind spots in the project's main business rule.
- Improved developer turnover.

With a more readable code, we extend the life of the project. See example of a standard MVC with 3 features(Auth, Home, Product):

### A typical MVC

    .
    ├── models                                  # All models      
    │   ├── auth_model.dart                     
    │   ├── home_model.dart                     
    │   └── product_model.dart         
    ├── controller                              # All controllers
    │   ├── auth_controller.dart                     
    │   ├── home_controller.dart                     
    │   └── product_controller.dart             
    ├── views                                   # All views
    │   ├── auth_page.dart                     
    │   ├── home_page.dart                     
    │   └── product_page.dart                   
    ├── core                                    # Tools and utilities
    ├── app_widget.dart                         # Main Widget containing MaterialApp 
    └── main.dart                               # runApp 


Here we have a default structure using MVC. This is incredibly useful in almost every application.

Let's see how the structure looks when we divide by scope: 


### Structure divided by scope

    .                  
    ├── features                                 # All features or Modules 
    │   ├─ auth                                  # Auth's MVC       
    │   │  ├── auth_model.dart   
    │   │  ├── auth_controller.dart  
    │   │  └── auth_page.dart                      
    │   ├─ home                                  # Home's MVC       
    │   │  ├── home_model.dart   
    │   │  ├── home_controller.dart  
    │   │  └── home_page.dart                        
    │   └─ product                               # Product's MVC     
    │      ├── product_model.dart   
    │      ├── product_controller.dart
    │      └── product_page.dart                    
    ├── core                                     # Tools and utilities
    ├── app_widget.dart                          # Main Widget containing MaterialApp 
    └── main.dart                                # runApp 



What we did in this structure was to continue using MVC, but this time in scope. This means that
each feature has its own MVC, and this simple approach solves many scalability and maintainability issues.
We call this approach "Smart Structure". But two things were still Global and clashed with the structure itself, so we created Modular to solve this impasse.

In short: Modular is a solution to modularize the route and dependency injection system, making each scope have
its own routes and injections independent of any other factor in the structure.
We create objects to group the Routes and Injections and call them **Modules**.


## Ready to get started?

Modular is not only ingenious for doing something amazing like componentizing Routes and Dependency Injections, it's amazing
for being able to do all this simply!

Go to the next topic and start your journey towards an intelligent structure.

## Common questions

- Does Modular work with any state management approach?
    - Yes, the dependency injection system is agnostic to any kind of class
     including the reactivity that makes up state management.

- Can I use dynamic routes?
    - Yes! The entire route tree responds as on the Web. You can use dynamic `:params`,
     query strings, relative paths, nested routes and persistent shells (`RouterOutlet`).
     Use a route guard to redirect (e.g. to a 404 or a login page).

- Do I need to create a Module for all features?
    - No. You can create a module only when you think it's necessary or when the feature is no longer a part of
    the scope in which it is being worked on.


## <div id="usage">✨ Usage</div>

> **flutter_modular 7 is a ground-up rewrite.** A **Module** is now exactly the two things that couple a Flutter app — **Dependency Injection + Routes** — declared with a small functional API. State is **page-scoped**, tied to the route lifecycle, so ownership and disposal stop being your problem and the durable truth lives in a repository/service registered in DI. Full, runnable demonstrations (nested routes, `RouterOutlet` shells, named outlets, route guards, per-module DI lifecycle, `arguments`/pop-results) live in [`example/`](example/).

### Install

```yaml
dependencies:
  flutter_modular: ^7.0.0
  material_ui: ^1.12.0
```

or run `flutter pub add flutter_modular material_ui`.

Modular builds its Material pages with [`material_ui`](https://pub.dev/packages/material_ui), so it needs Flutter 3.47 or later, and the app takes its `MaterialApp` and `Theme` from `package:material_ui/material_ui.dart` rather than the deprecated `package:flutter/material.dart`: the page transitions then follow the app's theme.

### Declare a module

A module groups routes and dependency injection. Shared dependencies are registered with `addSingleton`/`add*`, routes with `route(...)`, and submodules with `module(...)`.

```dart
import 'package:flutter_modular/flutter_modular.dart';

final appModule = createModule(register: (c) {
  c
    ..addSingleton<Counter>(Counter.new)                       // shared dependency (SSoT)
    ..route('/', child: (ctx, state) => const HomePage())
    ..route('/details/:id',
        child: (ctx, state) => DetailsPage(id: state.params['id']!));
});
```

### Bootstrap with ModularApp

`ModularApp` is the first widget, above `MaterialApp`. It bootstraps the module, owns the injector, and exposes the router config.

```dart
import 'package:flutter_modular/flutter_modular.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(
      ModularApp(module: appModule, child: const AppRoot()),
    );

class AppRoot extends StatelessWidget {
  const AppRoot({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        routerConfig: ModularApp.routerConfigOf(context),
      );
}
```

### Navigate

```dart
context.pushNamed('/details/42'); // stacks a page (push stays out of the URL)
context.navigate('/');            // replaces the stack (owns the URL, resets history)
context.pop(result);              // pops, delivering a result to the awaiting pushNamed
```

#### Replace in place

`replace` swaps the top page for a new one, which plays the route's transition. `replaceInPlace` swaps the page's content instantly, for moving between siblings (the next product, another account) where a transition and a Back step would get in the way. Like `go_router`'s `replace` it keeps the page, but it builds the content anew where `go_router` keeps its `State`:

```dart
context.replaceInPlace('../2'); // /products/1 → /products/2: no transition, no new history entry
```

- A changed URL replaces the browser's current history entry, and so does another navigation in the same frame.
- The content is built anew: its `State`, page-scoped `provide` state and page storage, such as a list's scroll offset. The shell, its outlets and a feature module both routes share stay.
- With the same transition, the Navigator reuses the page's route: no transition runs, dialogs and sheets above it stay, and the Navigator emits no push or pop. Another transition gets a new route, and dialogs leave with the old one.
- It targets the same stack as `replace`, named outlets included, and swaps only that stack's top page: called from a page below the top, it pops nothing.
- A custom `PageTransition`'s route must build from its current `settings`, as `MaterialPage`'s does, or it keeps showing the replaced page.

### Named outlets

A **named outlet** — Angular's `<router-outlet name>` — shows a route beside the current page instead of replacing it. `c.outlet('sheet')` declares routes in one, or includes a module unchanged, so the same pages work full screen and in the outlet:

```dart
register: (c) => c
  ..module(productsModule)                   // /products/42: a full page
  ..outlet('sheet').module(productsModule);  // /home(sheet:products/42): a sheet

ModularApp(
  module: appModule,
  shellBuilder: (context, child) => Stack(
    children: [child, const RouterOutlet(name: 'sheet')],
  ),
  child: const AppRoot(),
);

context.navigateOutlets({'sheet': '/products/42'}); // opens (or resets) the sheet
context.closeOutlet('sheet');                        // or closeOutlet() inside it
```

A module is included once; an outlet mount reuses that inclusion. A custom `ModularContext` supports `outlet()` by implementing `NamedOutletRegistrar`. The shell is built inside the base page: pages pushed above it cover it, and a new base page gets a new shell. The URL carries each open outlet's top page, and each page an outlet shows is a browser history entry: Back returns to the page below, and a refresh shows the top page alone. Entries are told apart by path: pushing the page already on top adds none, pushes in one frame add one, and Back or Forward onto a repeated page goes to its nearest copy. Outlet guards see the path params; one that keeps redirecting makes the navigation throw, and a URL holding it opens without that outlet. System back reaches an open outlet after the pages above it. `navigate('/home(sheet:products/42)')` replaces the whole location. Outlet groups are read only once the app declares a named-outlet route.

> Flutter's development server can return HTTP 500 when reloading outlet URLs; use a release build with an `index.html` fallback.

### Page-scoped state

State lives 1:1 with a view via `provide` — built in a page-local scope and disposed when the route leaves, so there are no floating globals and no manual `dispose`.

```dart
c.route('/counter',
  provide: (s) => s.addChangeNotifier<CounterViewModel>(CounterViewModel.new),
  child: (ctx, state) => const CounterPage(),
);

// inside the page:
final vm = context.watch<CounterViewModel>(); // rebuilds when the VM notifies

// granular: rebuild only when the selected value changes (provider-style)
final count = context.select<CounterViewModel, int>((vm) => vm.count);
```

<!-- CONTRIBUTING -->
## <div id="contributing">🧑‍💻 Contributing</div>

Contributions are what make the open source community such an amazing place to learn, inspire, and create. Any contributions you make are **greatly appreciated**.

If you have a suggestion that would make this better, please fork the repo and create a pull request. You can also simply open an issue with the appropriate tag.
Don't forget to give the project a star! Thanks again!

1. Fork the Project
2. Create your Feature Branch (`git checkout -b feature/AmazingFeature`)
3. Commit your Changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the Branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

Remember to include a tag, and to follow [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/) and [Semantic Versioning](https://semver.org/) when uploading your commit and/or creating the issue.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- CONTACT V7 -->
## <div id="contact">💬 Contact</div>

Flutterando Community
- [Discord](https://discord.gg/MKPZmtrRb4)
- [Telegram](https://t.me/flutterando)
- [Website](https://www.flutterando.com.br)
- [Youtube Channel](https://www.youtube.com.br/flutterando)
- [Other useful links](https://linktr.ee/flutterando)

<p align="right">(<a href="#readme-top">back to top</a>)</p>


<br>

<!-- CONTRIBUTORS -->
## <div id="contributors">👥 Contributors</div>

<a href="https://github.com/Flutterando/modular/graphs/contributors">
  <img src="https://contrib.rocks/image?repo=flutterando/modular" />
</a>

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- MANTAINED BY -->
## 🛠️ Maintaned by

<br>

<p align="center">
  <a href="https://www.flutterando.com.br">
    <img width="110px" src="https://raw.githubusercontent.com/Flutterando/README-Template/master/readme_assets/logo-flutterando.png">
  </a>
  <p align="center">
    This fork version is maintained by <a href="https://www.flutterando.com.br">Flutterando</a>.
  </p>
</p>
