import 'package:flixie_app/core/storage/lru_cache.dart';
import 'availability_alert_attribution.dart';
import 'package:flutter/foundation.dart';

import 'analytics_backend.dart';
import 'posthog_analytics_backend.dart';
import 'acquisition_attribution.dart';
import 'campaign_attribution_store.dart';
import 'analytics_consent.dart';
import 'first_open_analytics_store.dart';
import 'detail_source.dart';
import 'recommendation_attribution.dart';
import '../utils/app_logger.dart';
import '../auth/signup_platform.dart';

enum CatalogueKind { movie, show, person }

/// One route visit. Only use the matching public API model for its label.
class PendingCatalogueOpen {
  PendingCatalogueOpen._(this._id, this._send);

  final int _id;
  Future<void> Function(String?)? _send;

  Future<void> loaded(int id, String label) async {
    if (id == _id) await _finish(label);
  }

  /// An error or early exit can still count as a single, unlabelled visit.
  Future<void> finish() => _finish(null);

  Future<void> _finish(String? label) async {
    final send = _send;
    _send = null;
    await send?.call(label);
  }
}

/// Firebase event names use lowercase_snake_case and describe completed
/// product actions. See docs/analytics.md for the canonical event contract.
class AnalyticsController extends ChangeNotifier {
  AnalyticsController({
    required AnalyticsBackend backend,
    required AnalyticsConsentStore consentStore,
    CampaignAttributionStore? campaignStore,
    FirstOpenAnalyticsStore? firstOpenStore,
    AvailabilityAlertAttribution? availabilityAlerts,
  })  : _backend = backend,
        _consentStore = consentStore,
        _campaignStore = campaignStore,
        _firstOpenStore = firstOpenStore,
        _availabilityAlerts =
            availabilityAlerts ?? AvailabilityAlertAttribution();

