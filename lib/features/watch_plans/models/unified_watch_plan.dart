import 'package:flixie_app/models/watch_request.dart';
import 'package:flixie_app/models/movie_short.dart';

class PlanSchedule {
  const PlanSchedule(this.at, {required this.dateOnly});
  final DateTime at;
  final bool dateOnly;
  factory PlanSchedule.fromJson(Map<String, dynamic> json) =>
      PlanSchedule(DateTime.parse(json['at'] as String),
          dateOnly: json['dateOnly'] == true);
  Map<String, dynamic> toJson() =>
      {'at': at.toUtc().toIso8601String(), 'dateOnly': dateOnly};
}

class PlanPlace {
  const PlanPlace({this.kind = 'undecided', this.hostId, this.venue = ''});
  final String kind, venue;
  final String? hostId;
  factory PlanPlace.fromJson(Map<String, dynamic> json) => PlanPlace(
      kind: json['kind'] as String? ?? 'undecided',
      hostId: json['hostId'] as String?,
      venue: json['venue'] as String? ?? '');
  Map<String, dynamic> toJson() => {
        'kind': kind,
        'hostId': kind == 'home' ? hostId : null,
        'venue': kind == 'cinema' ? venue : ''
      };
}

class PlanPerson {
  const PlanPerson(
      {required this.user,
      required this.response,
      this.logged = false,
      this.missed = false,
      this.rated = false,
      this.recapRating,
      this.watchedAt,
      this.shareRating = false,
      this.previewOnly = false,
      this.canShareRating = false,
      this.hasReview = false,
      this.watchEntryId});
  final int? recapRating;
  final DateTime? watchedAt;
  final bool shareRating, canShareRating, hasReview, previewOnly;
  final WatchRequestUser user;
  final String response;
  final bool logged, missed, rated;
  final String? watchEntryId;
  String get id => user.id;
  bool get going => response == 'joined' || response == 'included';
  factory PlanPerson.fromJson(Map<String, dynamic> json) => PlanPerson(
      user: WatchRequestUser.fromJson(
          Map<String, dynamic>.from(json['user'] as Map)),
      response: json['response'] as String,
      logged: json['logged'] == true,
      missed: json['missed'] == true,
      rated: json['rated'] == true,
      recapRating: json['recapRating'] as int?,
      watchedAt: DateTime.tryParse(json['watchedAt'] as String? ?? ''),
      previewOnly: json['previewOnly'] == true,
      shareRating: json['shareRating'] == true,
      canShareRating: json['canShareRating'] == true,
      hasReview: json['hasReview'] == true,
      watchEntryId: json['watchEntryId'] as String?);
}

class PlanProposal {
  PlanProposal.fromJson(Map<String, dynamic> json)
      : id = json['id'] as String,
        where =
            PlanPlace.fromJson(Map<String, dynamic>.from(json['where'] as Map)),
        schedule = json['schedule'] == null
            ? null
            : PlanSchedule.fromJson(
                Map<String, dynamic>.from(json['schedule'] as Map)),
        approvals = Set<String>.from(json['approvals'] as List);
  final String id;
  final PlanPlace where;
  final PlanSchedule? schedule;
  final Set<String> approvals;
}

class PlanActualWatch {
  const PlanActualWatch({required this.userId, required this.watchedAt});
  PlanActualWatch.fromJson(Map<String, dynamic> json)
      : userId = json['userId'] as String,
        watchedAt = DateTime.tryParse(json['watchedAt'] as String? ?? '');
  final String userId;
  final DateTime? watchedAt;
}

