/// Controlled campaign labels only: never URLs, click IDs or user-entered text.
class AcquisitionAttribution {
  static const welcomeVersion = 'smarter_picks_v2';
  static const sources = {
    'instagram',
    'facebook',
    'tiktok',
    'google',
    'youtube',
    'newsletter'
  };
  static const mediums = {
    'paid_social',
    'social',
    'organic_social',
    'cpc',
    'email',
    'referral'
  };
  // Extend these lists when preparing a campaign, before publishing its links.
  static const campaigns = {
    'launch',
    'instagram_launch',
    'diary',
    'watchlist',
    'friends'
  };
  static const creatives = {
    'bio',
    'story',
    'reel',
    'feed',
    'diary_video',
    'watchlist_video',
    'friends_video',
    'ad_1',
    'ad_2',
    'ad_3'
  };
  static const entries = {
    'home',
    'home_footer',
    'welcome',
    'first_open',
    'profile',
    'why_flixie',
    'login',
    'movie_detail',
    'show_detail',
    'guest_diary',
    'guest_watchlist',
    'account_prompt',
    'referral_link',
    'protected_route',
    'social_auth',
    'games',
    'curated_list',
    'search',
    'person_detail',
    'community',
    'collection',
    'settings',
    'unknown'
  };
  static const actions = {
    'watchlist',
    'guest-watchlist',
    'rate',
    'review',
    'log',
    'favorite',
    'season',
    'episode',
    'discussion',
    'read-reviews',
    'watch-options',
    'home',
    'profile',
    'curated-list',
    'post-score',
    'unknown'
  };

  static String entryForPath(String path) {
    if (path.startsWith('/movies/')) return 'movie_detail';
    if (path.startsWith('/shows/')) return 'show_detail';
    if (path.startsWith('/play')) return 'games';
    if (path.startsWith('/flixie-lists')) return 'curated_list';
    if (path.startsWith('/people/')) return 'person_detail';
    if (path.startsWith('/communit')) return 'community';
    if (path.startsWith('/collection')) return 'collection';
    return switch (path) {
      '/' => 'home',
      '/welcome' => 'welcome',
      '/profile' => 'profile',
      '/search' => 'search',
      '/settings' => 'settings',
      '/guest-watchlist' => 'guest_watchlist',
      '/guest-diary' => 'guest_diary',
      _ => 'account_prompt',
    };
  }

  static String controlled(String? value, Set<String> allowed) {
    final normalized = value?.trim().toLowerCase();
    return allowed.contains(normalized) ? normalized! : 'unknown';
  }

  static Map<String, Object>? campaign(Uri uri) {
    if (uri.hasScheme &&
        !(uri.scheme == 'flixie' && uri.host.isEmpty) &&
        (uri.scheme != 'https' ||
            !{'flixie.co.uk', 'www.flixie.co.uk'}.contains(uri.host))) {
      return null;
    }
    final source = controlled(uri.queryParameters['utm_source'], sources);
    if (source == 'unknown') return null;
    return {
      'utm_source': source,
      'utm_medium': controlled(uri.queryParameters['utm_medium'], mediums),
      'utm_campaign':
          controlled(uri.queryParameters['utm_campaign'], campaigns),
      'utm_content': controlled(uri.queryParameters['utm_content'], creatives),
    };
  }
}
