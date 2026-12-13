import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/analytics/analytics_backend.dart';
import 'package:flixie_app/core/analytics/analytics_consent.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/l10n/localization.dart';
// Offline promo captures: current production screens, fictional fixture account.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:file/local.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/features/movies/presentation/pages/movie_detail_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/show_detail_screen.dart';
import 'package:flixie_app/features/profile/presentation/pages/profile_diary_screen.dart';
import 'package:flixie_app/features/social/presentation/pages/community_space_screen.dart';
import 'package:flixie_app/features/watchlist/presentation/pages/watchlist_screen.dart';
import '../patrol_test/support/store_screenshot_fixture.dart';
import '../patrol_test/support/store_pick_fixture.dart';
import 'package:flixie_app/features/pick_for_us/pick_for_us_screen.dart';
import 'package:flixie_app/features/watch_plans/presentation/pages/unified_watch_plans_page.dart';


const device = String.fromEnvironment('PLAY_DEVICE', defaultValue: 'phoneScreenshots');
const tablet = device != 'phoneScreenshots';
const region = String.fromEnvironment('STORE_REGION', defaultValue: 'GB');
const pixelRatio = device == 'phoneScreenshots' ? 2.625 : device == 'sevenInchScreenshots' ? 1.5 : 1.75;
const physicalSize = device == 'phoneScreenshots' ? Size(1080,2520) : device == 'sevenInchScreenshots' ? Size(900,1600) : Size(1440,2560);
const logicalSize = device == 'phoneScreenshots' ? Size(1080/2.625,2520/2.625) : device == 'sevenInchScreenshots' ? Size(600,1600/1.5) : Size(1440/1.75,2560/1.75);
final output = 'design/play-store/ready-to-upload-2026-12-05/captures/en-$region/$device';

class PromoImages implements BaseCacheManager {
  final files = const LocalFileSystem();
  final loaded = <String>[];
  @override
  Stream<FileResponse> getFileStream(String url, {String? key, Map<String,String>? headers, bool withProgress=false}) async* {
    final name = Uri.parse(url).pathSegments.last;
    final aliases = <String,String>{
      '5rhTDKUhPYvpdQIijFIs5VoWsON.jpg':'design/marketing/watchlist-reel-2026-11-07/inputs/odyssey.jpg',
      '2s6IPLtfw0GiMxlJznb1TkA6KXk.jpg':'output/corporate-tablet-2026-10-28/newsroom-poster.jpg',
    };
    final source = File(aliases[name] ?? 'output/corporate-tablet-2026-10-28/fixtures/$name');
    if(!source.existsSync()) throw StateError('Missing local artwork $url');
    Directory('$output/artwork').createSync(recursive:true);
    final file=files.file('$output/artwork/$name')..writeAsBytesSync(source.readAsBytesSync());
    loaded.add(url);
    yield FileInfo(file,FileSource.Cache,DateTime(2030),url);
  }
  @override
  dynamic noSuchMethod(Invocation i)=>super.noSuchMethod(i);
}

class PromoAuth extends StoreScreenshotAuth {
 PromoAuth():super(americanEnglish:region == 'US');
 @override
 User get dbUser {
  final u=super.dbUser;
  final items=[...?u.movieWatchlist]..sort((a,b)=>(a.movieId==1368337?-1:b.movieId==1368337?1:0));
  return u.copyWith(movieWatchlist:items);
 }
}