  static const approvedEvents = <String, Set<String>>{
    'app_first_open': {},
    'availability_alert_opened': {'alert_kind', 'alert_scope', 'open_surface'},
    'availability_alert_title_opened': {
      'alert_kind',
      'alert_scope',
      'open_surface'
    },
    'availability_alert_watch_logged': {
      'alert_kind',
      'alert_scope',
      'open_surface',
      'content_type',
      'watch_kind',
      'time_to_watch'
    },
    'episode_watched': {'content_type', 'source', 'episode_count'},
    'search_completed': {'search_mode', 'result_count', 'has_results'},
    'search_result_opened': {'search_mode', 'result_type', 'position'},
    'picker_opened': {},
    'picker_results_returned': {'company', 'venue', 'result_count'},
    'picker_choice_made': {'company', 'venue', 'choice_action'},
    'detail_action_tapped': {'content_type', 'action'},
    'detail_tab_selected': {'content_type', 'tab'},
    'campaign_link_opened': {
      'utm_source',
      'utm_medium',
      'utm_campaign',
      'utm_content'
    },
    'signup_viewed': {
      'signup_platform',
      'welcome_version',
      'signup_entry_point',
      'signup_action',
      'utm_source',
      'utm_medium',
      'utm_campaign',
      'utm_content'
    },
    'signup_started': {
      'signup_platform',
      'welcome_version',
      'signup_entry_point',
      'signup_action',
      'utm_source',
      'utm_medium',
      'utm_campaign',
      'utm_content'
    },
    'signup_completed': {
      'signup_platform',
      'welcome_version',
      'signup_entry_point',
      'signup_action',
      'utm_source',
      'utm_medium',
      'utm_campaign',
      'utm_content'
    },
    'taste_signal_added': {'signal_type'},
    'taste_profile_completed': {'signal_count'},
    'content_opened': {'content_type', 'content_id', 'genre', 'source'},
    'person_opened': {
      'person_id',
      'source',
      'parent_content_id',
      'parent_content_type'
    },
    'watchlist_added': {'content_type', 'content_id', 'source'},
    'film_check_in_opened': {'variant'},
    'film_check_in_logged': {'variant'},
    'watch_logged': {
      'content_type',
      'content_id',
      'source',
      'watch_plan_id',
      'plan_type',
      'participant_count'
    },
    'rating_added': {
      'recommendation_experience_version',
      'friend_context_shown',
      'content_type',
      'content_id',
      'source',
      'recommendation_source',
      'position',
      'recommendation_algorithm',
      'recommendation_version',
      'recommendation_reason',
      'predicted_score'
    },
    'review_created': {'content_type', 'content_id', 'source'},
    'recommendation_given': {
      'content_type',
      'content_id',
      'source',
      'recommendation_choice',
      'recommendation_source',
      'position',
      'recommendation_algorithm',
      'recommendation_version',
      'recommendation_reason',
      'predicted_score',
      'recommendation_experience_version',
      'friend_context_shown',
    },
    'recommendation_impression': {
      'recommendation_experience_version',
      'friend_context_shown',
      'content_type',
      'content_id',
      'recommendation_source',
      'position',
      'recommendation_algorithm',
      'recommendation_version',
      'recommendation_reason',
      'predicted_score'
    },
    'recommendation_opened': {
      'recommendation_experience_version',
      'friend_context_shown',
      'content_type',
      'content_id',
      'recommendation_source',
      'position',
      'recommendation_algorithm',
      'recommendation_version',
      'recommendation_reason',
      'predicted_score'
    },
    'recommendation_saved': {
      'recommendation_experience_version',
      'friend_context_shown',
      'content_type',
      'content_id',
      'recommendation_source',
      'position',
      'recommendation_algorithm',
      'recommendation_version',
      'recommendation_reason',
      'predicted_score'
    },
    'recommendation_watched': {
      'recommendation_experience_version',
      'friend_context_shown',
      'content_type',
      'content_id',
      'recommendation_source',
      'position',
      'recommendation_algorithm',
      'recommendation_version',
      'recommendation_reason',
      'predicted_score'
    },
    'friend_invite_sent': {'invite_method', 'source'},
    'friend_invite_opened': {'invite_method', 'source'},
    'friend_invite_converted': {'invite_method', 'source'},
    'friend_connected': {'source'},
    'group_created': {'group_type', 'source'},
    'group_joined': {'group_type', 'source'},
    'group_message_sent': {'group_type', 'source'},
    'watch_plan_voted': {'plan_type', 'source', 'size_bucket'},
    'watch_plan_invite_preview': {'plan_type', 'source', 'size_bucket'},
    'watch_plan_repeated': {'plan_type', 'source', 'size_bucket'},
    'watch_plan_logged': {'plan_type', 'source', 'size_bucket'},
    'watch_plan_created': {
      'size_bucket',
      'watch_plan_id',
      'content_type',
      'content_id',
      'plan_type',
      'participant_count',
      'source'
    },
    'watch_plan_accepted': {
      'size_bucket',
      'watch_plan_id',
      'content_type',
      'content_id',
      'plan_type',
      'participant_count',
      'source'
    },
    'watch_plan_scheduled': {
      'size_bucket',
      'watch_plan_id',
      'content_type',
      'content_id',
      'plan_type',
      'participant_count',
      'source'
    },
    'watch_plan_completed': {
      'size_bucket',
      'watch_plan_id',
      'content_type',
      'content_id',
      'plan_type',
      'participant_count',
      'source'
    },
    'share_created': {'content_type', 'content_id', 'share_type', 'source'},
    'shared_link_opened': {
      'content_type',
      'content_id',
      'share_type',
      'source'
    },
    'shared_link_signup': {'share_type', 'source'},
    // Existing privacy-safe product events retained where no canonical event
    // above represents the action.
    'onboarding_started': {},
    'watchlist_removed': {'content_type', 'content_id', 'source'},
    'content_favourited': {
      'content_type',
      'content_id',
      'source',
      'recommendation_source',
      'position',
      'recommendation_algorithm',
      'recommendation_version',
      'recommendation_reason',
      'predicted_score',
      'recommendation_experience_version',
      'friend_context_shown',
    },
    'content_unfavourited': {
      'content_type',
      'content_id',
      'source',
      'recommendation_source',
      'position',
      'recommendation_algorithm',
      'recommendation_version',
      'recommendation_reason',
      'predicted_score',
      'recommendation_experience_version',
      'friend_context_shown',
    },
    'content_list_added': {'content_type', 'content_id', 'source'},
    'content_list_removed': {'content_type', 'content_id', 'source'},
    'reward_unlocked': {},
    'taste_match_viewed': {},
  };

  static final allowedSources = {
    ...DetailSource.values.map((source) => source.value),
    // Non-detail event origins retained for existing funnels.
    'home',
    'recommendations',
    'friends_activity',
    'profile',
    'social',
    'settings',
    'movie_detail',
    'show_detail',
    'signup',
    'onboarding',
  };
  static const allowedContentTypes = {'movie', 'show'};
  static const allowedInviteMethods = {'referral_link', 'profile', 'unknown'};
  static const allowedGroupTypes = {'public', 'private', 'unknown'};
  static const allowedPlanTypes = {'friend', 'group'};
  static const allowedShareTypes = {
    'movie',
    'show',
    'profile',
    'list',
    'review',
    'watch_plan'
  };

  final AvailabilityAlertAttribution _availabilityAlerts;
  String? _availabilityAccount;
  void bindAvailabilityAccount(String? account) {
    _availabilityAccount = account;
    _availabilityAlerts.configure(account, isEnabled);
  }

