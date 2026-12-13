import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/pick_for_us/widgets/pick_people_picker.dart';
import 'package:flixie_app/features/social/data/starred_people.dart';
import 'package:flixie_app/models/friendship.dart';

Future<void> friendSelectionJourney(WidgetTester tester) async {
  final savedStars = Set<String>.of(StarredPeople.instance.ids);
  StarredPeople.instance.ids = {'favourite'};
  addTearDown(() => StarredPeople.instance.ids = savedStars);
  String? selected;
  const friends = [
    Friendship(
        id: 'a',
        friend: FriendshipUser(id: 'ordinary', username: 'Casey'),
        createdAt: '',
        updatedAt: ''),
    Friendship(
        id: 'b',
        friend: FriendshipUser(id: 'favourite', username: 'Jamie'),
        createdAt: '',
        updatedAt: ''),
  ];
  await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: StatefulBuilder(
              builder: (context, update) => PickPeoplePicker(
                    company: 'friend',
                    friends: friends,
                    groups: const [],
                    loading: false,
                    error: null,
                    friendId: selected,
                    groupId: null,
                    onRetry: () {},
                    onGroup: (_) {},
                    onFriend: (id) => update(() => selected = id),
                  )))));
  expect(tester.getTopLeft(find.text('Jamie')).dy,
      lessThan(tester.getTopLeft(find.text('Casey')).dy));
  expect(find.byTooltip('Favourite friend'), findsOneWidget);
  await tester.tap(find.text('Jamie'));
  await tester.pumpAndSettle();
  expect(selected, 'favourite');
  expect(find.byType(TextField), findsNothing);
  expect(find.text('Casey'), findsNothing);
  expect(find.text('Jamie'), findsOneWidget);
  expect(find.byTooltip('Favourite friend'), findsOneWidget);
  await tester.tap(find.text('Edit'));
  await tester.pumpAndSettle();
  expect(find.byType(TextField), findsOneWidget);
  expect(find.text('Casey'), findsOneWidget);
  await tester.tap(find.text('Casey'));
  await tester.pumpAndSettle();
  expect(selected, 'ordinary');
  expect(find.byType(TextField), findsNothing);
  expect(find.text('Casey'), findsOneWidget);
  expect(find.byTooltip('Favourite friend'), findsNothing);
}

void main() {
  testWidgets('favourites lead with stars; choosing collapses and Edit reopens',
      friendSelectionJourney);
}
