// Offline marketing examples; no API calls or real account data.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_friends_section.dart';
import 'package:flixie_app/models/movie_friend_activity.dart';
import 'package:flixie_app/models/profile_avatar.dart';
const destination='output/corporate-social-2026-10-28';
const friends=[
 MovieFriendActivity(userId:'fictional-jamie',username:'Jamie',avatar:ProfileAvatar(id:1,key:'astronaut',displayName:'Astronaut',storagePath:'offline/astronaut',imageUrl:'https://fixtures.flixie.invalid/astronaut.png'),profileBadges:['EARLY_ADOPTER'],onWatchlist:false,watched:true,favorited:true,rating:9,recommended:true,watchCount:2),
 MovieFriendActivity(userId:'fictional-sophie',username:'Sophie',avatar:ProfileAvatar(id:2,key:'cat',displayName:'Black cat',storagePath:'offline/cat',imageUrl:'https://fixtures.flixie.invalid/cat.png'),profileBadges:['FOUNDER'],onWatchlist:false,watched:true,favorited:false,rating:8,recommended:true,reviewed:true),
 MovieFriendActivity(userId:'fictional-alex',username:'Alex',avatar:ProfileAvatar(id:3,key:'axolotl',displayName:'Axolotl',storagePath:'offline/axolotl',imageUrl:'https://fixtures.flixie.invalid/axolotl.png'),profileBadges:['EARLY_ADOPTER'],onWatchlist:false,watched:true,favorited:false,rating:6,recommended:false),
 MovieFriendActivity(userId:'fictional-robin',username:'Robin',avatar:ProfileAvatar(id:1,key:'astronaut',displayName:'Astronaut',storagePath:'offline/astronaut',imageUrl:'https://fixtures.flixie.invalid/astronaut.png'),profileBadges:['EARLY_ADOPTER'],onWatchlist:true,watched:false,favorited:false),
];
void main(){testWidgets('render Odyssey friends with fictional ratings and own avatar borders',(tester)async{
 for(final family in ['Manrope','Roboto','.SF Pro Display']) {await (FontLoader(family)..addFont(rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf'))).load();}
 await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
 for(final source in [('astronaut',126.0,742.0),('cat',126.0,984.0),('axolotl',370.0,742.0)]){
 final info=await tester.runAsync(()async{final codec=await ui.instantiateImageCodec(await File('design/avatar-selection-2026-09-29/avatar-reference.png').readAsBytes());final original=(await codec.getNextFrame()).image;final recorder=ui.PictureRecorder();Canvas(recorder).drawImageRect(original,Rect.fromLTWH(source.$2,source.$3,184,184),const Rect.fromLTWH(0,0,184,184),Paint());final cropped=await recorder.endRecording().toImage(184,184);original.dispose();return ImageInfo(image:cropped);});
 PaintingBinding.instance.imageCache.putIfAbsent(CachedNetworkImageProvider('https://fixtures.flixie.invalid/${source.$1}.png'),()=>OneFrameImageStreamCompleter(Future.value(info!)));
 }
 final posterInfo=await tester.runAsync(()async{final codec=await ui.instantiateImageCodec(await File('$destination/odyssey.jpg').readAsBytes());return ImageInfo(image:(await codec.getNextFrame()).image);});
 PaintingBinding.instance.imageCache.putIfAbsent(FileImage(File('$destination/odyssey.jpg')),()=>OneFrameImageStreamCompleter(Future.value(posterInfo!)));
 tester.view.devicePixelRatio=1;tester.view.physicalSize=const Size(390,760);await tester.binding.setSurfaceSize(const Size(390,760));
 final key=GlobalKey(); final friendsKey=GlobalKey();
 await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(debugShowCheckedModeBanner:false,theme:AppTheme.darkTheme,home:Scaffold(backgroundColor:const Color(0xff151522),appBar:AppBar(backgroundColor:const Color(0xff151522),title:const Text('The Odyssey'),leading:const Icon(Icons.arrow_back_ios_new_rounded,size:18)),body:SingleChildScrollView(child:Padding(padding:const EdgeInsets.fromLTRB(18,8,18,24),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(crossAxisAlignment:CrossAxisAlignment.start,children:[ClipRRect(borderRadius:BorderRadius.circular(8),child:Image.file(File('$destination/odyssey.jpg'),width:84,height:126,fit:BoxFit.cover)),const SizedBox(width:18),const Expanded(child:Padding(padding:EdgeInsets.only(top:8),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('The Odyssey',style:TextStyle(fontSize:26,fontWeight:FontWeight.w800)),SizedBox(height:8),Text('2026 · Adventure',style:TextStyle(color:Color(0xffB7C2D0))),SizedBox(height:12),Text('Your next cinema night?',style:TextStyle(fontSize:14,color:Color(0xffB7C2D0)))])))]),const SizedBox(height:22),Row(mainAxisAlignment:MainAxisAlignment.spaceAround,children:[for(final action in [(Icons.star_outline_rounded,'Rate'),(Icons.bookmark_outline_rounded,'Watchlist'),(Icons.favorite_outline_rounded,'Favourite'),(Icons.ios_share_rounded,'Share')])Column(children:[Icon(action.$1,color:const Color(0xffB388FF)),const SizedBox(height:6),Text(action.$2,style:const TextStyle(fontSize:12))])]),const SizedBox(height:26),RepaintBoundary(key:friendsKey,child:MovieFriendsSection(movieId:1368337,activities:friends,signedIn:true,loading:false,summaryLoaded:true,hasSummary:true,hasError:false,onReload:(){})),const SizedBox(height:22),SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:(){},icon:const Icon(Icons.calendar_month_outlined),label:const Text('Make a Watch Plan')))])))))));
 await tester.pumpAndSettle();expect(tester.takeException(),isNull);expect(find.text('Jamie'),findsOneWidget);expect(find.text('9/10'),findsOneWidget);expect(find.text('8/10'),findsOneWidget);expect(find.text('6/10'),findsOneWidget);
 await tester.runAsync(()async{final image=await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio:2);final data=await image.toByteData(format:ui.ImageByteFormat.png);await File('$destination/odyssey-friends.png').writeAsBytes(data!.buffer.asUint8List());image.dispose();});
 await tester.runAsync(()async{final image=await (friendsKey.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio:2);final data=await image.toByteData(format:ui.ImageByteFormat.png);await File('$destination/odyssey-friends-detail.png').writeAsBytes(data!.buffer.asUint8List());image.dispose();});
 await tester.pumpWidget(const SizedBox());tester.view.resetDevicePixelRatio();tester.view.resetPhysicalSize();await tester.binding.setSurfaceSize(null);
});}
