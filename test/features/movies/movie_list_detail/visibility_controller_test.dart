import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/movies/data/movie_list_detail_service.dart';
import 'package:flixie_app/features/movies/presentation/controllers/movie_list_detail_controller.dart';
import 'package:flixie_app/models/movie_list_membership.dart';
import 'package:flixie_app/models/user.dart';
import '../../../../patrol_test/support/movie_list_detail_fixture.dart';

typedef VisibilityAck = ({String id, String visibility});

class VisibilityService extends MovieListDetailService {
  VisibilityService({bool owner = true})
      : metadata = MovieListMembership.fromJson({
          ...MovieListDetailFixture().membership,
          'description': 'Alien and The Odyssey',
          'isOwner': owner,
        });
  MovieListMembership metadata;
  Completer<MovieListMembership>? nextRead;
  final writes = <({String id, String visibility})>[];
  final pending = <Completer<VisibilityAck>>[];
  @override
  Future<MovieListMembership> members(String ownerId, String listId) =>
      nextRead?.future ?? Future.value(metadata);
  @override
  Future<User> owner(String id) async => User.fromJson(listPerson(id));
  @override
  Future<VisibilityAck> updateVisibility(String listId, String visibility) {
    writes.add((id: listId, visibility: visibility));
    final gate = Completer<VisibilityAck>();
    pending.add(gate);
    return gate.future;
  }
}

MovieListDetailController controllerFor(VisibilityService service,
        {String Function()? viewer}) =>
    MovieListDetailController(
        listId: 'fixture-list',
        ownerId: 'list-owner',
        viewer: User.fromJson(listPerson('list-owner')),
        currentViewer: viewer ?? () => 'list-owner',
        service: service);

void main() {
  test('acknowledged visibility preserves metadata and rejects an older read',
      () async {
    final service = VisibilityService();
    final controller = controllerFor(service);
    addTearDown(controller.dispose);
    await controller.refresh();
    final original = controller.membership!;
    service.nextRead = Completer();
    final oldRead = controller.refresh();
    final save = controller.updateVisibility('PUBLIC');
    expect(controller.membership!.visibility, 'FRIENDS');
    expect(await controller.updateVisibility('PRIVATE'), isFalse);
    expect(service.writes, [(id: 'fixture-list', visibility: 'PUBLIC')]);
    service.pending.single.complete((id: 'fixture-list', visibility: 'PUBLIC'));
    expect(await save, isTrue);
    service.nextRead!.complete(original);
    await oldRead;
    final saved = controller.membership!;
    expect(saved.visibility, 'PUBLIC');
    expect(saved.name, original.name);
    expect(saved.description, original.description);
    expect(saved.scope, original.scope);
    expect(saved.ownerId, original.ownerId);
    expect(saved.whoCanAddItems, original.whoCanAddItems);
    expect(saved.members, same(original.members));
    expect(saved.members.first.profileBadges, ['EARLY_ADOPTER']);
    expect(await controller.updateVisibility('PUBLIC'), isTrue);
    expect(await controller.updateVisibility('invalid'), isFalse);
    expect(service.writes, hasLength(1));
  });

  test('failed or mismatched saves retain visibility and allow retry',
      () async {
    final service = VisibilityService();
    final controller = controllerFor(service);
    addTearDown(controller.dispose);
    await controller.refresh();
    final failed = controller.updateVisibility('PRIVATE');
    service.pending[0].completeError(StateError('offline'));
    expect(await failed, isFalse);
    final mismatch = controller.updateVisibility('PRIVATE');
    service.pending[1].complete((id: 'another-list', visibility: 'PRIVATE'));
    expect(await mismatch, isFalse);
    expect(controller.membership!.visibility, 'FRIENDS');
    final retry = controller.updateVisibility('PRIVATE');
    service.pending[2].complete((id: 'fixture-list', visibility: 'PRIVATE'));
    expect(await retry, isTrue);
    expect(controller.membership!.visibility, 'PRIVATE');
  });

  test('collaborator permissions do not authorize a visibility write',
      () async {
    final service = VisibilityService(owner: false);
    final controller = controllerFor(service);
    addTearDown(controller.dispose);
    await controller.refresh();
    expect(controller.canUpdateVisibility, isFalse);
    expect(await controller.updateVisibility('PUBLIC'), isFalse);
    expect(service.writes, isEmpty);
  });

  for (final dispose in [false, true]) {
    test('${dispose ? 'disposal' : 'account switch'} rejects a late save',
        () async {
      var viewer = 'list-owner';
      final service = VisibilityService();
      final controller = controllerFor(service, viewer: () => viewer);
      await controller.refresh();
      var notifications = 0;
      controller.addListener(() => notifications++);
      final save = controller.updateVisibility('PUBLIC');
      if (dispose) {
        controller.dispose();
      } else {
        viewer = 'another-account';
        addTearDown(controller.dispose);
      }
      service.pending.single
          .complete((id: 'fixture-list', visibility: 'PUBLIC'));
      expect(await save, isFalse);
      expect(controller.membership!.visibility, 'FRIENDS');
      expect(notifications, 0);
    });
  }
}