  Future<void> availabilityAlertOpened(Map<String, dynamic> payload,
      {String surface = 'push', String? notificationId}) async {
    if (!isEnabled) return;
    final account = _availabilityAccount;
    final parameters = await _availabilityAlerts.opened(payload,
        surface: surface, notificationId: notificationId);
    if (parameters == null || account != _availabilityAccount || !isEnabled) {
      return;
    }
    await logEvent(
        surface == 'inbox'
            ? 'availability_alert_title_opened'
            : 'availability_alert_opened',
        parameters);
  }

  Future<void> availabilityDigestMovieOpened(int id, String date,
      {bool recordOpen = true}) async {
    if (!isEnabled) return;
    final parameters = await _availabilityAlerts.selectMovie(id, date);
    if (parameters != null && recordOpen) {
      await logEvent('availability_alert_title_opened', parameters);
    }
  }

  Future<void> availabilityWatchLogged(
      {required String contentType,
      required int contentId,
      int? episodeId,
      int? seasonNumber}) async {
    if (!isEnabled) return;
    final parameters = await _availabilityAlerts.watched(contentType, contentId,
        episodeId: episodeId, seasonNumber: seasonNumber);
    if (parameters != null) {
      await logEvent('availability_alert_watch_logged', parameters);
    }
  }

  Future<void> episodeWatched(
      {required int showId,
      required int episodeId,
      required int seasonNumber}) async {
    final account = _availabilityAccount;
    await logEvent('episode_watched',
        {'content_type': 'show', 'source': 'show_detail', 'episode_count': 1});
    if (account == _availabilityAccount) {
      await availabilityWatchLogged(
          contentType: 'show',
          contentId: showId,
          episodeId: episodeId,
          seasonNumber: seasonNumber);
    }
  }

  final AnalyticsBackend _backend;
  final AnalyticsConsentStore _consentStore;
  final CampaignAttributionStore? _campaignStore;
  final FirstOpenAnalyticsStore? _firstOpenStore;
  Future<void> _storage = Future.value();
  void _persistCampaign() {
    final snapshot =
        _campaign == null ? null : Map<String, Object>.of(_campaign!);
    _storage = _storage.then((_) => _safely(() async {
          await _campaignStore?.write(snapshot);
        }));
  }

  AnalyticsConsent _consent = AnalyticsConsent.unknown;
  int _consentVersion = 0;
  bool _initialized = false;
  final Set<String> _loggedOnce = {};
  final _impressions = RecentIds(1000);
  String? _lastScreenName;
  Map<String, Object>? _campaign;
  String? _lastCampaignKey;
  Map<String, Object>? _signupContext;
  bool _pendingCampaign = false;

  void campaignLinkOpened(Uri uri) {
    if (_consent == AnalyticsConsent.declined) return;
    final campaign = AcquisitionAttribution.campaign(uri);
    if (campaign == null) return;
    final key = campaign.values.join('|');
    if (_lastCampaignKey == key) return;
    _lastCampaignKey = key;
    _campaign = campaign;
    _pendingCampaign = true;
    if (isEnabled) {
      _persistCampaign();
      _flushCampaign();
    }
  }

  Future<void> _flushCampaign() async {
    if (!_pendingCampaign || !isEnabled) return;
    _pendingCampaign = false;
    await logEvent('campaign_link_opened', _campaign);
  }

  Map<String, Object> signupAttribution({String? entryPoint, String? action}) {
    final entry = AcquisitionAttribution.controlled(
        entryPoint, AcquisitionAttribution.entries);
    if (_signupContext != null &&
        {'login', 'social_auth', 'unknown'}.contains(entry)) {
      return Map.of(_signupContext!);
    }
    final snapshot = <String, Object>{
      'signup_entry_point': entry,
      if (entry == 'first_open')
        'welcome_version': AcquisitionAttribution.welcomeVersion,
      'signup_action': AcquisitionAttribution.controlled(
          action, AcquisitionAttribution.actions),
      ...?_campaign,
    };
    _signupContext = Map.of(snapshot);
    return snapshot;
  }

  void clearAcquisition() {
    _campaign = null;
    _lastCampaignKey = null;
    _signupContext = null;
    _pendingCampaign = false;
    _persistCampaign();
  }

  bool _pendingReferralLinkOpen = false;
  bool _referralLinkOpenLogged = false;

  AnalyticsConsent get consent => _consent;
  bool get isInitialized => _initialized;
  bool get isEnabled => _consent == AnalyticsConsent.accepted;

  Future<void> initialize() async {
    await _firstOpenStore?.prepareLaunch();
    await _safely(() => _backend.setCollectionEnabled(false));
    try {
      _consent = await _consentStore.read();
    } catch (_) {
      _consent = AnalyticsConsent.unknown;
    }
    if (isEnabled) {
      await _safely(() async {
        _campaign = await _campaignStore?.read();
      });
      await _safely(() => _backend.setCollectionEnabled(true));
      await _recordFirstOpen();
    } else if (_consent == AnalyticsConsent.declined) {
      await _firstOpenStore?.decline();
      clearAcquisition();
    }
    _initialized = true;
  }

