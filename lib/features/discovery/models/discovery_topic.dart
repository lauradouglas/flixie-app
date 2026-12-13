/// Browseable education. Opening an example never mutates a user's library.
enum DiscoveryGroup {
  find('Find your next watch', 'Discover, save and see where to watch'),
  together('Make a night of it', 'Choose together. Keep your own opinions.'),
  remember('Keep your film story', 'Diary, ratings, rewatches and TV progress'),
  collection('Build your collection', 'Lists, favourites and a look back'),
  community('Find your people', 'Friends, communities, polls and challenges'),
  extras('A little more Flixie', 'Pip, games, badges and your own look');

  const DiscoveryGroup(this.title, this.description);
  final String title, description;
}

enum DiscoveryTopic {
  discover(
      DiscoveryGroup.find,
      'Discover films & shows',
      'Find something worth watching',
      'Browse films and shows, see what’s trending and explore cinema releases.',
      '/search?focus=1',
      'Find something to watch'),
  recommendations(
      DiscoveryGroup.find,
      'Personal recommendations',
      'More of your kind of film',
      'Build your taste with favourites and ratings, then explore personal recommendations.',
      '/build-your-taste',
      'Build my taste'),
  watchlist(
      DiscoveryGroup.find,
      'Your watchlist',
      '“We should watch that” — saved.',
      'Keep films and shows in one place, ready for the next time you need a pick.',
      '/watchlist',
      'Open my watchlist',
      guestPath: '/guest-watchlist',
      returnReason:
          'When you’re choosing your next film, your saved titles are ready.'),
  streaming(
      DiscoveryGroup.find,
      'Streaming services & filters',
      'Saved it? See where to watch.',
      'Filter your watchlist by your services and check viewing options in your country. Rentals and purchases are separate from subscriptions.',
      '/settings',
      'Choose my services',
      returnReason:
          'Check your saved films against your services when it’s time to watch.'),
  alerts(
      DiscoveryGroup.find,
      'Availability & episode alerts',
      'Let the next watch come to you',
      'Choose availability alerts for saved titles and new-episode alerts for the shows you follow. Browsing this guide never enables alerts.',
      '/settings',
      'Open notification preferences',
      returnReason:
          'Return when there is a relevant update, if you chose alerts.'),
  people(
      DiscoveryGroup.find,
      'Cast, crew & familiar faces',
      'Where have I seen them before?',
      'Explore cast, crew and filmographies, including titles you’ve already watched.',
      '/search?mode=people&focus=1',
      'Explore people'),
  picker(
      DiscoveryGroup.together,
      'Pick for Us',
      'A pick you can agree on',
      'Choose on your own or with friends, with tastes, time and services in mind.',
      '/pick-for-us',
      'Find a pick',
      returnReason:
          'Use it again when the next “what shall we watch?” conversation comes around.'),
  plans(
      DiscoveryGroup.together,
      'Watch plans & group choices',
      'Turn “sometime” into a plan',
      'Choose a film with friends, suggest a night and keep the plan together.',
      '/plans',
      'Open watch plans',
      returnReason:
          'Come back to the plan, then keep your own rating and memories afterwards.'),
  shared(
      DiscoveryGroup.together,
      'Shared watches & recaps',
      'Same film. Your own take.',
      'Log who you watched with. Everyone keeps their own rating and review.',
      '/search?mode=movies&focus=1',
      'Choose a film to log',
      returnReason:
          'Revisit a shared recap to see the opinions your companions chose to share.'),
  invites(
      DiscoveryGroup.together,
      'Invite someone you watched with',
      'They don’t need Flixie yet',
      'After logging a film, invite a companion to join the memory and add their own opinion.',
      '/search?mode=movies&focus=1',
      'Choose a film to log'),
  chat(
      DiscoveryGroup.together,
      'Messages & group chats',
      'Keep the film chat going',
      'Message friends and groups, share a film and make your next watch happen.',
      '/messages',
      'Open messages'),
  diary(
      DiscoveryGroup.remember,
      'Watch logging & private diary',
      'Every watch has a story',
      'Keep the date, companions, cinema visit and a private note with each film watch.',
      '/profile/diary',
      'Open my diary',
      guestPath: '/guest-diary',
      returnReason:
          'Add the next film you watch, or look back at an earlier film night.'),
  reviews(
      DiscoveryGroup.remember,
      'Ratings, reviews & spoilers',
      'Give it your own verdict',
      'Rate a film or show, write a review and mark spoilers before sharing. A private diary note is separate from a published review.',
      '/search?focus=1',
      'Choose a title to rate'),
  rewatches(
      DiscoveryGroup.remember,
      'Rewatches & Then & now',
      'Same film. Different you?',
      'Keep rewatches as separate occasions and optionally reflect on what felt different. Your original watch keeps its own date and rating.',
      '/watch-history',
      'Open watch history'),
  tv(
      DiscoveryGroup.remember,
      'TV & episode progress',
      'Pick up where you left off',
      'Track watched episodes and see which episode comes next. Open a show to start keeping your place.',
      '/search?mode=shows&focus=1',
      'Find a show',
      returnReason:
          'After an episode, tick it off. Next time, see where you left off.'),
  lists(
      DiscoveryGroup.collection,
      'Create your own lists',
      'Make room for your obsessions',
      'Build film lists for any theme, from rainy Sundays to a director deep dive. Invite selected friends to contribute to a joint list.',
      '/movie-lists',
      'Open my lists'),
  favourites(
      DiscoveryGroup.collection,
      'Favourite films, shows & people',
      'Your favourites, in your order',
      'Rank the films and shows you love and feature favourite people on your profile.',
      '/profile',
      'Open my profile'),
  stats(
      DiscoveryGroup.collection,
      'Viewing stats',
      'See your viewing take shape',
      'Look back at your recorded watches, genres and film habits.',
      '/stats',
      'Open my stats'),
  wrapped(
      DiscoveryGroup.collection,
      'Flixie Wrapped',
      'Your year, on the big screen',
      'Revisit your year in films and shows with a personal Wrapped.',
      '/wrapped',
      'Open my Wrapped'),
  libraryImport(
      DiscoveryGroup.collection,
      'Import your library',
      'Bring your film history with you',
      'Export IMDb or Letterboxd data, then open Settings → Import ratings & watchlist. Choose supported ZIP or CSV files and review the import.',
      '/settings',
      'Open import settings'),
  friends(
      DiscoveryGroup.community,
      'Friends & their activity',
      'Films are better with your people',
      'Find friends, explore their favourites and see the activity they choose to share.',
      '/social',
      'Find my people'),
  communities(
      DiscoveryGroup.community,
      'Genre communities & discussions',
      'Find people who get your taste',
      'Join genre communities for conversations, discoveries and shared enthusiasm.',
      '/social',
      'Explore communities',
      guestPath: '/around-flixie',
      returnReason:
          'Return to conversations you’re interested in and join in when you have something to say.'),
  polls(
      DiscoveryGroup.community,
      'Community film & TV polls',
      'Settle the film debate',
      'Vote in community title polls and see what other members think.',
      '/social',
      'Find a community poll',
      returnReason:
          'See the result of a poll you joined, or take part in another film debate.'),
  challenges(
      DiscoveryGroup.community,
      'Curated lists & challenges',
      'A good excuse to watch another',
      'Explore curated film challenges, track their targets and see the available rewards. Each challenge keeps its own rules.',
      '/flixie-lists',
      'Explore challenges',
      returnReason:
          'Choose another film from a challenge when you feel like it.'),
  arcade(
      DiscoveryGroup.extras,
      'Pip arcade & leaderboards',
      'A little cinema intermission',
      'Play Pip’s games and compare scores on the leaderboards. You can try the games before creating an account.',
      '/play',
      'Play with Pip',
      returnReason:
          'Enjoy a quick game or have another go at your best score.'),
  pip(
      DiscoveryGroup.extras,
      'Pip collection & looks',
      'Meet your Pip',
      'Explore your Pip collection and choose a look from the ones you’ve unlocked.',
      '/settings',
      'Open My Pip',
      returnReason:
          'Try an earned look when one is available, or change your Pip whenever you feel like it.'),
  badges(
      DiscoveryGroup.extras,
      'Badges, borders & profile style',
      'A profile with a story',
      'Show earned milestone badges and choose from your available avatar borders. Every person keeps their own border.',
      '/profile',
      'Open my profile'),
  sharing(
      DiscoveryGroup.extras,
      'Share films & highlights',
      'Pass a good film on',
      'Use Share on a title, list or viewing highlight to send it to friends, groups or outside Flixie.',
      '/search?focus=1',
      'Find a title to share'),
  privacy(
      DiscoveryGroup.extras,
      'Privacy & notification choices',
      'Share on your own terms',
      'Choose who sees your activity, protect spoilers and keep diary notes private. Real preferences change only when you choose them in Settings.',
      '/settings',
      'Open my settings');

  const DiscoveryTopic(this.group, this.label, this.title, this.description,
      this.path, this.actionLabel,
      {this.guestPath, this.returnReason});
  final DiscoveryGroup group;
  final String label, title, description, path, actionLabel;
  final String? guestPath, returnReason;

  String destination({required bool signedIn}) =>
      signedIn ? path : guestPath ?? path;

  static DiscoveryTopic? fromName(String? name) {
    for (final topic in values) {
      if (topic.name == name) return topic;
    }
    return null;
  }
}

enum DiscoveryReturnGroup {
  films('My films',
      [DiscoveryTopic.watchlist, DiscoveryTopic.tv, DiscoveryTopic.diary]),
  people('My people', [
    DiscoveryTopic.shared,
    DiscoveryTopic.plans,
    DiscoveryTopic.communities
  ]),
  fun('A little fun',
      [DiscoveryTopic.challenges, DiscoveryTopic.arcade, DiscoveryTopic.pip]);

  const DiscoveryReturnGroup(this.label, this.topics);
  final String label;
  final List<DiscoveryTopic> topics;
}
