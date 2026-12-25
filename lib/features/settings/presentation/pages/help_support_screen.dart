import 'package:flixie_app/l10n/localization.dart';
import 'package:flutter/material.dart';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/guides/presentation/widgets/how_to_guides.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(
        backgroundColor: context.colors.background,
        elevation: 0,
        title: Text(
          'Help & Support',
          style: TextStyle(
            color: context.colors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const HowToGuides(),
          const SizedBox(height: 26),
          const _SectionHeader('Getting Started'),
          const _FaqTile(
            question: 'What is Flixie?',
            answer:
                'Flixie is a social film app where you can track what you\'ve watched, '
                'build a watchlist, rate films, and invite friends to watch together.',
          ),
          const _FaqTile(
            question: 'Is registration required to use Flixie?',
            answer:
                'Yes. A free Flixie account is required because your film activity, '
                'preferences, lists, reviews, friendships, groups, and Watch Plans '
                'are connected to your profile.',
          ),
          const _FaqTile(
            question: 'Where does Flixie\'s data come from?',
            answer:
                'All film details, cast and crew information, release dates, and more '
                'are sourced from The Movie Database (TMDB) - a reliable and comprehensive '
                'database dedicated to film and television. Any updates made on TMDB are '
                'reflected in Flixie to ensure you always have the most current information. '
                'Streaming availability data is powered by JustWatch, an international '
                'streaming guide used by over 20 million people per month.',
          ),
          const _FaqTile(
            question: 'How frequently is content updated?',
            answer:
                'Our platform updates its data nightly, so you can count on finding the '
                'latest films, shows, and information about casts and crews whenever you '
                'visit. It\'s like having a constantly evolving menu of entertainment at '
                'your fingertips.',
          ),
          const SizedBox(height: 12),
          _SectionHeader(context.l10n.watchlistWatchedFavourites),
          const _FaqTile(
            question: 'How do I add a film to my watchlist?',
            answer: 'Open any film\'s detail page and tap the bookmark icon. '
                'It will be saved to your Watchlist tab so you never lose track of '
                'what to watch next.',
          ),
          const _FaqTile(
            question: 'How do I mark a film as watched?',
            answer: 'Open the film, tap Rate & log, then Save watch. '
                'A rating is optional. Tap Log again to record another viewing.',
          ),
          _FaqTile(
            question: context.l10n.howDoIAddAMovieToMyFavourites,
            answer: context.l10n.onAMovieSDetailPageTapTheHeartIconItWill,
          ),
          const SizedBox(height: 12),
          const _SectionHeader('Friends & Requests'),
          const _FaqTile(
            question: 'How do I add a friend?',
            answer:
                'Use the Search tab to find users by username, then visit their profile '
                'and tap the "Add Friend" button.',
          ),
          const _FaqTile(
            question: 'How do I invite someone to watch a film?',
            answer: 'Open a film\'s detail page and tap "Invite to Watch". '
                'Select a friend, add an optional message, then tap Send Invite. '
                'They\'ll see the Watch Plan in their Notifications.',
          ),
          const _FaqTile(
            question: 'Where do I see my Watch Plans?',
            answer: 'Tap "Plans" on Home to see your Watch Plans. '
                'Plans needing a reply and upcoming plans are grouped separately. '
                'Open a plan to reply, check the time or see its recap.',
          ),
          const SizedBox(height: 12),
          const _SectionHeader('Account & Settings'),
          const _FaqTile(
            question: 'How do I change my password?',
            answer: 'Go to Profile → Settings → Change Password. '
                'You\'ll need to enter your current password before setting a new one.',
          ),
          const _FaqTile(
            question: 'I forgot my password - what do I do?',
            answer:
                'On the login screen, tap "Forgot Password" and enter your email. '
                'We\'ll send you a reset link.',
          ),
          const _FaqTile(
            question: 'How do I sign out?',
            answer:
                'Scroll to the bottom of your Profile page and tap the "Sign Out" button.',
          ),
          const SizedBox(height: 12),
          const _SectionHeader('Ratings & Reviews'),
          const _FaqTile(
            question: 'How do I rate a film?',
            answer: 'Tap Rate & log and choose a score from 1 to 10. '
                'For an unrated watch, tap Add rating or Rate latest on the film.',
          ),
          const _FaqTile(
            question: 'Where can I see all my reviews?',
            answer:
                'Go to Profile → My Reviews to see every film you\'ve rated.',
          ),
          const SizedBox(height: 12),
          const _SectionHeader('Safety & Moderation'),
          const _FaqTile(
            question: 'How do I report a user or content?',
            answer:
                'Open the menu on a user profile, review, message, or other social '
                'content and choose Report. Select the reason and the Flixie team '
                'will review it. Reports are confidential.',
          ),
          const _FaqTile(
            question: 'How do I block someone?',
            answer:
                'Open their profile menu and choose Block user. Blocking removes '
                'the friendship, hides their content, and prevents further direct '
                'interaction. Manage blocked users in Settings → Blocked Users.',
          ),
          const _FaqTile(
            question: 'How do I contact Flixie about a safety issue?',
            answer:
                'Email flixieadmin@gmail.com. Include the username and a short '
                'description of the issue. If anyone is in immediate danger, '
                'contact your local emergency services.',
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          color: FlixieColors.primary,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _FaqTile extends StatefulWidget {
  const _FaqTile({required this.question, required this.answer});
  final String question;
  final String answer;

  @override
  State<_FaqTile> createState() => _FaqTileState();
}

class _FaqTileState extends State<_FaqTile> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(10);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Material(
          color: context.colors.tabBarBackgroundFocused,
          shape: RoundedRectangleBorder(borderRadius: borderRadius),
          clipBehavior: Clip.antiAlias,
          child: Theme(
            // Remove the default divider ExpansionTile adds
            data: Theme.of(context).copyWith(
              dividerColor: Colors.transparent,
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
            ),
            child: ExpansionTile(
              shape: RoundedRectangleBorder(borderRadius: borderRadius),
              collapsedShape:
                  RoundedRectangleBorder(borderRadius: borderRadius),
              tilePadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              onExpansionChanged: (v) => setState(() => _expanded = v),
              trailing: Icon(
                _expanded ? Icons.remove : Icons.add,
                color: FlixieColors.primary,
                size: 20,
              ),
              title: Text(
                widget.question,
                style: TextStyle(
                  color: context.colors.light,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              children: [
                Text(
                  widget.answer,
                  style: TextStyle(
                    color: context.colors.medium,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