  Future<void> allow() => _setConsent(AnalyticsConsent.accepted);
  Future<void> decline() => _setConsent(AnalyticsConsent.declined);

  Future<void> _setConsent(AnalyticsConsent value) async {
    if (_consent != value) _consentVersion++;
    _consent = value;
    _availabilityAlerts.configure(_availabilityAccount, isEnabled);
    await _safely(() => _backend.setCollectionEnabled(isEnabled));
    try {
      await _consentStore.write(value);
    } catch (_) {}
    notifyListeners();
    if (value == AnalyticsConsent.accepted) {
      await _recordFirstOpen();
      if (_campaign != null) _persistCampaign();
      await _flushCampaign();
    }
    if (value == AnalyticsConsent.declined) {
      await _firstOpenStore?.decline();
      clearAcquisition();
    }
    if (value == AnalyticsConsent.accepted && _pendingReferralLinkOpen) {
      await referralLinkOpened();
    } else if (value == AnalyticsConsent.declined) {
      _pendingReferralLinkOpen = false;
    }
  }

  Future<void> logEvent(String name, [Map<String, Object>? parameters]) =>
      _logEvent(name, parameters);

  Future<void> _logEvent(String name, Map<String, Object>? parameters,
      {Map<String, Object>? postHogOnly}) async {
    if (!isEnabled || !approvedEvents.containsKey(name)) return;
    final allowedKeys = approvedEvents[name]!;
    var safe = parameters == null
        ? null
        : Map<String, Object>.fromEntries(parameters.entries.where(
            (entry) =>
                allowedKeys.contains(entry.key) &&
                !const {
                  'watch_plan_id',
                  'content_id',
                  'parent_content_id',
                  'person_id'
                }.contains(entry.key),
          ));
    if (safe != null) {
      if (_campaign == null) {
        safe.removeWhere((key, _) => key.startsWith('utm_'));
      }
      final controlled = {
        'utm_source': AcquisitionAttribution.sources,
        'utm_medium': AcquisitionAttribution.mediums,
        'utm_campaign': AcquisitionAttribution.campaigns,
        'utm_content': AcquisitionAttribution.creatives,
        'signup_entry_point': AcquisitionAttribution.entries,
        'signup_action': AcquisitionAttribution.actions,
        'welcome_version': {AcquisitionAttribution.welcomeVersion},
        'recommendation_experience_version': {
          RecommendationAttribution.currentExperienceVersion,
        },
        'recommendation_choice': {'recommend', 'avoid', 'neutral'},
      };
      safe = {
        for (final entry in safe.entries)
          entry.key: controlled.containsKey(entry.key)
              ? AcquisitionAttribution.controlled(
                  entry.value is String ? entry.value as String : null,
                  controlled[entry.key]!)
              : entry.value
      };
      if (safe.containsKey('friend_context_shown') &&
          safe['friend_context_shown'] != 0 &&
          safe['friend_context_shown'] != 1) {
        safe.remove('friend_context_shown');
      }
    }
    // Derive the registration surface here; caller input cannot override it.
    if (const {'signup_viewed', 'signup_started', 'signup_completed'}
        .contains(name)) {
      safe = {...?safe, 'signup_platform': currentSignupPlatform.name};
    }
    if (kDebugMode && verboseFlutterLogs) {
      debugPrint('[Analytics] $name ${safe ?? const {}}');
    }
    await _safely(() => postHogOnly == null
        ? _backend.logEvent(name, safe)
        : _backend.logCatalogueOpen(name, safe, postHogOnly));
  }

  Future<void> _recordFirstOpen() async {
    if (!isEnabled || _firstOpenStore == null) return;
    if (await _firstOpenStore.claim() && isEnabled) {
      await logEvent('app_first_open');
    }
  }

  Future<void> _logOnce(String name, [Map<String, Object>? parameters]) async {
    if (!isEnabled || !_loggedOnce.add(name)) return;
    await logEvent(name, parameters);
  }

  Future<void> screenViewed(String screenName) async {
    if (!isEnabled || screenName == _lastScreenName) return;
    _lastScreenName = screenName;
    if (kDebugMode && verboseFlutterLogs) {
      debugPrint('[Analytics] screen_view {$screenName}');
    }
    await _safely(() => _backend.logScreenView(screenName));
  }

  static const searchModes = {
    'all',
    'movies',
    'shows',
    'people',
    'companies',
    'collections'
  };
  static const detailActions = {
    'watchlist',
    'favourite',
    'list',
    'plan',
    'share',
    'rate',
    'log_watch'
  };
  Future<void> searchCompleted(
          {required String mode, required int resultCount}) =>
      logEvent('search_completed', {
        'search_mode': searchModes.contains(mode) ? mode : 'all',
        'result_count': resultCount.clamp(0, 100000),
        'has_results': resultCount > 0 ? 1 : 0,
      });

