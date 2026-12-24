import 'package:flixie_app/models/movie_credits.dart';
import 'package:flixie_app/models/show.dart';

/// Public credit metadata shared by the film and TV cast pages.
class TitleCastMember {
  const TitleCastMember({
    required this.id,
    required this.name,
    required this.character,
    this.profileImage,
  });

  final int id;
  final String name;
  final String character;
  final String? profileImage;

  String? get imageUrl => resolveCreditProfileImage(profileImage);
}

class TitleCast {
  TitleCast({this.title, required List<TitleCastMember> members})
      : members = List.unmodifiable(members),
        needsFullCast = false;

  /// Keep the title on navigation without treating the preview as searchable.
  const TitleCast.preview(this.title)
      : members = const [],
        needsFullCast = true;

  final bool needsFullCast;

  factory TitleCast.movie(List<MovieCastMember> cast, {String? title}) {
    final ordered = [...cast]..sort((a, b) => a.order.compareTo(b.order));
    return TitleCast(
      title: title,
      members: ordered
          .map((member) => TitleCastMember(
                id: member.id,
                name: member.name,
                character: member.character,
                profileImage: member.profileImage,
              ))
          .toList(),
    );
  }

  factory TitleCast.show(List<TvShowCredit> cast, {String? title}) => TitleCast(
        title: title,
        members: cast
            .map((member) => TitleCastMember(
                  id: member.id,
                  name: member.name,
                  character: member.character ?? member.role ?? '',
                  profileImage: member.profilePath,
                ))
            .toList(),
      );

  final String? title;
  final List<TitleCastMember> members;
}
