import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/features/guest/presentation/why_flixie_story.dart';
import 'package:flixie_app/features/guest/presentation/widgets/why_flixie_example.dart';
import 'package:flixie_app/features/profile/presentation/widgets/badges_explainer.dart';
import '../../models/discovery_topic.dart';

/// Bundled, fictional fixtures: no API, account state, or preference writes.
class DiscoveryExample extends StatefulWidget {
  const DiscoveryExample({super.key, required this.topic});
  final DiscoveryTopic topic;
  @override
  State<DiscoveryExample> createState() => _DiscoveryExampleState();
}

class _DiscoveryExampleState extends State<DiscoveryExample> {
  final _text = TextEditingController();
  bool _selected = false;
  String? _choice;
  int _rating = 8, _page = 0;
  final _order = ['Interstellar', 'Alien', 'Jurassic Park'];
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  static const _posters = {
    'Alien': 'assets/images/why-flixie-alien.jpg',
    'Interstellar': 'assets/images/guest-favourites/interstellar.jpg',
    'The Dark Knight': 'assets/images/guest-provider-dark-knight.jpg',
    'Jurassic Park': 'assets/images/guest-watch-plan-jurassic-park.jpg',
  };
  Widget _poster(String title, {double width = 60}) =>
      Image.asset(_posters[title]!,
          width: width,
          height: width * 1.5,
          fit: BoxFit.contain,
          semanticLabel: '$title poster');
  Widget _film(String title) =>
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _poster(title),
        const SizedBox(width: 14),
        Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
      ]);
  Widget _rail() =>
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final entry in _posters.entries)
          Expanded(
              child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: AspectRatio(
                      aspectRatio: 2 / 3,
                      child: Image.asset(entry.value,
                          fit: BoxFit.contain,
                          semanticLabel: '${entry.key} poster')))),
      ]);
  Widget _feedback(String text) => Semantics(
      liveRegion: true,
      child: Text(text,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: context.colors.primaryText)));
  Widget _toggle(String label) => Material(
      color: Colors.transparent,
      child: SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(label),
          value: _selected,
          onChanged: (value) => setState(() => _selected = value)));
  Widget _choices(List<String> labels) =>
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final label in labels)
          FlixiePill.choice(
              label: Text(label),
              selected: _choice == label,
              onSelected: (_) => setState(() => _choice = label)),
      ]);
  Widget _button(String label, VoidCallback action) =>
      OutlinedButton(onPressed: action, child: Text(label));

  @override
  Widget build(BuildContext context) {
    final story = switch (widget.topic) {
      DiscoveryTopic.streaming => WhyFlixieStory.providers,
      DiscoveryTopic.plans => WhyFlixieStory.plans,
      DiscoveryTopic.shared ||
      DiscoveryTopic.diary ||
      DiscoveryTopic.rewatches =>
        WhyFlixieStory.watches,
      DiscoveryTopic.tv => WhyFlixieStory.television,
      DiscoveryTopic.friends => WhyFlixieStory.friends,
      DiscoveryTopic.communities => WhyFlixieStory.communities,
      _ => null,
    };
    if (story != null) {
      return WhyFlixieExample(key: ValueKey(widget.topic), story: story);
    }
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Example preview · fictional activity and availability',
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 16),
        for (final child in _content()) ...[child, const SizedBox(height: 14)],
      ]),
    );
  }

  List<Widget> _content() => switch (widget.topic) {
        DiscoveryTopic.discover || DiscoveryTopic.watchlist => [
            _film('Alien'),
            _feedback(_selected
                ? 'Alien is saved in this example.'
                : 'One for your next night in.'),
            _button(
                _selected
                    ? 'Remove example save'
                    : 'Save Alien in this example',
                () => setState(() => _selected = !_selected)),
          ],
        DiscoveryTopic.recommendations => [
            const Text('An example recommendation'),
            _film(_selected ? 'Interstellar' : 'Alien'),
            const Text(
                'Real recommendations use your recorded taste. This example does not predict your enjoyment.'),
            _button('Show another example',
                () => setState(() => _selected = !_selected)),
          ],
        DiscoveryTopic.alerts => [
            _film('Alien'),
            _toggle('Example availability alert'),
            _feedback(_selected
                ? 'Preview: a saved title is available on a selected service.'
                : 'Try the switch to preview an alert.'),
            const Text(
                'This switch does not change notifications or request device permission.'),
          ],
        DiscoveryTopic.people => [
            const Text('Christopher Nolan · Director'),
            _choices(['Seen before', 'Filmography']),
            _film('Interstellar'),
            _film('The Dark Knight'),
            Text(_choice == 'Filmography'
                ? 'Director credits · 2014 and 2008'
                : 'Example matches from an illustrative viewing history.'),
          ],
        DiscoveryTopic.picker => [
            _choices(['Just me', 'With friends']),
            const Text(
                'Example preferences: up to two hours · selected services'),
            if (_selected) ...[
              _film('Alien'),
              _feedback(
                  'Within the time limit. A sci-fi option for this example.'),
            ] else
              _button('Find an example pick',
                  () => setState(() => _selected = true)),
          ],
        DiscoveryTopic.invites => [
            _film('Alien'),
            const Text(
                '“We watched Alien together. Add your own rating and keep the memory with me on Flixie.”'),
            _button('Preview companion invitation',
                () => setState(() => _selected = !_selected)),
            if (_selected)
              _feedback(
                  'Example invitation · Alien · 4 November 2026. Nothing has been sent.'),
          ],
        DiscoveryTopic.chat => [
            const Text('Example chat · Robin: “Alien on Friday?”'),
            _film('Alien'),
            TextField(
                controller: _text,
                maxLength: 160,
                decoration: const InputDecoration(labelText: 'Example reply')),
            _button('Send example reply',
                () => setState(() => _selected = _text.text.trim().isNotEmpty)),
            if (_selected)
              _feedback(
                  'You: ${_text.text.trim()}\nOnly in this preview. No message was sent.'),
          ],
        DiscoveryTopic.reviews => [
            _film('Alien'),
            _feedback('Your example rating: $_rating/10'),
            Slider(
                value: _rating.toDouble(),
                min: 1,
                max: 10,
                divisions: 9,
                label: '$_rating/10',
                semanticFormatterCallback: (value) =>
                    '${value.round()} out of 10',
                onChanged: (value) => setState(() => _rating = value.round())),
            TextField(
                controller: _text,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Example review')),
            _toggle('Contains spoilers'),
            const Text(
                'A public review is separate from a private diary note.'),
          ],
        DiscoveryTopic.lists => [
            const Text('A very good night in'),
            _rail(),
            _feedback(_selected
                ? '4 films in this example list.'
                : '3 films saved. Alien is a possible fourth.'),
            _button(
                _selected
                    ? 'Remove Alien from example list'
                    : 'Add Alien to example list',
                () => setState(() => _selected = !_selected)),
          ],
        DiscoveryTopic.favourites => [
            const Text('Your favourite films · illustrative order'),
            for (var i = 0; i < _order.length; i++)
              Row(children: [
                Text('${i + 1}'),
                const SizedBox(width: 10),
                _poster(_order[i], width: 40),
                const SizedBox(width: 10),
                Expanded(child: Text(_order[i])),
                if (i > 0)
                  IconButton(
                      tooltip: 'Move ${_order[i]} up',
                      icon: const Icon(Icons.arrow_upward_rounded),
                      onPressed: () => setState(() {
                            final title = _order.removeAt(i);
                            _order.insert(i - 1, title);
                          })),
              ]),
          ],
        DiscoveryTopic.stats => [
            _choices(['2026', '2025']),
            const Text('Most-watched genres · sample watch history'),
            for (final (label, count) in [
              ('Sci-fi', _choice == '2025' ? 9 : 18),
              ('Thriller', _choice == '2025' ? 6 : 11),
              ('Adventure', _choice == '2025' ? 4 : 7)
            ])
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('$label · $count watches'),
                const SizedBox(height: 6),
                LinearProgressIndicator(value: count / 20),
              ]),
            const Text(
                'Films can have more than one genre. These are example counts.'),
          ],
        DiscoveryTopic.wrapped => [
            Text(
                [
                  'Your year in films',
                  'A familiar rewatch',
                  'Better with your people'
                ][_page % 3],
                style: Theme.of(context).textTheme.titleLarge),
            if (_page % 3 == 0)
              _rail()
            else
              _film(_page % 3 == 1 ? 'Interstellar' : 'Alien'),
            const Text(
                'An illustrative year-in-review, separate from your own history.'),
            _button('Turn the page', () => setState(() => _page++)),
          ],
        DiscoveryTopic.libraryImport => [
            const Text('Sample viewing export · 3 recognised films'),
            for (final title in ['Alien', 'Interstellar', 'Jurassic Park'])
              Row(children: [
                const Icon(Icons.check_circle_outline_rounded, size: 18),
                const SizedBox(width: 10),
                Expanded(child: Text(title)),
              ]),
            _button('Preview sample import',
                () => setState(() => _selected = true)),
            if (_selected)
              _feedback(
                  '3 films ready in this preview. No library records were added.'),
          ],
        DiscoveryTopic.polls => [
            const Text('One film for a big-screen rewatch?'),
            for (final (title, percent) in [
              ('Alien', 35),
              ('Interstellar', 45),
              ('Jurassic Park', 20)
            ])
              _button(
                  '$title${_choice == title ? ' · Your vote' : ''}${_choice != null ? ' · $percent%' : ''}',
                  () => setState(() => _choice = title)),
            if (_choice != null)
              _feedback(
                  'Example results only. No community vote was submitted.'),
          ],
        DiscoveryTopic.challenges => [
            const Text('Big-screen favourites · sample challenge'),
            _rail(),
            _feedback('${_selected ? 3 : 2} / 3 watched · sample target'),
            LinearProgressIndicator(value: _selected ? 1 : 2 / 3),
            _button(
                _selected
                    ? 'Undo example watch'
                    : 'Mark Alien watched in example',
                () => setState(() => _selected = !_selected)),
            const Text(
                'Each real challenge keeps its own completion target and rewards.'),
          ],
        DiscoveryTopic.arcade => [
            Image.asset('assets/icon/pip_emote_thumbs_up.png',
                height: 110, fit: BoxFit.contain, semanticLabel: 'Pip'),
            _choices(['Popcorn Catch', 'Pip Pairs', 'Space Premiere']),
            _feedback(switch (_choice) {
              'Pip Pairs' => 'Match pairs of Pip’s looks.',
              'Space Premiere' => 'Take Pip on a space arcade adventure.',
              _ => 'Catch the popcorn and try for your best score.',
            }),
            const Text('Open the arcade below to play the real games.'),
          ],
        DiscoveryTopic.pip => [
            Image.asset(
                switch (_choice) {
                  'Space' =>
                    'assets/icon/community_pips/pip-space-adventure.png',
                  'Hoodie' => 'assets/icon/pip_hoodie.png',
                  _ => 'assets/icon/pip_emote_thumbs_up.png',
                },
                height: 140,
                fit: BoxFit.contain,
                semanticLabel: '${_choice ?? 'Classic'} example Pip'),
            _choices(['Classic', 'Space', 'Hoodie']),
            const Text(
                'Example looks only. Your real collection follows earned access.'),
          ],
        DiscoveryTopic.badges => [const BadgesExplainer()],
        DiscoveryTopic.sharing => [
            _film('Alien'),
            const Text('One for a lights-off film night.'),
            _choices(['Friends', 'Group', 'Outside Flixie']),
            _feedback(_choice == null
                ? 'Try a sharing destination.'
                : 'Example share for $_choice. Nothing has been sent.'),
          ],
        DiscoveryTopic.privacy => [
            _toggle('Example activity sharing'),
            const Text(
                'Diary notes stay private. Published reviews have separate sharing and spoiler choices.'),
            const Text('Use Settings to review your actual preferences.'),
          ],
        _ => const [],
      };
}