  Future<void> pickerOpened() => logEvent('picker_opened');

  Future<void> pickerResultsReturned(
          {required String company,
          required String venue,
          required int resultCount}) =>
      logEvent('picker_results_returned', {
        'company': const {'solo', 'friend', 'group'}.contains(company)
            ? company
            : 'solo',
        'venue': venue == 'cinema' ? 'cinema' : 'streaming',
        'result_count': resultCount.clamp(0, 3),
      });

  Future<void> pickerChoiceMade(
          {required String company,
          required String venue,
          required String action}) =>
      logEvent('picker_choice_made', {
        'company': const {'solo', 'friend', 'group'}.contains(company)
            ? company
            : 'solo',
        'venue': venue == 'cinema' ? 'cinema' : 'streaming',
        'choice_action':
            action == 'plan_created' ? 'plan_created' : 'view_film',
      });
  Future<void> searchResultOpened(
          {required String mode,
          required String resultType,
          required int position}) =>
      logEvent('search_result_opened', {
        'search_mode': searchModes.contains(mode) ? mode : 'all',
        'result_type': const {
          'movie',
          'show',
          'person',
          'collection',
          'company'
        }.contains(resultType)
            ? resultType
            : 'unknown',
        'position': position.clamp(1, 10000),
      });
  Future<void> detailActionTapped(
      {required String contentType, required String action}) async {
    if (!detailActions.contains(action)) return;
    await logEvent('detail_action_tapped',
        {'content_type': _contentType(contentType), 'action': action});
  }

  Future<void> detailTabSelected(
      {required String contentType, required String tab}) async {
    if (!const {'overview', 'reviews', 'activity', 'details', 'episodes'}
        .contains(tab)) {
      return;
    }
    await logEvent('detail_tab_selected',
        {'content_type': _contentType(contentType), 'tab': tab});
  }

  Future<void> signupViewed(Map<String, Object> attribution) =>
      logEvent('signup_viewed', attribution);
  Future<void> signupStarted([Map<String, Object>? attribution]) =>
      attribution == null
          ? _logOnce('signup_started')
          : logEvent('signup_started', attribution);
  Future<void> signupCompleted([Map<String, Object>? attribution]) async {
    if (attribution == null) {
      await _logOnce('signup_completed');
    } else {
      await logEvent('signup_completed', attribution);
    }
    clearAcquisition();
  }

  Future<void> tasteSignalAdded({required String signalType}) =>
      logEvent('taste_signal_added', {'signal_type': signalType});
  Future<void> tasteProfileCompleted({required int signalCount}) => _logOnce(
      'taste_profile_completed', {'signal_count': signalCount.clamp(0, 100)});

  PendingCatalogueOpen? beginCatalogueOpen({
    required CatalogueKind kind,
    required String routeId,
    required bool? isAuthenticated,
    required DetailSource source,
    String? parentContentType,
  }) {
    final id = int.tryParse(routeId);
    if (!isEnabled || id == null || id <= 0 || id > 2147483647) return null;
    final version = _consentVersion;
    return PendingCatalogueOpen._(id, (label) async {
      if (!isEnabled || version != _consentVersion) return;
      final platform = currentSignupPlatform;
      final clean = label?.trim().replaceAll(RegExp(r'\s+'), ' ');
      final valid = clean != null &&
          clean.isNotEmpty &&
          clean != 'Untitled' &&
          clean.length <= 300 &&
          !RegExp(r'[\x00-\x1f\x7f]|https?://|www\.|\S+@\S+\.\S+',
                  caseSensitive: false)
              .hasMatch(clean);
      final person = kind == CatalogueKind.person;
      final extra = platform == SignupPlatform.ios ||
              platform == SignupPlatform.android
          ? <String, Object>{
              'app_platform': platform.name,
              // A delayed open must not inherit the next screen from the SDK.
              r'$screen_name': switch (kind) {
                CatalogueKind.movie => 'Movie Detail',
                CatalogueKind.show => 'Show Detail',
                CatalogueKind.person => 'Person Detail',
              },
              if (isAuthenticated != null) 'is_authenticated': isAuthenticated,
              'content_type': kind.name,
              '${kind.name}_id': id,
              if (valid) (person ? 'person_name' : '${kind.name}_title'): clean,
            }
          : null;
      await _logEvent(
          person ? 'person_opened' : 'content_opened',
          {
            'source': _source(source.value),
            if (!person) 'content_type': kind.name,
            if (person &&
                (parentContentType == 'movie' || parentContentType == 'show'))
              'parent_content_type': parentContentType!,
          },
          postHogOnly: extra);
    });
  }

