import 'package:flixie_app/models/movie_list.dart';
import 'package:flutter/material.dart';

class ListFriendLimitNotice extends StatelessWidget {
  const ListFriendLimitNotice({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: const Text(
            'You can share with up to ${MovieList.maxCollaborators} friends. Remove someone to add another friend.'),
      );
}
