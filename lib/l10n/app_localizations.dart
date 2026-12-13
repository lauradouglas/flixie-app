import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('en', 'GB'),
    Locale('en', 'US')
  ];

  /// Regional English copy in settings_screen.dart.
  ///
  /// In en, this message translates to:
  /// **'Personalisation'**
  String get personalisation;

  /// Regional English copy in help_support_screen.dart.
  ///
  /// In en, this message translates to:
  /// **'Watchlist, Watched & Favourites'**
  String get watchlistWatchedFavourites;

  /// Regional English copy in help_support_screen.dart.
  ///
  /// In en, this message translates to:
  /// **'How do I add a film to my favourites?'**
  String get howDoIAddAMovieToMyFavourites;

  /// Regional English copy in help_support_screen.dart.
  ///
  /// In en, this message translates to:
  /// **'On a film\'s detail page, tap the heart icon. It will turn purple to confirm it\'s been added. Your favourites are displayed on your profile for easy access.'**
  String get onAMovieSDetailPageTapTheHeartIconItWill;

  /// Regional English copy in favorite_genres_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'Favourite genres updated.'**
  String get favouriteGenresUpdated;

  /// Regional English copy in favorite_genres_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'Favourite Genres'**
  String get favouriteGenres;

  /// Regional English copy in icon_color_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'Failed to update colour. Please try again.'**
  String get failedToUpdateColourPleaseTryAgain;

  /// Regional English copy in icon_color_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'Avatar Colour'**
  String get avatarColour;

  /// Regional English copy in icon_color_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'Tap a colour to apply it to your avatar.'**
  String get tapAColourToApplyItToYourAvatar;

  /// Regional English copy in home_hero_card.dart.
  ///
  /// In en, this message translates to:
  /// **'No friends have saved or favourited this yet'**
  String get noFriendsHaveSavedOrFavouritedThisYet;

  /// Regional English copy in find_tonights_film_section.dart.
  ///
  /// In en, this message translates to:
  /// **'Get a personalised recommendation based on your mood and favourite genres.'**
  String get getAPersonalisedRecommendationBasedOnYourMoodAndFavouriteGenres;

  /// Regional English copy in recommendation_generating_card.dart.
  ///
  /// In en, this message translates to:
  /// **'Taste, favourites and a little sparkle'**
  String get tasteFavouritesAndALittleSparkle;

  /// Regional English copy in share_card_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get colour;

  /// Regional English copy in pip_games_screen.dart.
  ///
  /// In en, this message translates to:
  /// **'Match the outfits. Find your favourites.'**
  String get matchTheOutfitsFindYourFavourites;

  /// Regional English copy in my_pip_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'Find My Pip in Settings under Personalisation.'**
  String get findMyPipInSettingsUnderPersonalisation;

  /// Regional English copy in watch_request_actions.dart.
  ///
  /// In en, this message translates to:
  /// **'Watch plan cancelled for everyone'**
  String get watchPlanCancelledForEveryone;

  /// Regional English copy in community_people_screen.dart.
  ///
  /// In en, this message translates to:
  /// **'People who share your favourite films. Only their public favourites appear here.'**
  String
      get peopleWhoShareYourFavouriteFilmsOnlyTheirPublicFavouritesAppearHere;

  /// Regional English copy in community_people_screen.dart.
  ///
  /// In en, this message translates to:
  /// **'No matches yet. Add favourite films to your profile to help find people with similar taste.'**
  String get noMatchesYetAddFavouriteFilmsToYourProfileToHelpFind;

  /// Regional English copy in community_poll_composer.dart.
  ///
  /// In en, this message translates to:
  /// **'Pick your favourite, or add another title to the poll.'**
  String get pickYourFavouriteOrAddAnotherTitleToThePoll;

  /// Regional English copy in guest_favourites_teaser.dart.
  ///
  /// In en, this message translates to:
  /// **'Favourite films'**
  String get favouriteFilms;

  /// Regional English copy in community_space_screen.dart.
  ///
  /// In en, this message translates to:
  /// **'Find your next favourite'**
  String get findYourNextFavourite;

  /// Regional English copy in community_preferences.dart.
  ///
  /// In en, this message translates to:
  /// **'Show bio and favourites'**
  String get showBioAndFavourites;

  /// Regional English copy in community_preferences.dart.
  ///
  /// In en, this message translates to:
  /// **'Include my bio and favourite films. Public favourites can help people find me through similar taste.'**
  String get includeMyBioAndFavouriteFilmsPublicFavouritesCanHelpPeopleFind;

  /// Regional English copy in community_preferences.dart.
  ///
  /// In en, this message translates to:
  /// **'Show favourite genres'**
  String get showFavouriteGenres;

  /// Regional English copy in community_preferences.dart.
  ///
  /// In en, this message translates to:
  /// **'Include my favourite genres in my public profile.'**
  String get includeMyFavouriteGenresInMyPublicProfile;

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelled;

  /// Regional English copy in guest_favourites_teaser.dart.
  ///
  /// In en, this message translates to:
  /// **'Favourite shows'**
  String get favouriteShows;

  /// Regional English copy in guest_favourites_teaser.dart.
  ///
  /// In en, this message translates to:
  /// **'Favourite people'**
  String get favouritePeople;

  /// Regional English copy in featured_person_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'Favourite {value1}'**
  String favouriteRole(String value1);

  /// Regional English copy in featured_person_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'Directing favourites appear first. Use All people for other credits.'**
  String get directingFavouritesAppearFirstUseAllPeopleForOtherCredits;

  /// Regional English copy in featured_person_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'Acting favourites appear first. You choose who to feature as your {value1}.'**
  String actingFavouritesAppearFirstYouChooseWhoToFeatureAsYour(String value1);

  /// Regional English copy in featured_person_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'Search favourite people'**
  String get searchFavouritePeople;

  /// Regional English copy in featured_person_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'No matching favourites. Try another name or All people.'**
  String get noMatchingFavouritesTryAnotherNameOrAllPeople;

  /// Regional English copy in featured_person_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'Your favourite people stay saved.'**
  String get yourFavouritePeopleStaySaved;

  /// Regional English copy in signup_title_grid.dart.
  ///
  /// In en, this message translates to:
  /// **'Added to favourites'**
  String get addedToFavourites;

  /// Regional English copy in profile_favourite_people.dart.
  ///
  /// In en, this message translates to:
  /// **'Add favourite people'**
  String get addFavouritePeople;

  /// Regional English copy in profile_favourite_people.dart.
  ///
  /// In en, this message translates to:
  /// **'Edit favourite {value1}'**
  String editFavourite(String value1);

  /// Regional English copy in profile_stats_row.dart.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get favourites;

  /// Regional English copy in profile_favourites_library.dart.
  ///
  /// In en, this message translates to:
  /// **'Add favourite films'**
  String get addFavouriteFilms;

  /// Regional English copy in profile_favourites_library.dart.
  ///
  /// In en, this message translates to:
  /// **'Add favourite shows'**
  String get addFavouriteShows;

  /// Regional English copy in favourite_poster_rail.dart.
  ///
  /// In en, this message translates to:
  /// **'Favourite films'**
  String get favouriteMovies;

  /// Regional English copy in favorite_movies_section.dart.
  ///
  /// In en, this message translates to:
  /// **'See all favourite films'**
  String get seeAllFavouriteMovies;

  /// Regional English copy in favorite_movies_section.dart.
  ///
  /// In en, this message translates to:
  /// **'No favourite films yet.'**
  String get noFavouriteMoviesYet;

  /// Regional English copy in favorite_movies_section.dart.
  ///
  /// In en, this message translates to:
  /// **'Favourite Movies'**
  String get favouriteMovies2;

  /// Regional English copy in favourite_ranking_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'Favourite {value1} ranking saved'**
  String favouriteRankingSaved(String value1);

  /// Regional English copy in favourite_ranking_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'Rank favourite {value1}'**
  String rankFavourite(String value1);

  /// Regional English copy in favourite_ranking_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'Your favourites, in your order.'**
  String get yourFavouritesInYourOrder;

  /// Regional English copy in change_avatar_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'Avatar customisation saved'**
  String get avatarCustomisationSaved;

  /// Regional English copy in profile_milestone_badges.dart.
  ///
  /// In en, this message translates to:
  /// **'Customise avatar'**
  String get customiseAvatar;

  /// Regional English copy in profile_milestone_badges.dart.
  ///
  /// In en, this message translates to:
  /// **'Customise badges'**
  String get customiseBadges;

  /// Regional English copy in notification_inbox_card.dart.
  ///
  /// In en, this message translates to:
  /// **'This plan has been cancelled.'**
  String get thisPlanHasBeenCancelled;

  /// Regional English copy in favourite_limit_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'1 favourite removed'**
  String get step1FavouriteRemoved;

  /// Regional English copy in favourite_limit_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'{value1} favourites removed'**
  String favouritesRemoved(String value1);

  /// Regional English copy in favourite_limit_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'Could not remove those favourites. Please try again.'**
  String get couldNotRemoveThoseFavouritesPleaseTryAgain;

  /// Regional English copy in favourite_limit_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'Which favourite should make room?'**
  String get whichFavouriteShouldMakeRoom;

  /// Regional English copy in favourite_limit_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'Manage favourite {value1}'**
  String manageFavourite(String value1);

  /// Regional English copy in favourite_limit_sheet.dart.
  ///
  /// In en, this message translates to:
  /// **'Select favourites to remove'**
  String get selectFavouritesToRemove;

  /// Regional English copy in favourite_poster_rail.dart.
  ///
  /// In en, this message translates to:
  /// **'Favourite films & shows'**
  String get favouriteFilmsShows;

  /// Regional English copy in favourite_poster_rail.dart.
  ///
  /// In en, this message translates to:
  /// **'Close favourites'**
  String get closeFavourites;

  /// Regional English copy in favourite_poster_rail.dart.
  ///
  /// In en, this message translates to:
  /// **'No favourite {value1} yet.'**
  String noFavouriteYet(String value1);

  /// Regional English copy in favourite_poster_rail.dart.
  ///
  /// In en, this message translates to:
  /// **'{value1} favourites'**
  String favouriteCount(String value1);

  /// Regional English copy in favourite_poster_rail.dart.
  ///
  /// In en, this message translates to:
  /// **'{value1} of {value2} favourites'**
  String ofFavourites(String value1, String value2);

  /// Regional English copy in movie_taste_badge.dart.
  ///
  /// In en, this message translates to:
  /// **'Based on your favourite genres: {value1}'**
  String basedOnYourFavouriteGenres(String value1);

  /// Regional English copy in friend_profile_content.dart.
  ///
  /// In en, this message translates to:
  /// **'{value1} shared favourites'**
  String sharedFavourites(String value1);

  /// Regional English copy in guest_home_screen.dart.
  ///
  /// In en, this message translates to:
  /// **'Create an account to join the conversation and share your favourites.'**
  String get createAnAccountToJoinTheConversationAndShareYourFavourites;

  /// Regional English copy in guest_access.dart.
  ///
  /// In en, this message translates to:
  /// **'Create an account and we’ll add it to your favourites. Add a few more afterwards if you like.'**
  String get createAnAccountAndWeLlAddItToYourFavouritesAdd;

  /// Regional English copy in why_flixie_screen.dart.
  ///
  /// In en, this message translates to:
  /// **'Plus Pick for Us, TV progress, favourite rankings and a little friendly competition with Pip.'**
  String get plusPickForUsTVProgressFavouriteRankingsAndALittleFriendly;

  /// Regional English copy in guest_favourites_teaser.dart.
  ///
  /// In en, this message translates to:
  /// **'Your favourites, your order.'**
  String get yourFavouritesYourOrder;

  /// Regional English copy in guest_favourites_teaser.dart.
  ///
  /// In en, this message translates to:
  /// **'Rank your favourite films and shows. Put your favourite people on your profile, too.'**
  String get rankYourFavouriteFilmsAndShowsPutYourFavouritePeopleOnYour;

  /// Regional English copy in guest_favourites_teaser.dart.
  ///
  /// In en, this message translates to:
  /// **'A profile full of your kind of favourites.'**
  String get aProfileFullOfYourKindOfFavourites;

  /// Regional English copy in bookmark_signup_context.dart.
  ///
  /// In en, this message translates to:
  /// **'Your favourites, diary and opinions - all in one profile.'**
  String get yourFavouritesDiaryAndOpinionsAllInOneProfile;

  /// Regional English copy in bookmark_signup_context.dart.
  ///
  /// In en, this message translates to:
  /// **'After signup, choose your first watchlist pick, favourite or diary entry.'**
  String get afterSignupChooseYourFirstWatchlistPickFavouriteOrDiaryEntry;

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'Your favourite'**
  String get yourFavourite;

  /// Regional English copy in bookmark_signup_context.dart.
  ///
  /// In en, this message translates to:
  /// **'We’ll save it after you create your account. You can personalise Flixie afterwards.'**
  String get weLlSaveItAfterYouCreateYourAccountYouCanPersonalise;

  /// Regional English copy in bookmark_signup_context.dart.
  ///
  /// In en, this message translates to:
  /// **'Create your account, then pick up right here. Personalise Flixie afterwards.'**
  String get createYourAccountThenPickUpRightHerePersonaliseFlixieAfterwards;

  /// Regional English copy in movie_detail_action_flow.dart.
  ///
  /// In en, this message translates to:
  /// **'Save your favourites'**
  String get saveYourFavourites;

  /// Regional English copy in movie_detail_action_flow.dart.
  ///
  /// In en, this message translates to:
  /// **'Removed from favourites'**
  String get removedFromFavourites;

  /// Regional English copy in movie_detail_action_flow.dart.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t update your favourites'**
  String get couldnTUpdateYourFavourites;

  /// Regional English copy in media_friend_activity_row.dart.
  ///
  /// In en, this message translates to:
  /// **'Favourite'**
  String get favourite;

  /// Regional English copy in person_detail_action_flow.dart.
  ///
  /// In en, this message translates to:
  /// **'Save your favourite people'**
  String get saveYourFavouritePeople;

  /// Regional English copy in person_detail_action_flow.dart.
  ///
  /// In en, this message translates to:
  /// **'Added to favourite people'**
  String get addedToFavouritePeople;

  /// Regional English copy in person_detail_action_flow.dart.
  ///
  /// In en, this message translates to:
  /// **'Removed from favourite people'**
  String get removedFromFavouritePeople;

  /// Regional English copy in person_detail_action_flow.dart.
  ///
  /// In en, this message translates to:
  /// **'Could not update favourite person.'**
  String get couldNotUpdateFavouritePerson;

  /// Regional English copy in movie_friends_summary_badges.dart.
  ///
  /// In en, this message translates to:
  /// **'Favourited by {value1} friends'**
  String favouritedByFriends(String value1);

  /// Regional English copy in person_detail_hero.dart.
  ///
  /// In en, this message translates to:
  /// **'Remove favourite'**
  String get removeFavourite;

  /// Regional English copy in person_detail_hero.dart.
  ///
  /// In en, this message translates to:
  /// **'Add favourite'**
  String get addFavourite;

  /// Regional English copy in movie_friends_section.dart.
  ///
  /// In en, this message translates to:
  /// **'favourite'**
  String get favouriteLowercase;

  /// Regional English copy in movie_friends_section.dart.
  ///
  /// In en, this message translates to:
  /// **'favourites'**
  String get favouritesLowercase;

  /// Regional English copy in build_taste_page.dart.
  ///
  /// In en, this message translates to:
  /// **'1 of 2 · Favourites · Optional'**
  String get step1Of2FavouritesOptional;

  /// Regional English copy in build_taste_page.dart.
  ///
  /// In en, this message translates to:
  /// **'Which films are your favourites?'**
  String get whichFilmsAreYourFavourites;

  /// Regional English copy in build_taste_page.dart.
  ///
  /// In en, this message translates to:
  /// **'Tap a heart for an all-time favourite. One is a good start; add more whenever you like.'**
  String get tapAHeartForAnAllTimeFavouriteOneIsAGood;

  /// Regional English copy in build_taste_page.dart.
  ///
  /// In en, this message translates to:
  /// **'Find a favourite film'**
  String get findAFavouriteFilm;

  /// Regional English copy in build_taste_page.dart.
  ///
  /// In en, this message translates to:
  /// **'{value1} favourite films · Saved as you choose'**
  String favouriteFilmsSavedAsYouChoose(String value1);

  /// Regional English copy in build_taste_page.dart.
  ///
  /// In en, this message translates to:
  /// **'Favourites appear on your profile.'**
  String get favouritesAppearOnYourProfile;

  /// Regional English copy in build_taste_page.dart.
  ///
  /// In en, this message translates to:
  /// **'Your film ratings and favourites give Flixie more to go on. Keep rating as you watch - your taste can change with you.'**
  String get yourFilmRatingsAndFavouritesGiveFlixieMoreToGoOnKeep;

  /// Regional English copy in build_taste_page.dart.
  ///
  /// In en, this message translates to:
  /// **'{value1} favourite films · {value2} ratings saved this visit'**
  String favouriteFilmsRatingsSavedThisVisit(String value1, String value2);

  /// Regional English copy in build_taste_page.dart.
  ///
  /// In en, this message translates to:
  /// **'Add more favourites'**
  String get addMoreFavourites;

  /// Regional English copy in taste_home_card.dart.
  ///
  /// In en, this message translates to:
  /// **'Your film ratings and favourites help shape your recommendations. Give Flixie a few clues.'**
  String
      get yourFilmRatingsAndFavouritesHelpShapeYourRecommendationsGiveFlixieA;

  /// Regional English copy in signup_screen.dart.
  ///
  /// In en, this message translates to:
  /// **'Your next favourite. Your kind of people.'**
  String get yourNextFavouriteYourKindOfPeople;

  /// Regional English copy in onboarding_screen.dart.
  ///
  /// In en, this message translates to:
  /// **'Make your profile more you · choose favourites'**
  String get makeYourProfileMoreYouChooseFavourites;

  /// Regional English copy in signup_journey_page.dart.
  ///
  /// In en, this message translates to:
  /// **'Any all-time favourites?'**
  String get anyAllTimeFavourites;

  /// Regional English copy in signup_journey_page.dart.
  ///
  /// In en, this message translates to:
  /// **'Your profile is ready. Tap a heart to add a favourite, or search for one you love.'**
  String get yourProfileIsReadyTapAHeartToAddAFavouriteOr;

  /// Regional English copy in signup_journey_page.dart.
  ///
  /// In en, this message translates to:
  /// **'{value1} for {value2} is saved. Tap a heart to add more favourites to your profile.'**
  String forIsSavedTapAHeartToAddMoreFavouritesToYour(
      String value1, String value2);

  /// Regional English copy in signup_journey_page.dart.
  ///
  /// In en, this message translates to:
  /// **'Find a favourite'**
  String get findAFavourite;

  /// Regional English copy in signup_journey_page.dart.
  ///
  /// In en, this message translates to:
  /// **'Add my favourites'**
  String get addMyFavourites;

  /// Regional English copy in setup_profile_favourites.dart.
  ///
  /// In en, this message translates to:
  /// **'Some favourites couldn’t be added. Your successful choices are saved. Retry, or manage your favourites in Profile.'**
  String get someFavouritesCouldnTBeAddedYourSuccessfulChoicesAreSavedRetry;

  /// Regional English copy in setup_profile_favourites.dart.
  ///
  /// In en, this message translates to:
  /// **'Add your favourites'**
  String get addYourFavourites;

  /// Regional English copy in setup_profile_favourites.dart.
  ///
  /// In en, this message translates to:
  /// **'Add favourites people can see · optional'**
  String get addFavouritesPeopleCanSeeOptional;

  /// Regional English copy in setup_profile_favourites.dart.
  ///
  /// In en, this message translates to:
  /// **'Use your taste picks below-no need to search again. Adding favourites puts them on your profile and helps personalise your recommendations. You can skip this.'**
  String get useYourTastePicksBelowNoNeedToSearchAgainAddingFavourites;

  /// Regional English copy in setup_profile_favourites.dart.
  ///
  /// In en, this message translates to:
  /// **'Add my film picks to favourites'**
  String get addMyMoviePicksToFavourites;

  /// Regional English copy in setup_profile_favourites.dart.
  ///
  /// In en, this message translates to:
  /// **'Your favourites are on your profile. You can edit them there anytime.'**
  String get yourFavouritesAreOnYourProfileYouCanEditThemThereAnytime;

  /// Regional English copy in setup_profile_favourites.dart.
  ///
  /// In en, this message translates to:
  /// **'Adding favourites…'**
  String get addingFavourites;

  /// Regional English copy in signup_title_grid.dart.
  ///
  /// In en, this message translates to:
  /// **'Remove {value1} from favourites'**
  String removeFromFavourites(String value1);

  /// Regional English copy in signup_title_grid.dart.
  ///
  /// In en, this message translates to:
  /// **'Add {value1} to favourites'**
  String addToFavourites(String value1);

  /// Regional English copy in onboarding_taste_step.dart.
  ///
  /// In en, this message translates to:
  /// **'These shape your picks on this device. They won’t become public favourites, ratings or watched titles.'**
  String get theseShapeYourPicksOnThisDeviceTheyWonTBecomePublic;

  /// Regional English copy in onboarding_footer.dart.
  ///
  /// In en, this message translates to:
  /// **'Continue to favourites'**
  String get continueToFavourites;

  /// Regional English copy in onboarding_footer.dart.
  ///
  /// In en, this message translates to:
  /// **'Skip favourites'**
  String get skipFavourites;

  /// Regional English copy in onboarding_frame.dart.
  ///
  /// In en, this message translates to:
  /// **'Your favourites.'**
  String get yourFavourites;

  /// Regional English copy in watchlist_action_flow.dart.
  ///
  /// In en, this message translates to:
  /// **'{value1} is already in favourites'**
  String isAlreadyInFavourites(String value1);

  /// Regional English copy in watchlist_action_flow.dart.
  ///
  /// In en, this message translates to:
  /// **'{value1} added to favourites'**
  String addedToFavourites2(String value1);

  /// Regional English copy in watchlist_action_flow.dart.
  ///
  /// In en, this message translates to:
  /// **'Failed to add to favourites'**
  String get failedToAddToFavourites;

  /// Regional English copy in watchlist_movie_row.dart.
  ///
  /// In en, this message translates to:
  /// **'Add to favourites'**
  String get addToFavourites2;

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'your favourite'**
  String get yourFavouriteLower;

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'Create an account to save your favourites and connect with others.'**
  String get createAccountSaveFavourites;

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'A friend’s favourite. A film you both want to see. Your next great watch can start with your people.'**
  String get friendFavouriteStory;

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'Keep track of watched episodes and see what’s next. Your film diary, TV progress, reviews, favourite rankings and taste-based recommendations all have a home.'**
  String get televisionStory;

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'Rank your all-time favourites, earn badges and avatar borders, and take a break with Pip’s arcade games. A little friendly competition between films.'**
  String get extrasStory;

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'{count} shared {label}'**
  String sharedFavouriteCount(String count, String label);

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'No films rated or favourited in common yet'**
  String get noSharedFavourites;

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'Tap Favourite on a film or show to shape your taste'**
  String get guideFavouriteAction;

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'Marvel, DC and beyond. Favourite heroes. Big theories.'**
  String get communityHeroes;

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'Korean dramas. Favourite characters. One more episode.'**
  String get communityKorean;

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'Cult favourites. Unusual discoveries. Worth another watch.'**
  String get communityCult;

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'Big laughs. Dry wit. Find your sense of humour here.'**
  String get communityComedy;

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'Small-screen stories. Sofa favourites. Find a hidden gem.'**
  String get communityTv;

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'Your people. Shared favourites. A place of your own.'**
  String get communityCustom;

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'Watch plan cancelled'**
  String get watchPlanCancelled;

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'{name} chose their favourites'**
  String choseTheirFavourites(String name);

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'Your ten favourite film spots are full. Remove a heart to make room, or carry on to ratings.'**
  String get favouriteLimitError;

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save that favourite. Your other picks are safe. Try again.'**
  String get favouriteSaveError;

  /// Cinema region label; the availability region stays independent of interface language.
  ///
  /// In en, this message translates to:
  /// **'{region} theatres'**
  String regionTheatres(String region);

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'Finalise film'**
  String get finaliseFilm;

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'{title} finalised'**
  String filmFinalised(String title);

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'Your picks are saved. {friend} will finalise the film.'**
  String friendWillFinaliseFilm(String friend);

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'Recognisable titles will appear here once they are available.'**
  String get recognisableTitles;

  /// Regional English app copy.
  ///
  /// In en, this message translates to:
  /// **'READY TO FINALISE'**
  String get readyToFinalise;

  /// Regional English copy in the first-opening smarter-picks example.
  ///
  /// In en, this message translates to:
  /// **'Rate films, recommend the ones you love and save your favourites. It all helps Flixie learn your taste.'**
  String get firstOpenTasteDescription;

  /// Regional English copy in the first-opening smarter-picks example.
  ///
  /// In en, this message translates to:
  /// **'Favourite actors and directors help shape your next pick too.'**
  String get firstOpenTastePeopleDescription;

  /// Regional English copy in the first-opening smarter-picks example.
  ///
  /// In en, this message translates to:
  /// **'Try rating, recommending or favouriting.'**
  String get firstOpenTasteTryActions;

  /// Regional English copy in the first-opening smarter-picks example.
  ///
  /// In en, this message translates to:
  /// **'Your favourites help shape your taste.'**
  String get firstOpenTasteFavouritesHelp;

  /// Regional English copy in the first-opening smarter-picks example.
  ///
  /// In en, this message translates to:
  /// **'Preview favouriting {title}'**
  String firstOpenTasteFavouritePreview(String title);

  /// Greeting at the start of the first-opening introduction, before the first film example.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Flixie'**
  String get firstOpenWelcome;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'en':
      {
        switch (locale.countryCode) {
          case 'GB':
            return AppLocalizationsEnGb();
          case 'US':
            return AppLocalizationsEnUs();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
