// Routes definition for Guest Portal - guest-only routes
enum AppRoute {
  // Guest login route (default)
  guestLogin('/guest-login'),

  // Guest authenticated routes
  guestResponsesPreview('/guest-responses-preview'),
  guestDemographicsView('/guest-demographics-view'),
  guestMenuSelectionView('/guest-menu-selection-view'),
  guestPhotoBooth('/guest-photo-booth'),
  guestDemographicsEdit('/guest-demographics-edit'),
  guestMenuSelectionEdit('/guest-menu-selection-edit'),
  guestFeed('/guest-feed'),

  // Guest RSVP response flow routes (public)
  guestResponse('/guest-response'),
  guestCompanions('/guest-companions'),
  guestCompanionsInfo('/guest-companions-info'),
  demographics('/demographics'),
  menuSelection('/menu-selection'),
  thankYou('/thank-you');

  static AppRoute? fromPath(String path) {
    final clean = path.split('?').first;

    AppRoute? best;
    int bestLen = -1;

    for (final r in AppRoute.values) {
      final base = r.path.split('/:').first;
      final matches = clean == base || clean.startsWith('$base/');
      if (matches && base.length > bestLen) {
        best = r;
        bestLen = base.length;
      }
    }
    return best;
  }

  final String path;

  const AppRoute(this.path);
}
