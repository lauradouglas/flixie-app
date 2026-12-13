import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/pick_for_us/widgets/pick_people_picker.dart';
import 'package:flixie_app/models/group.dart';

void main() {
  testWidgets(
      'group selection collapses, Edit reopens, unsupported counts cannot be picked',
      (tester) async {
    String? selected;
    const groups = [
      Group(
          id: 'one',
          name: 'Just the owner',
          ownerId: 'fixture',
          memberCount: 1),
      Group(
          id: 'valid', name: 'Alien club', ownerId: 'fixture', memberCount: 3),
      Group(id: 'big', name: 'Big group', ownerId: 'fixture', memberCount: 13),
    ];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: StatefulBuilder(
                builder: (context, update) => PickPeoplePicker(
                      company: 'group',
                      friends: const [],
                      groups: groups,
                      loading: false,
                      error: null,
                      friendId: null,
                      groupId: selected,
                      onRetry: () {},
                      onFriend: (_) {},
                      onGroup: (id) => update(() => selected = id),
                    )))));
    for (final name in ['Just the owner', 'Big group']) {
      final row = tester.widget<ListTile>(
          find.ancestor(of: find.text(name), matching: find.byType(ListTile)));
      expect(row.onTap, isNull);
      expect(row.enabled, isFalse);
    }
    await tester.tap(find.text('Alien club'));
    await tester.pumpAndSettle();
    expect(selected, 'valid');
    expect(find.byType(TextField), findsNothing);
    expect(find.text('3 accepted members'), findsOneWidget);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Just the owner'), findsOneWidget);
    expect(selected, 'valid');
  });
}
