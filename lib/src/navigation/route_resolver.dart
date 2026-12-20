/// Resolves a possibly-relative route [reference] against the [current]
/// location, treating the current route as a DIRECTORY — Modular's relative
/// routes:
///
///  - absolute (`/products`)            → used as-is, [current] ignored;
///  - bare or dot (`dashboard`,         → appended UNDER [current]: from
///    `./dashboard`)                       `/home` both give `/home/dashboard`;
///  - parent (`../settings`)            → climbs one level: from `/home`
///                                          gives `/settings`.
///
/// Query and fragment on the [reference] are preserved (`item?ref=x`).
///
/// This improves on 6.x's raw `Uri.resolve`, which treats `/home` as a FILE and
/// so turns `dashboard` into `/dashboard` (dropping `home`) — surprising when
/// you only meant to go one level deeper. We append a trailing slash to
/// [current] first, so relative references resolve as "inside" it.
Uri resolveRoute(String reference, Uri current) {
  final ref = Uri.parse(reference);
  // Absolute path reference (`/x`): ignore where we are.
  if (ref.hasAbsolutePath) return ref;
  // Treat the current location as a directory, then RFC-resolve against it.
  final dir = current.path.endsWith('/') ? current.path : '${current.path}/';
  return Uri(path: dir).resolveUri(ref);
}

/// The path alone, without empty segments, encoded one way: equal outlet
/// routes get equal locations, so a reported URL reads back unchanged.
Uri canonicalOutletLocation(Uri location) {
  final segments = [
    for (final segment in location.pathSegments)
      if (segment.isNotEmpty) segment,
  ];
  if (segments.isEmpty) return Uri(path: '/');
  return Uri(pathSegments: ['', ...segments]);
}

final _outletNamePattern = RegExp(r'^[\w-]+$');

/// Outlet names are URL group keys (`/home(sheet:card)`).
bool isValidOutletName(String name) => _outletNamePattern.hasMatch(name);

/// Throws an [ArgumentError] when [name] is not a valid outlet name.
void checkOutletName(String name) {
  if (!isValidOutletName(name)) {
    throw ArgumentError.value(name, 'name', 'Invalid outlet name.');
  }
}
