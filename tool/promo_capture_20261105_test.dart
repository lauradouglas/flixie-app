// Offline marketing captures of current production widgets. Fictional accounts only.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flixie_app/models/profile_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/presentation/widgets/rewatch_log_sheet.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/friend_plan/friend_plan_recap.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/watch_request.dart';

void main() {
 testWidgets('capture isolated current promo log and completed recap', (tester) async {
  SharedPreferences.setMockInitialValues({});
  for(final family in ['Manrope','Roboto','.SF Pro Display']) {
   await (FontLoader(family)..addFont(rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf'))).load();
  }
  await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  tester.view.devicePixelRatio=1;
  tester.view.physicalSize=const Size(440,1100);
  await tester.binding.setSurfaceSize(const Size(440,1100));
  addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(()=>tester.binding.setSurfaceSize(null));
  for(final name in ['astronaut','cat']) {
   final info=await tester.runAsync(() async {
    final bytes=await File('design/marketing/instagram-diary-2026-10-26/fixtures/$name.png').readAsBytes();
    final codec=await ui.instantiateImageCodec(bytes);
    return ImageInfo(image:(await codec.getNextFrame()).image);
   });
   PaintingBinding.instance.imageCache.putIfAbsent(CachedNetworkImageProvider('https://fixtures.flixie.invalid/$name.png'),()=>OneFrameImageStreamCompleter(Future.value(info!)));
  }
  Map<String,dynamic> avatar(String name)=>{'id':name=='cat'?2:1,'key':name,'displayName':name,'storagePath':'offline/$name','imageUrl':'https://fixtures.flixie.invalid/$name.png'};
  final key=GlobalKey();
  final jamie={'id':'promo-jamie','username':'jamie','avatar':avatar('astronaut'),'profileBadges':['EARLY_ADOPTER']};
  Future<void> mount(Widget child) async {
   await tester.pumpWidget(MaterialApp(debugShowCheckedModeBanner:false,theme:AppTheme.darkTheme,home:RepaintBoundary(key:key,child:Scaffold(body:child))));
   await tester.pumpAndSettle();
   expect(tester.takeException(),isNull);
  }
  Future<void> capture(String name) async {
   final boundary=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
   await tester.runAsync(() async {
    final image=await boundary.toImage(pixelRatio:3);
    final bytes=await image.toByteData(format:ui.ImageByteFormat.png);
    await File('design/marketing/promo-v6-2026-11-05/captures/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
   });
  }
  await mount(RewatchLogSheet(embedded:true,movieTitle:'Interstellar',movieYear:'2014',initialWatchedAt:'2026-11-04T19:30:00Z',initialRating:9,initialRecommended:true,companions:[FriendshipUser.fromJson(jamie)],isPlanReview:true,loadFriends:()async=>[],onSubmit:({required watchedAt,required rating,required recommended,required notes})async{}));
  await tester.tap(find.byKey(const ValueKey('cinema-checkbox')));
  await tester.enterText(find.byType(TextField).first,'Even better on the big screen.');
  tester.testTextInput.hide();await tester.pumpAndSettle();
  await tester.drag(find.byType(SingleChildScrollView).first,const Offset(0,1500));await tester.pumpAndSettle();
  expect(tester.widget<CheckboxListTile>(find.byKey(const ValueKey('cinema-checkbox'))).value,isTrue);
  expect(find.text('jamie'),findsOneWidget);
  await capture('cinema-with-jamie-log');
  final request=WatchRequest.fromJson({
   'id':'promo-completed-plan','requesterId':'promo-you','recipientId':'promo-jamie',
   'requester':{'id':'promo-you','username':'you','avatar':avatar('cat'),'profileBadges':['EARLY_ADOPTER']},'recipient':jamie,
   'status':'ACCEPTED','type':'MOVIE_WATCH_REQUEST','movieId':157336,
   'watchConfirmations':[
    {'id':'promo-y','userId':'promo-you','watched':true,'rating':9,'recommended':true,'watchEntryId':'promo-watch-y','watchEntry':{'watchedAtCinema':true,'watchedAt':'2026-11-04T19:30:00Z','notes':'Even better on the big screen.'}},
    {'id':'promo-j','userId':'promo-jamie','watched':true,'rating':8,'recommended':true,'watchEntryId':'promo-watch-j','watchEntry':{'watchedAtCinema':true,'watchedAt':'2026-11-04T19:30:00Z','notes':'That soundtrack. Wow.'}}
   ]});
  await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
  await mount(SingleChildScrollView(padding:const EdgeInsets.all(20),child:FriendPlanRecap(request:request,title:'Interstellar',myUserId:'promo-you',myAvatar:ProfileAvatar.fromJson(avatar('cat')),myProfileBadges:const ['EARLY_ADOPTER'],onConfirmWatched:(){},onNewPlan:(){})));
  expect(find.text('9/10'),findsOneWidget);expect(find.text('8/10'),findsOneWidget);
  expect(find.text('That soundtrack. Wow.'),findsOneWidget);expect(find.text('Even better on the big screen.'),findsOneWidget);
  await capture('both-rated-with-notes-recap');
 });
}
