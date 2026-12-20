import 'package:flutter/widgets.dart';

import '../route/modular_route.dart';
import '../route/route_state.dart';

/// Translates between the platform's [RouteInformation] (the URL) and our
/// [RouteState]; route matching happens in the delegate. Uses the modern `uri`
/// API (no deprecated `location`).
class ModularRouteInformationParser extends RouteInformationParser<RouteState> {
  ModularRouteInformationParser({this.routes});

  /// Outlet groups are read once these declare a named-outlet route.
  final RouteCollection? routes;

  @override
  Future<RouteState> parseRouteInformation(
    RouteInformation routeInformation,
  ) async {
    return readLocation(routeInformation.uri, routes);
  }

  @override
  RouteInformation restoreRouteInformation(RouteState configuration) {
    return RouteInformation(uri: configuration.location);
  }
}

/// Named outlet names declared by [routes].
Set<String> declaredOutlets(RouteCollection routes) => {
  for (final route in routes.routes)
    if (route.outlet case final outlet?) outlet,
};

/// Apps without named-outlet routes keep `(name:path)` in the primary path;
/// otherwise a trailing group counts as outlets only when every name in it is
/// declared in [routes].
RouteState readLocation(Uri location, RouteCollection? routes) {
  if (routes == null) return RouteState(uri: location);
  final declared = declaredOutlets(routes);
  if (declared.isEmpty) return RouteState(uri: location);
  final parsed = RouteState.fromLocation(location);
  if (parsed.outlets.isEmpty || parsed.outlets.keys.every(declared.contains)) {
    return parsed;
  }
  return RouteState(
    uri: Uri(
      path: location.path.isEmpty ? '/' : location.path,
      query: location.hasQuery ? location.query : null,
      fragment: location.hasFragment ? location.fragment : null,
    ),
  );
}
