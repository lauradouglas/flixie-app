enum GuideStart { guide, trailer, practice }

/// Four actions per lesson. The middle phrase names the control to look for.
typedef GuideStep = (String, String, String);

enum Walkthrough {
  rateAndLog('Rate & log a film', [
    ('Open a film and tap ', 'Rate & log', '.'),
    ('Choose the day you watched it or select ', 'Date unsure', '.'),
    ('Pick a score under ', 'Your rating', ' or leave it blank.'),
    ('Tap ', 'Save watch', ' to add it to your watch history.'),
  ]),
  addFavourite('Add to favourites', [
    ('On a film or show, tap the ', 'heart', '.'),
    ('The filled heart confirms your pick. Open ', 'Profile', '.'),
    ('Choose ', 'Taste', ' to see your favourite films and shows.'),
    (
      'Tap ',
      'All',
      ' beside a category to see your picks. You can keep ten films and ten shows.'
    ),
  ]),
  rankFavourites('Rank your favourites', [
    ('Open ', 'Profile → Taste', ' and find your favourite films or shows.'),
    (
      'Tap the ',
      'pencil',
      ' beside the category. You can also tap Rank just after adding a favourite.'
    ),
    ('Drag a handle or use the ', 'arrows', ' to move a title.'),
    ('Tap ', 'Save ranking', ' to update your profile.'),
  ]),
  rewatch('Log a rewatch', [
    ('Open a film you’ve seen and tap ', 'Log again', '.'),
    ('Choose the ', 'new watch date', ' or select Date unsure.'),
    ('Give this watch its own ', 'rating', ' if you like.'),
    (
      'Tap ',
      'Save watch',
      '. To correct an old entry, open its watch history instead.'
    ),
  ]),
  services('Find films on your services', [
    ('Open your Watchlist and tap ', 'Services', '.'),
    ('Select one or more ', 'streaming services', ' for this search.'),
    (
      'Leave paid rentals off for included titles and tap ',
      'Use for this search',
      '.'
    ),
    ('Browse the matches or tap ', 'Pick one', ' to let Flixie choose.'),
  ]),
  episodeCatchUp('Mark episodes watched in one go', [
    ('Open ', 'Episodes', ' on the show’s page.'),
    ('Tap ', 'Mark watched up to…', ' above the episode list.'),
    (
      'Choose the season and the ',
      'last episode you finished',
      '. Earlier seasons are included.'
    ),
    (
      'Check the total and ',
      'confirm',
      '. Tap Undo if you picked the wrong episode.'
    ),
  ]);

  const Walkthrough(this.title, this.steps);
  final String title;
  final List<GuideStep> steps;
  static const trailerSeconds = 15;
}
