/// Paths used by the router and by screens that navigate.
///
/// Screens use these constants instead of typing the path again.
abstract final class AppRoutes {
  /// Spinner shown until the first sign-in check finishes.
  static const String splash = '/splash';

  /// Email and password sign-in.
  static const String login = '/login';

  /// New account. Opened with push so the person can return to login.
  static const String register = '/register';

  /// Approved places. This is the top-level screen after sign-in.
  static const String home = '/';

  /// New place form.
  static const String addPlace = '/place/add';

  /// One place. [id] is the place document id.
  static String place(String id) => '/place/$id';

  /// Edit form for [id].
  static String editPlace(String id) => '/place/$id/edit';

  /// The signed-in person's own places.
  static const String profile = '/profile';

  /// Pending places. Only an admin may stay on this path.
  static const String admin = '/admin';
}
