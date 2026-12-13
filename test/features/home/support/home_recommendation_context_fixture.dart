import 'package:flixie_app/features/recommendations/models/friend_endorsement.dart';
import 'package:flixie_app/models/movie_short.dart';

const denseRecommendation = MovieShort(
    id: 348,
    name: 'Alien',
    releaseDate: '1979-05-25',
    recommendationReasons: [
      'Matches your interest in spacecraft',
      'Highly rated by movie fans',
      'Because you enjoy Science Fiction',
      'Similar to films in your favourites',
    ],
    friendEndorsements: [
      FriendEndorsement(
          userId: 'fictional-jamie',
          username: 'Jamie With A Long Display Name',
          action: 'recommendation',
          profileBadges: ['FOUNDER']),
      FriendEndorsement(
          userId: 'fictional-robin',
          username: 'Robin With A Long Display Name',
          action: 'recommendation',
          profileBadges: ['EARLY_ADOPTER']),
    ]);

MovieShort recommendationWithFriends(int count) => MovieShort(
    id: denseRecommendation.id,
    name: denseRecommendation.name,
    releaseDate: denseRecommendation.releaseDate,
    recommendationReasons: denseRecommendation.recommendationReasons,
    friendEndorsements: [
      ...denseRecommendation.friendEndorsements,
      const FriendEndorsement(
          userId: 'fictional-alex',
          username: 'Alex',
          action: 'recommendation',
          profileBadges: ['OG_USER']),
      const FriendEndorsement(
          userId: 'fictional-sam', username: 'Sam', action: 'recommendation'),
    ].take(count).toList());