class PromoBinding extends WidgetsFlutterBinding {
 @override
 ViewConfiguration createViewConfigurationFor(RenderView view)=>ViewConfiguration(
  logicalConstraints:BoxConstraints.tightFor(width:logicalSize.width,height:logicalSize.height),
  physicalConstraints:BoxConstraints.tightFor(width:physicalSize.width,height:physicalSize.height),devicePixelRatio:pixelRatio);
}
void require(bool ok,String message){if(!ok)throw StateError(message);}
Iterable<Element> elements(Element root) sync* {yield root;for(final e in <Element>[]){yield e;} final children=<Element>[]; root.visitChildren(children.add);for(final c in children){yield* elements(c);}}
Future<void> main() async {
 final binding=PromoBinding();
 debugDefaultTargetPlatformOverride=TargetPlatform.android;
 final errors=<String>[];
 FlutterError.onError=(details){errors.add(details.exceptionAsString());stderr.writeln(details);};
  SharedPreferences.setMockInitialValues({'build_taste_v1:store-viewer:hidden':true});
  final images=PromoImages();
  CachedNetworkImageProvider.defaultCacheManager=images;
  PaintingBinding.instance.imageCache.maximumSize=2000;
  PaintingBinding.instance.imageCache.maximumSizeBytes=1024*1024*1024;
  for(final family in ['Manrope','Roboto','.SF Pro Display','.SF Pro Text','.SF UI Text','.SF UI Display','CupertinoSystemText','CupertinoSystemDisplay','Ahem']) {
   await (FontLoader(family)..addFont(rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf'))).load();
  }
  await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  Directory(output).createSync(recursive:true);
  final fixture=StoreScreenshotFixture(americanEnglish:region == 'US');
  final requests=<String>[];
  ApiClient.useClientForTesting(MockClient((request) async {
   final path=request.url.path;
   requests.add('${request.method} $path');
   Object? data;
   if(path=='/safety/blocks') {data=[];}
   else if(path=='/movies/id/1368337') {data={...screenshotMovies[2],'voteCount':0,'tmdbVoteCount':0};}
   else if(path.endsWith('/regional-info')) { data={'region':region,'certifications':[],'releases':[]}; }
   else if(path=='/community/activity' && request.url.queryParameters['movieId']=='1368337') {data={'movieId':1368337,'items':[],'nextCursor':null};}
   else {
    final copy=http.Request(request.method,request.url)..headers.addAll(request.headers)..bodyBytes=request.bodyBytes;
    final response=await http.Response.fromStream(await fixture.client.send(copy));
    data=jsonDecode(response.body);
    if(path=='/users/store-viewer/movie/watches' && data is List){
     data=[for(final (i,item) in data.indexed) {...item as Map,'watchedAt':'2026-11-${26+i}T19:30:00Z'}];
    }
   }
   dynamic normalise(dynamic value){
    if(value is List) return value.map(normalise).toList();
    if(value is Map){
     final result=value.map((key,item)=>MapEntry(key,normalise(item)));
     if(result['username'] is String){
      final name=result['username']=='jamie'?'astronaut':'cat';
      result['avatar']={'id':name=='astronaut'?1:2,'key':name,'displayName':name,'storagePath':'offline/$name','imageUrl':'https://fixtures.flixie.invalid/$name.png'};
     }
     return result;
    }
    if(value is String && value.startsWith('2026-10-')) return value.replaceFirst('2026-10-','2026-11-');
    return value;
   }
   return http.Response(jsonEncode(normalise(data)),200,headers:{'content-type':'application/json; charset=utf-8'});
  }));
  final auth=PromoAuth();
  final router=GoRouter(initialLocation:'/blank',routes:[
   GoRoute(path:'/blank',builder:(_,__)=>const SizedBox.shrink()),
   GoRoute(path:'/movie',builder:(_,__)=>const MovieDetailScreen(movieId:'1368337')),
   GoRoute(path:'/rating',builder:(_,__)=>const MovieDetailScreen(movieId:'157336')),
   GoRoute(path:'/plan',builder:(_,__)=>const UnifiedWatchPlansPage(id:'store-movie-night')),
   GoRoute(path:'/pick',builder:(_,__)=>PickForUsScreen(userId:'store-viewer',service:StorePickService(region:region))),
   GoRoute(path:'/watchlist',builder:(_,__)=>const WatchlistScreen()),
   GoRoute(path:'/diary',builder:(_,__)=>ProfileDiaryScreen(today:DateTime(2026,11,29))),
   GoRoute(path:'/show',builder:(_,__)=>const ShowDetailScreen(showId:'15621')),
   GoRoute(path:'/community',builder:(_,__)=>const CommunitySpaceScreen(communityId:18)),
  ]);

  final boundary=GlobalKey();
  runApp(MediaQuery(data:const MediaQueryData(size:logicalSize,devicePixelRatio:pixelRatio,padding:EdgeInsets.only(top:24,bottom:24),viewPadding:EdgeInsets.only(top:24,bottom:24)),child:RepaintBoundary(key:boundary,child:promoApp(auth,router,locale:Locale('en',region)))));
  Future<void> settle()async {await Future<void>.delayed(const Duration(milliseconds:600));binding.ensureVisualUpdate();await binding.endOfFrame;}
  Future<void> capture(String name)async {
   final deadline=DateTime.now().add(const Duration(seconds:15));
   while(true){
    final pending=<String>[];
    for(final element in elements(binding.rootElement!)){
     if(element.widget case CachedNetworkImage(:final imageUrl)) {
      final painted=elements(element).any((e)=>e.widget is RawImage && (e.widget as RawImage).image!=null);
      if(!painted)pending.add(imageUrl);
     }
    }
    if(pending.isEmpty)break;
    require(DateTime.now().isBefore(deadline),'Artwork still pending: $pending');
    await Future<void>.delayed(const Duration(milliseconds:150));binding.ensureVisualUpdate();await binding.endOfFrame;
   }
   await Future<void>.delayed(const Duration(milliseconds:850));binding.ensureVisualUpdate();await binding.endOfFrame;
   require(errors.isEmpty,'Capture errors: $errors');
   require(fixture.unexpectedRequests.isEmpty,'Unexpected API: ${fixture.unexpectedRequests}');
   final render=boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
   final image=await render.toImage(pixelRatio:pixelRatio);
   final layout=<Map<String,Object?>>[];
   for(final e in elements(binding.rootElement!)) {
    final w=e.widget;
    if(w is! Text && w is! CachedNetworkImage && w is! ButtonStyleButton)continue;
    final box=e.findRenderObject();if(box is! RenderBox || !box.hasSize)continue;
    final pos=box.localToGlobal(Offset.zero),size=box.size;
    if(!pos.dx.isFinite || !pos.dy.isFinite || size.isEmpty)continue;
    layout.add({'type':w.runtimeType.toString(),'text':w is Text ? w.data : null,'image':w is CachedNetworkImage ? w.imageUrl : null,
     'rect':[pos.dx*pixelRatio,pos.dy*pixelRatio,size.width*pixelRatio,size.height*pixelRatio]});
   }
   await File('$output/$name.layout.json').writeAsString(jsonEncode(layout));
   final data=await image.toByteData(format:ui.ImageByteFormat.png);
   await File('$output/$name.png').writeAsBytes(data!.buffer.asUint8List());image.dispose();
   stdout.writeln('Captured $name');
  }
  Future<void> open(String route)async {router.go('/blank');await settle();router.push<void>(route);await settle();}
  Future<void> press(String label)async {
   Element? found;
   for(final e in elements(binding.rootElement!)){final w=e.widget;if(w is Text && w.data==label){found=e;break;}}
   require(found!=null,'Missing native action $label');
   VoidCallback? action;found!.visitAncestorElements((e){final w=e.widget;if(w is ButtonStyleButton)action=w.onPressed;else if(w is InkResponse)action=w.onTap;else if(w is GestureDetector)action=w.onTap;return action==null;});
   require(action!=null,'Action disabled $label');action!();await settle();
  }
  await settle();
  await open('/pick');
  await press('Get hooked');await press('Continue');await press('3 hours');await press('Find my film');await capture('01-home');
  if(const bool.fromEnvironment('ONLY_PICK')) {
   await File('$output/capture-pick-receipt.json').writeAsString(jsonEncode({'date':'2026-12-05','platform':'android','release':'2.0.13 (189)','scene':'01-home','source':'Frozen release production widgets, offline fictional avatars; SCREENSHOT_ASSET_HOST uses the local image cache','requests':requests,'artwork':images.loaded.toSet().toList(),'errors':errors,'locale':'en-$region','device':device}));
   stdout.writeln('Fresh pick with complete avatar captured');exit(0);
  }
  await open('/diary');await capture('02-diary');
  await open('/watchlist');await capture('03-watchlist');
  await open('/plan');await capture('04-watch-plan');
  await open('/community');await capture('05-community');
  await open('/movie');await capture('06-odyssey');
  await open('/show');await capture('07-the-newsroom');
  await open('/rating');await press('Log watch');await press('9');await press('Recommend');await capture('08-rating');
  await File('$output/capture-receipt.json').writeAsString(jsonEncode({'source':'Current production Flutter widgets rendered with native system fonts; headless flutter-tester WITHOUT placeholder test fonts','fixture':'Fictional offline viewer; no live reads or writes','movie':'The Odyssey','requests':requests,'artwork':images.loaded.toSet().toList(),'date':'2026-12-05','locale':'en-$region','platform':'android','device':device,'tablet':tablet,'dimensions':[physicalSize.width,physicalSize.height],'errors':errors}));
  stdout.writeln('Eight current Android screens captured');
  exit(0);
}

Widget promoApp(StoreScreenshotAuth auth, GoRouter router,
        {Locale locale = const Locale('en', 'GB')}) =>
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AnalyticsController>(
            create: (_) => AnalyticsController(
                backend: _ScreenshotAnalytics(),
                consentStore: _ScreenshotConsent())),
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        Provider<MovieService>(create: (_) => MovieService()),
        ChangeNotifierProvider<WatchRequestCache>(
            create: (_) => WatchRequestCache()..syncUser(auth.dbUser.id)),
        ChangeNotifierProvider<MovieRatingPrivacy>.value(
            value: MovieRatingPrivacy.instance),
      ],
      child: MaterialApp.router(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.darkTheme,
          color: FlixieColors.background,
          builder: (context, child) => ColoredBox(
                key: const ValueKey('screenshot-app-background'),
                color: context.colors.background,
                // Store captures are stills: use the app's reduced-motion
                // treatment so decorative loops can reach a settled frame.
                child: MediaQuery(
                  data:
                      MediaQuery.of(context).copyWith(disableAnimations: true,size: logicalSize,devicePixelRatio:pixelRatio,padding:const EdgeInsets.only(top:24,bottom:24),viewPadding:const EdgeInsets.only(top:24,bottom:24)),
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
          routerConfig: router),
    );

class _ScreenshotAnalytics implements AnalyticsBackend {
  @override
  Future<void> setCollectionEnabled(bool enabled) async {}
  @override
  Future<void> logEvent(String name, Map<String, Object>? parameters) async {}
  @override
  Future<void> logScreenView(String screenName) async {}
}

class _ScreenshotConsent implements AnalyticsConsentStore {
  @override
  Future<AnalyticsConsent> read() async => AnalyticsConsent.declined;
  @override
  Future<void> write(AnalyticsConsent consent) async {}
}

// Fictional social data is shared by list, home and detail responses.
List<Map<String, dynamic>> screenshotRecommendations(String scope, int id) => [
      for (final (user, rating) in [
        (screenshotFriend, 9),
        (
          {
            'id': 'store-morgan',
            'username': 'morganlee',
            'profileBadges': <String>[]
          },
          8
        )
      ])
        {
          'userId': user['id'],
          'username': user['username'],
          'profileBadges': user['profileBadges'],
          'watched': id != 1368337,
          'rating': id == 1368337 ? null : rating,
          'ratingScope': scope,
          'recommends': id != 1368337,
        },
    ];

// Representative purchase offers for the fictional capture profile. The Odyssey has no fixture offer;
// no live service is queried.
List<Map<String, dynamic>> screenshotProviders(int id,
        {String region = 'GB'}) =>
    id == 1368337
        ? []
        : [
            {
              'id': 2,
              'providerName': 'Apple TV',
              'logoPath': '/9ghgSC0MA082EL6HLCW3GalykFD.jpg',
              'displayPriority': 1,
              'availabilityTypes': ['buy'],
              'movies': true,
              'tvShows': true,
              'supportsGb': true,
              'watchUrl':
                  'https://www.themoviedb.org/${id == 15621 ? 'tv' : 'movie'}/$id/watch?locale=$region',
            },
          ];