  Future<void> contentOpened({
    required String contentType,
    required int contentId,
    String? genre,
    String source = 'unknown',
  }) =>
      logEvent('content_opened', {
        'content_type': _contentType(contentType),
        'content_id': contentId,
        if (genre?.trim().isNotEmpty == true) 'genre': genre!.trim(),
        'source': _source(source),
      });

  Future<void> personOpened({
    required int personId,
    String source = 'unknown',
    int? parentContentId,
    String? parentContentType,
  }) =>
      logEvent('person_opened', {
        'person_id': personId,
        'source': _source(source),
        if (parentContentId != null) 'parent_content_id': parentContentId,
        if (parentContentType == 'movie' || parentContentType == 'show')
          'parent_content_type': parentContentType!,
      });

  Future<void> watchlistAdded(
          {required String contentType,
          required int contentId,
          String source = 'unknown'}) =>
      _contentEvent('watchlist_added', contentType, contentId, source);
  Future<void> watchlistRemoved(
          {required String contentType,
          required int contentId,
          String source = 'unknown'}) =>
      _contentEvent('watchlist_removed', contentType, contentId, source);
  Future<void> watchLogged({
    required String contentType,
    required int contentId,
    String source = 'unknown',
    bool? recommended,
    RecommendationAttribution? recommendation,
    String? watchPlanId,
    String? planType,
    int? participantCount,
  }) async {
    final account = _availabilityAccount;
    await logEvent('watch_logged', {
      'content_type': _contentType(contentType),
      'content_id': contentId,
      'source': _source(source),
      if (watchPlanId?.isNotEmpty == true) 'watch_plan_id': watchPlanId!,
      if (planType != null) 'plan_type': _planType(planType),
      if (participantCount != null)
        'participant_count': participantCount.clamp(1, 100),
    });
    if (account == _availabilityAccount && contentType == 'movie') {
      await availabilityWatchLogged(
          contentType: contentType, contentId: contentId);
    }
    if (recommended != null) {
      await recommendationGiven(
          contentType: contentType,
          contentId: contentId,
          source: source,
          choice: recommended ? 'recommend' : 'avoid',
          recommendation: recommendation);
    }
  }

  Future<void> ratingAdded({
    required String contentType,
    required int contentId,
    String source = 'unknown',
    RecommendationAttribution? recommendation,
    String? recommendationChoice,
  }) async {
    await logEvent('rating_added', {
      'content_type': _contentType(contentType),
      'content_id': contentId,
      'source': _source(source),
      ...?recommendation?.analyticsParameters,
    });
    if (recommendationChoice != null) {
      await recommendationGiven(
          contentType: contentType,
          contentId: contentId,
          source: source,
          choice: recommendationChoice,
          recommendation: recommendation);
    }
  }

  Future<void> reviewCreated(
      {required String contentType,
      required int contentId,
      String source = 'unknown',
      bool? recommended}) async {
    await _contentEvent('review_created', contentType, contentId, source);
    if (recommended != null) {
      await recommendationGiven(
          contentType: contentType,
          contentId: contentId,
          source: source,
          choice: recommended ? 'recommend' : 'avoid');
    }
  }

  Future<void> recommendationGiven(
      {required String contentType,
      required int contentId,
      required String choice,
      String source = 'unknown',
      RecommendationAttribution? recommendation}) async {
    final normalized = switch (choice) {
      'recommend' => 'recommend',
      'avoid' || 'not-recommend' => 'avoid',
      'neutral' => 'neutral',
      _ => null,
    };
    if (normalized == null) return;
    await logEvent('recommendation_given', {
      'content_type': _contentType(contentType),
      'content_id': contentId,
      'source': _source(source),
      'recommendation_choice': normalized,
      ...?recommendation?.analyticsParameters,
    });
  }

  Future<void> recommendationImpression(
      {required RecommendationAttribution attribution}) async {
    if (!isEnabled) return;
    final key =
        '${attribution.source}:${attribution.algorithm}:${attribution.version}:${attribution.contentId}:${attribution.position}:${attribution.friendContextShown}';
    if (!_impressions.add(key)) return;
    await _recommendationEvent('recommendation_impression', attribution);
  }

  Future<void> recommendationOpened(
          {required RecommendationAttribution attribution}) =>
      _recommendationEvent('recommendation_opened', attribution);
  Future<void> recommendationSaved(
          {required RecommendationAttribution attribution}) =>
      _recommendationEvent('recommendation_saved', attribution);
  Future<void> recommendationWatched(
          {required RecommendationAttribution attribution}) =>
      _recommendationEvent('recommendation_watched', attribution);

  Future<void> friendInviteSent(
          {String inviteMethod = 'unknown', String source = 'unknown'}) =>
      logEvent('friend_invite_sent', {
        'invite_method': _inviteMethod(inviteMethod),
        'source': _source(source)
      });
  Future<void> friendInviteOpened(
          {String inviteMethod = 'unknown', String source = 'unknown'}) =>
      logEvent('friend_invite_opened', {
        'invite_method': _inviteMethod(inviteMethod),
        'source': _source(source)
      });