class UnifiedWatchPlan {
  UnifiedWatchPlan.fromJson(Map<String, dynamic> json)
      : id = json['id'] as String,
        note = json['note'] as String?,
        openInvite = json['openInvite'] == true,
        inviteExpiresAt =
            DateTime.tryParse(json['inviteExpiresAt'] as String? ?? ''),
        revision = json['revision'] as int,
        ownerId = json['ownerId'] as String,
        groupName = json['groupName'] as String?,
        groupId = json['groupId'] as String?,
        originalId = json['originalId'] as String?,
        promptedBy =
            Map<String, String>.from(json['promptedBy'] as Map? ?? const {}),
        attendance = (json['attendance'] as Map? ?? const {}).map((k, v) =>
            MapEntry(k.toString(), Map<String, String>.from(v as Map))),
        arranged = json['arranged'] == true,
        confirmedFor =
            Set<String>.from(json['confirmedFor'] as List? ?? const []),
        confirmed = json['confirmed'] == true,
        status = json['status'] as String,
        selectedMovieId = json['selectedMovieId'] as int?,
        show = json['show'] == null
            ? null
            : MovieShort(
                id: json['show']['id'] as int,
                name: json['show']['title'] as String,
                poster: json['show']['posterPath'] as String?,
                mediaType: 'show'),
        firstWatch = json['firstWatch'] == null
            ? null
            : PlanActualWatch.fromJson(
                Map<String, dynamic>.from(json['firstWatch'] as Map)),
        films = (json['films'] as List).map((raw) {
          final m = Map<String, dynamic>.from(raw as Map);
          return MovieShort(
              id: m['id'] as int,
              name: m['title'] as String,
              runtime: m['runtime'] as int?,
              poster: m['posterPath'] as String?);
        }).toList(growable: false),
        people = (json['people'] as List)
            .map(
                (p) => PlanPerson.fromJson(Map<String, dynamic>.from(p as Map)))
            .toList(growable: false),
        votes = (json['votes'] as Map)
            .map((k, v) => MapEntry(k.toString(), List<int>.from(v as List))),
        where =
            PlanPlace.fromJson(Map<String, dynamic>.from(json['where'] as Map)),
        schedule = json['schedule'] == null
            ? null
            : PlanSchedule.fromJson(
                Map<String, dynamic>.from(json['schedule'] as Map)),
        proposal = json['proposal'] == null
            ? null
            : PlanProposal.fromJson(
                Map<String, dynamic>.from(json['proposal'] as Map));
  final String id, ownerId, status;
  final String? note;
  final bool openInvite;
  final DateTime? inviteExpiresAt;
  bool get linkActive => inviteExpiresAt?.isAfter(DateTime.now()) == true;
  List<PlanPerson> voters(int filmId) => going
      .where((person) => votes[person.id]?.contains(filmId) == true)
      .toList();
  int get voted => going.where((person) => votes.containsKey(person.id)).length;
  final String? groupName, groupId, originalId;
  final int revision;
  final int? selectedMovieId;
  final MovieShort? show;
  bool get hasTitle => selectedMovieId != null || show != null;
  final PlanActualWatch? firstWatch;
  PlanActualWatch? get sharedWatch =>
      where.kind == 'separately' ? null : firstWatch;
  final bool arranged, confirmed;
  final Set<String> confirmedFor;
  final List<MovieShort> films;
  final List<PlanPerson> people;
  final Map<String, List<int>> votes;
  final Map<String, String> promptedBy;
  final Map<String, Map<String, String>> attendance;
  final PlanPlace where;
  final PlanSchedule? schedule;
  final PlanProposal? proposal;
  PlanSchedule? get displaySchedule => confirmed
      ? schedule
      : proposal != null
          ? proposal!.schedule
          : schedule;
  MovieShort? get film =>
      films.where((f) => f.id == selectedMovieId).firstOrNull;
  String get title =>
      show?.name ??
      film?.name ??
      (films.isEmpty ? 'Film to decide' : '${films.length} film options');
  PlanPerson? person(String id) => people.where((p) => p.id == id).firstOrNull;
  List<PlanPerson> get going => people.where((p) => p.going).toList();
  int get pending => people.where((p) => p.response == 'pending').length;
  int get declined => people.where((p) => p.response == 'declined').length;
  bool get solo => people.length == 1 && !openInvite;
  bool get allDeclined =>
      people.length > 1 &&
      people
          .where((p) => p.id != ownerId)
          .every((p) => p.response == 'declined');
  bool get closed => status != 'active';
  bool get complete =>
      going.isNotEmpty &&
      pending == 0 &&
      going.every((p) => p.logged || p.missed || missedReporter(p.id) != null);
  bool isPastFor(String viewer) {
    final me = person(viewer);
    return closed ||
        complete ||
        me?.response == 'declined' ||
        me?.logged == true ||
        me?.missed == true;
  }

  String? missedReporter(String id) => attendance.entries
      .where((entry) => entry.value[id] == 'missed')
      .map((entry) => entry.key)
      .firstOrNull;
  bool needsReply(String viewer) =>
      !closed &&
      (promptedBy.containsKey(viewer) &&
              person(viewer)?.logged == false &&
              person(viewer)?.missed == false ||
          person(viewer)?.response == 'pending' ||
          (person(viewer)?.going == true &&
              proposal != null &&
              !proposal!.approvals.contains(viewer)));
  String company(String viewer) => solo
      ? 'Just me'
      : groupName ??
          people
              .where((p) => p.id != viewer && p.response != 'declined')
              .map((p) => p.user.displayName)
              .join(', ');
  bool hostValid(PlanPlace place) =>
      place.kind != 'home' || going.any((p) => p.id == place.hostId);
  bool get canConfirm =>
      !closed &&
      hasTitle &&
      !allDeclined &&
      (solo || arranged || going.length > 1) &&
      hostValid(proposal?.where ?? where) &&
      (solo ||
          arranged ||
          going.every(
              (p) => (proposal?.approvals ?? confirmedFor).contains(p.id)));
}
