/// Only public questions live on cached posts. Ballots belong to one reader.
class PickPoll {
  const PickPoll._(this.question, this.titles, this.options);
  final String question;
  final bool titles;
  final List<({String filmId, String label})> options;

  static PickPoll? parse(Object? data, Set<String> filmIds) {
    if (data is! Map ||
        !const {null, 'matches', 'titles'}.contains(data['mode'])) {
      return null;
    }
    final question = data['question'], raw = data['options'];
    if (question is! String ||
        question.trim().isEmpty ||
        raw is! List ||
        raw.length < 2 ||
        raw.length > 12) {
      return null;
    }
    final options = <({String filmId, String label})>[];
    final seen = <String>{};
    for (final item in raw) {
      if (item is! Map) {
        return null;
      }
      final id = item['filmId'], label = item['label'];
      if (id is! String ||
          !filmIds.contains(id) ||
          !seen.add(id) ||
          label is! String ||
          label.trim().isEmpty) {
        return null;
      }
      options.add((filmId: id, label: label.trim()));
    }
    return PickPoll._(
        question.trim(), data['mode'] == 'titles', List.unmodifiable(options));
  }

  PickVote? receipt(Object? data, {String? submitted}) {
    const invalid = FormatException('Invalid reader poll receipt');
    if (data is! Map || !data.containsKey('filmId')) {
      throw invalid;
    }
    final choice = data['filmId'];
    if (choice == null && submitted == null) {
      return null;
    }
    final total = data['totalVotes'], results = data['results'];
    if (choice is! String ||
        (submitted != null && submitted != choice) ||
        total is! int ||
        total < 1 ||
        results is! List ||
        results.length != options.length) {
      throw invalid;
    }
    final percentages = <String, int>{};
    for (final row in results) {
      if (row is! Map) {
        throw invalid;
      }
      final id = row['filmId'], percent = row['percentage'];
      if (id is! String || percent is! int || percent < 0 || percent > 100) {
        throw invalid;
      }
      percentages[id] = percent;
    }
    if (!percentages.containsKey(choice) ||
        options.any((o) => !percentages.containsKey(o.filmId)) ||
        percentages.values.reduce((a, b) => a + b) != 100) {
      throw invalid;
    }
    return PickVote(choice, total, Map.unmodifiable(percentages));
  }
}

class PickVote {
  const PickVote(this.filmId, this.totalVotes, this.percentages);
  final String filmId;
  final int totalVotes;
  final Map<String, int> percentages;
}