  /// Records an installed-app referral link open after consent. If the link
  /// launches before the first-run consent choice, it is held only in memory
  /// and emitted if the user subsequently accepts analytics.
  Future<void> referralLinkOpened() async {
    if (_referralLinkOpenLogged) return;
    if (consent == AnalyticsConsent.unknown) {
      _pendingReferralLinkOpen = true;
      return;
    }
    _pendingReferralLinkOpen = false;
    if (!isEnabled) return;
    _referralLinkOpenLogged = true;
    await friendInviteOpened(
      inviteMethod: 'referral_link',
      source: 'shared_link',
    );
    await sharedLinkOpened(
      shareType: 'profile',
      source: 'shared_link',
    );
  }

  Future<void> friendInviteConverted(
          {String inviteMethod = 'unknown', String source = 'unknown'}) =>
      _logOnce('friend_invite_converted', {
        'invite_method': _inviteMethod(inviteMethod),
        'source': _source(source)
      });
  Future<void> friendConnected({String source = 'unknown'}) =>
      logEvent('friend_connected', {'source': _source(source)});

  Future<void> groupCreated(
          {required String groupType, String source = 'unknown'}) =>
      logEvent('group_created',
          {'group_type': _groupType(groupType), 'source': _source(source)});
  Future<void> groupJoined(
          {required String groupType, String source = 'unknown'}) =>
      logEvent('group_joined',
          {'group_type': _groupType(groupType), 'source': _source(source)});
  Future<void> groupMessageSent(
          {required String groupType, String source = 'group'}) =>
      logEvent('group_message_sent',
          {'group_type': _groupType(groupType), 'source': _source(source)});

  Future<void> watchPlanCreated(
          {String? watchPlanId,
          int? contentId,
          String contentType = 'movie',
          required String planType,
          int? participantCount,
          String source = 'unknown'}) =>
      _watchPlanEvent('watch_plan_created', watchPlanId, contentId, contentType,
          planType, participantCount, source);
  Future<void> watchPlanAccepted(
          {String? watchPlanId,
          int? contentId,
          String contentType = 'movie',
          required String planType,
          int? participantCount,
          String source = 'unknown'}) =>
      _watchPlanEvent('watch_plan_accepted', watchPlanId, contentId,
          contentType, planType, participantCount, source);
  Future<void> watchPlanScheduled(
          {String? watchPlanId,
          int? contentId,
          String contentType = 'movie',
          required String planType,
          int? participantCount,
          String source = 'unknown'}) =>
      _watchPlanEvent('watch_plan_scheduled', watchPlanId, contentId,
          contentType, planType, participantCount, source);
  Future<void> watchPlanCompleted(
          {String? watchPlanId,
          int? contentId,
          String contentType = 'movie',
          required String planType,
          int? participantCount,
          String source = 'unknown'}) =>
      _watchPlanEvent('watch_plan_completed', watchPlanId, contentId,
          contentType, planType, participantCount, source);

  Future<void> shareCreated(
          {required String shareType,
          String? contentType,
          int? contentId,
          String source = 'unknown'}) =>
      logEvent('share_created', {
        'share_type': _shareType(shareType),
        if (contentType != null) 'content_type': _contentType(contentType),
        if (contentId != null) 'content_id': contentId,
        'source': _source(source)
      });
  Future<void> sharedLinkOpened(
          {required String shareType,
          String? contentType,
          int? contentId,
          String source = 'shared_link'}) =>
      logEvent('shared_link_opened', {
        'share_type': _shareType(shareType),
        if (contentType != null) 'content_type': _contentType(contentType),
        if (contentId != null) 'content_id': contentId,
        'source': _source(source)
      });
  Future<void> sharedLinkSignup({required String shareType}) => _logOnce(
      'shared_link_signup',
      {'share_type': _shareType(shareType), 'source': 'signup'});

  Future<void> _contentEvent(
          String event, String type, int id, String source) =>
      logEvent(event, {
        'content_type': _contentType(type),
        'content_id': id,
        'source': _source(source)
      });
  Future<void> _recommendationEvent(
          String event, RecommendationAttribution attribution) =>
      logEvent(event, attribution.analyticsParameters);
  Future<void> _watchPlanEvent(String event, String? watchPlanId, int? id,
          String type, String planType, int? count, String source) =>
      logEvent(event, {
        if (watchPlanId?.isNotEmpty == true) 'watch_plan_id': watchPlanId!,
        if (id != null) 'content_id': id,
        'content_type': _contentType(type),
        'plan_type': _planType(planType),
        if (count != null) 'participant_count': count.clamp(1, 100),
        'source': _source(source)
      });

  String _source(String value) =>
      allowedSources.contains(value) ? value : 'unknown';
  String _contentType(String value) =>
      allowedContentTypes.contains(value) ? value : 'movie';
  String _inviteMethod(String value) =>
      allowedInviteMethods.contains(value) ? value : 'unknown';
  String _groupType(String value) =>
      allowedGroupTypes.contains(value) ? value : 'unknown';
  String _planType(String value) =>
      allowedPlanTypes.contains(value) ? value : 'friend';
  String _shareType(String value) =>
      allowedShareTypes.contains(value) ? value : 'movie';

  Future<void> _safely(Future<void> Function() operation) async {
    try {
      await operation();
    } catch (_) {}
  }

  // Compatibility wrappers keep existing call sites on the canonical events.
  Future<void> onboardingStarted() => _logOnce('onboarding_started');
  Future<void> favouriteSelected({required int favouriteCount}) =>
      tasteSignalAdded(signalType: 'favourite_movie');
  Future<void> onboardingCompleted({required int favouriteCount}) =>
      tasteProfileCompleted(signalCount: favouriteCount);
  Future<void> watchlistItemAdded({required String source}) =>
      watchlistAdded(contentType: 'movie', contentId: 0, source: source);
  Future<void> watchlistItemRemoved({required String source}) => logEvent(
      'watchlist_removed',
      {'content_type': 'movie', 'content_id': 0, 'source': _source(source)});
  Future<void> movieFavourited(
          {String source = 'unknown',
          RecommendationAttribution? recommendation}) =>
      logEvent('content_favourited', {
        'content_type': 'movie',
        'content_id': 0,
        'source': _source(source),
        ...?recommendation?.analyticsParameters
      });
  Future<void> movieUnfavourited(
          {String source = 'unknown',
          RecommendationAttribution? recommendation}) =>
      logEvent('content_unfavourited', {
        'content_type': 'movie',
        'content_id': 0,
        'source': _source(source),
        ...?recommendation?.analyticsParameters
      });
  Future<void> showFavourited({String source = 'unknown'}) => logEvent(
      'content_favourited',
      {'content_type': 'show', 'content_id': 0, 'source': _source(source)});
  Future<void> showUnfavourited() => logEvent('content_unfavourited',
      {'content_type': 'show', 'content_id': 0, 'source': 'unknown'});
  Future<void> movieAddedToWatchlist() =>
      watchlistAdded(contentType: 'movie', contentId: 0);
  Future<void> movieRemovedFromWatchlist() => logEvent('watchlist_removed',
      {'content_type': 'movie', 'content_id': 0, 'source': 'unknown'});
  Future<void> showAddedToWatchlist() =>
      watchlistAdded(contentType: 'show', contentId: 0);
  Future<void> showRemovedFromWatchlist() => logEvent('watchlist_removed',
      {'content_type': 'show', 'content_id': 0, 'source': 'unknown'});
  Future<void> movieAddedToList() => logEvent('content_list_added',
      {'content_type': 'movie', 'content_id': 0, 'source': 'list'});
  Future<void> movieRemovedFromList() => logEvent('content_list_removed',
      {'content_type': 'movie', 'content_id': 0, 'source': 'list'});
  Future<void> showAddedToList() => logEvent('content_list_added',
      {'content_type': 'show', 'content_id': 0, 'source': 'list'});
  Future<void> showRemovedFromList() => logEvent('content_list_removed',
      {'content_type': 'show', 'content_id': 0, 'source': 'list'});
  Future<void> ratingSaved({required String source}) => ratingAdded(
      contentType: source == 'show_detail' ? 'show' : 'movie',
      contentId: 0,
      source: source);
  Future<void> friendRequestSent() => friendInviteSent(source: 'profile');
  Future<void> watchInvitationSent({required String recipientType}) =>
      watchPlanCreated(
          planType: recipientType == 'group' ? 'group' : 'friend',
          source: recipientType == 'group' ? 'group' : 'profile');
  Future<void> watchInvitationAccepted({required String recipientType}) =>
      watchPlanAccepted(
          planType: recipientType == 'group' ? 'group' : 'friend',
          source: recipientType == 'group' ? 'group' : 'notification');
  Future<void> watchScheduled({required String recipientType}) =>
      watchPlanScheduled(
          planType: recipientType == 'group' ? 'group' : 'friend',
          source: recipientType == 'group' ? 'group' : 'watch_plan');
  Future<void> referralInviteShared() =>
      friendInviteSent(inviteMethod: 'referral_link', source: 'profile');
  Future<void> referralQualified() =>
      friendInviteConverted(inviteMethod: 'referral_link', source: 'signup');
  Future<void> rewardUnlocked() => _logOnce('reward_unlocked');
  Future<void> tasteMatchViewed() => logEvent('taste_match_viewed');
  Future<void> matchedMovieInvitationSent() =>
      watchPlanCreated(planType: 'friend', source: 'recommendations');
}
