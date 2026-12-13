import 'review/review_editor_media_header.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'review/review_rating_tiles.dart';
import 'dart:async';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:flixie_app/models/review.dart';
import 'package:flixie_app/features/profile/presentation/controllers/review_reactions_controller.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';

class WriteReviewSheet extends StatefulWidget {
  const WriteReviewSheet({
    super.key,
    this.embedded = false,
    this.onBusyChanged,
    this.onClose,
    this.movieId,
    this.showId,
    required this.userId,
    required this.onSubmitted,
    this.mediaTitle,
    this.mediaPoster,
    this.initialWatchedAt,
    this.initialRating,
    this.initialRecommended,
    this.watchEntryId,
    this.watchEntries = const [],
    this.initialTitle = '',
    this.initialBody = '',
    this.initialContainsSpoilers = false,
  }) : assert((movieId == null) != (showId == null));

  final ValueChanged<bool>? onBusyChanged;
  final bool embedded;
  final VoidCallback? onClose;
  final String? mediaTitle, mediaPoster, initialWatchedAt;
  final int? movieId;
  final int? showId;
  final String userId;
  final void Function(Review review) onSubmitted;
  final double? initialRating;
  final bool? initialRecommended;
  final String? watchEntryId;
  final List<MovieWatchEntry> watchEntries;
  final String initialTitle, initialBody;
  final bool initialContainsSpoilers;

  @override
  State<WriteReviewSheet> createState() => _WriteReviewSheetState();
}

class _WriteReviewSheetState extends State<WriteReviewSheet> {
  final ReviewReactionsController _reviewReactions =
      ReviewReactionsController.instance;
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();

  String? _watchEntryId;
  int? _rating;
  late bool _recommended;
  bool _containsSpoilers = false;
  bool _isSubmitting = false;
  String? _submitError;
  bool _editingRating = false;

  @override
  void initState() {
    super.initState();
    _watchEntryId = widget.watchEntryId;
    _titleController.text = widget.initialTitle;
    _bodyController.text = widget.initialBody;
    _containsSpoilers = widget.initialContainsSpoilers;
    final initial = widget.initialRating;
    _rating = initial != null && initial >= 1 && initial <= 10
        ? initial.round()
        : null;
    _recommended = widget.initialRecommended ?? true;
    _editingRating = _rating == null;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting ||
        _rating == null ||
        !_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });
    widget.onBusyChanged?.call(true);

    try {
      final draft = Review(
        id: '',
        userId: widget.userId,
        movieId: widget.movieId,
        watchEntryId: _watchEntryId,
        showId: widget.showId,
        rating: _rating!,
        title: _titleController.text.trim(),
        body: _bodyController.text.trim(),
        upvotes: 0,
        downvotes: 0,
        containsSpoilers: _containsSpoilers,
        language: 'en',
        recommended: _recommended,
        createdAt: DateTime.now().toIso8601String(),
        updatedAt: DateTime.now().toIso8601String(),
      );

      final created = await _reviewReactions.addReview(draft);
      if (mounted) {
        final analytics = context.read<AnalyticsController?>();
        // A confirmed review must finish even if optional analytics stalls.
        if (analytics != null) {
          unawaited(Future<void>.sync(() => analytics.reviewCreated(
                contentType: widget.showId == null ? 'movie' : 'show',
                contentId: widget.movieId ?? widget.showId!,
                recommended: _recommended,
                source: widget.embedded
                    ? 'onboarding'
                    : widget.showId == null
                        ? 'movie_detail'
                        : 'show_detail',
              )).catchError((Object _) {}));
        }
        widget.onSubmitted(created);
        if (!widget.embedded) Navigator.of(context).pop(created);
      }
    } catch (e) {
      if (mounted) {
        // The underlying Scaffold's toast is obscured by this modal sheet.
        // Keep the safe API reason and retry action beside the draft instead.
        setState(() => _submitError = e is ApiException
            ? e.message
            : 'Couldn’t submit your review. Your draft is still here. Try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
        widget.onBusyChanged?.call(false);
      }
    }
  }

  String _watchLabel(MovieWatchEntry entry) {
    final date = DateTime.tryParse(entry.watchedAt ?? '');
    final index =
        widget.watchEntries.length - widget.watchEntries.indexOf(entry);
    return 'Watch $index · ${date == null ? 'No date' : MaterialLocalizations.of(context).formatMediumDate(date.toLocal())}';
  }

  bool get _hasWatchChoice => widget.movieId != null;

  String? get _watchDate {
    final entry = widget.watchEntries
        .where((entry) => entry.id == _watchEntryId)
        .firstOrNull;
    final raw = entry?.watchedAt ??
        (_watchEntryId == widget.watchEntryId ? widget.initialWatchedAt : null);
    final date = DateTime.tryParse(raw ?? '');
    return date == null
        ? null
        : MaterialLocalizations.of(context).formatMediumDate(date.toLocal());
  }

  Widget _editorField(
          {required String label,
          required String hint,
          required TextEditingController controller,
          bool body = false}) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: TextStyle(color: context.colors.light, fontSize: 14)),
        const SizedBox(height: 8),
        if (body)
          Expanded(
              child: _reviewTextField(
                  controller: controller, hint: hint, body: true))
        else
          _reviewTextField(controller: controller, hint: hint, body: false),
      ]);

  Widget _reviewTextField(
          {required TextEditingController controller,
          required String hint,
          required bool body}) =>
      TextFormField(
          controller: controller,
          enabled: !_isSubmitting,
          minLines: body ? null : 1,
          expands: body,
          textAlignVertical:
              body ? TextAlignVertical.top : TextAlignVertical.center,
          maxLines: body ? null : 3,
          textCapitalization: TextCapitalization.sentences,
          textInputAction:
              body ? TextInputAction.newline : TextInputAction.next,
          style:
              TextStyle(color: context.colors.white, fontSize: 14, height: 1.5),
          decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: context.colors.medium),
              filled: true,
              fillColor: context.colors.surfaceElevated,
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: context.colors.primaryText))),
          validator: (value) => value == null || value.trim().isEmpty
              ? (body ? 'Add your thoughts.' : 'Give your review a title.')
              : null);

  Widget _editor() => Column(
          key: const ValueKey('review-editor'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.mediaTitle != null) ...[
              ReviewEditorMediaHeader(
                  title: widget.mediaTitle!,
                  poster: widget.mediaPoster,
                  movieId: widget.movieId,
                  showId: widget.showId,
                  watchDate: _watchEntryId != null ? _watchDate : null),
              const SizedBox(height: 20),
            ],
            _editorField(
                label: 'Review title',
                hint: 'Still thinking about that ending',
                controller: _titleController),
            const SizedBox(height: 16),
            Expanded(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 160),
                    child: _editorField(
                        label: 'Your review',
                        hint: 'What made this one memorable?',
                        controller: _bodyController,
                        body: true))),
          ]);

  Widget _reviewOptions(double availableWidth) {
    if (_hasWatchChoice &&
        !_editingRating &&
        _rating != null &&
        availableWidth >= 330 &&
        MediaQuery.textScalerOf(context).scale(14) <= 17) {
      return Row(children: [
        SizedBox(
            width: 122,
            child: InkWell(
                onTap: _isSubmitting
                    ? null
                    : () => setState(() => _editingRating = true),
                borderRadius: BorderRadius.circular(8),
                child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(children: [
                            Icon(Icons.star_rounded,
                                color: context.colors.warning, size: 22),
                            const SizedBox(width: 5),
                            Text('$_rating / 10',
                                style: TextStyle(
                                    color: context.colors.warning,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700))
                          ]),
                          Padding(
                              padding: const EdgeInsets.only(left: 27),
                              child: Text('Change rating',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: context.colors.primaryText))),
                        ])))),
        Container(width: 1, height: 44, color: context.colors.tabBarBorder),
        const SizedBox(width: 12),
        Expanded(child: _watchChoice()),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _ratingEditor(),
      if (_hasWatchChoice) ...[const SizedBox(height: 12), _watchChoice()],
    ]);
  }

  Widget _toggle(
          {required String title,
          required IconData icon,
          required bool value,
          required ValueChanged<bool> onChanged}) =>
      Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Material(
              color: context.colors.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _isSubmitting ? null : () => onChanged(!value),
                  child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 44),
                          child: Row(children: [
                            SizedBox(
                                width: 48,
                                height: 44,
                                child: Transform.scale(
                                    scale: .75,
                                    child: Switch(
                                        value: value,
                                        onChanged:
                                            _isSubmitting ? null : onChanged,
                                        activeTrackColor: title == 'Recommend'
                                            ? context.colors.success
                                            : context.colors.primary,
                                        thumbIcon:
                                            WidgetStateProperty.resolveWith(
                                                (states) => states.contains(
                                                        WidgetState.selected)
                                                    ? const Icon(Icons.check,
                                                        size: 16)
                                                    : null)))),
                            const SizedBox(width: 8),
                            Expanded(
                                child: Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 8),
                                    child: Text(title,
                                        style: const TextStyle(fontSize: 13)))),
                          ]))))));

  Widget _watchChoice() => DropdownButtonFormField<String>(
        key: const ValueKey('review-watch-choice'),
        initialValue: _watchEntryId ?? '',
        isExpanded: true,
        style: TextStyle(color: context.colors.light, fontSize: 13),
        itemHeight: null,
        selectedItemBuilder: (context) => [
          const Align(
              alignment: Alignment.centerLeft,
              child: Text('Standalone review')),
          if (widget.watchEntryId != null &&
              !widget.watchEntries
                  .any((entry) => entry.id == widget.watchEntryId))
            const Align(
                alignment: Alignment.centerLeft,
                child: Text('Linked watch')),
          for (final entry in widget.watchEntries)
            Align(
                alignment: Alignment.centerLeft,
                child: Text(_watchLabel(entry))),
        ],
        decoration: InputDecoration(
          prefixIcon: Icon(Icons.link_rounded,
              color: context.colors.primaryText, size: 18),
          prefixIconConstraints:
              const BoxConstraints(minWidth: 32, minHeight: 44),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          filled: true,
          fillColor: context.colors.surface,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: context.colors.tabBarBorder)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: context.colors.tabBarBorder)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: context.colors.primaryText)),
        ),
        items: [
          const DropdownMenuItem(value: '', child: Text('Standalone review')),
          if (widget.watchEntryId != null &&
              !widget.watchEntries
                  .any((entry) => entry.id == widget.watchEntryId))
            DropdownMenuItem(
                value: widget.watchEntryId,
                child: const Text('The watch you just logged')),
          for (final entry in widget.watchEntries)
            DropdownMenuItem(
                value: entry.id,
                child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(_watchLabel(entry)))),
        ],
        onChanged: _isSubmitting
            ? null
            : (value) =>
                setState(() => _watchEntryId = value == '' ? null : value),
      );

  Widget _ratingEditor() =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 4,
            children: [
              Semantics(
                  label: _rating == null
                      ? 'No rating selected'
                      : 'Rating $_rating out of 10',
                  child: ExcludeSemantics(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          if (_rating != null) ...[
                            Icon(Icons.star_rounded,
                                color: context.colors.warning, size: 24),
                            const SizedBox(width: 6)
                          ],
                          Flexible(
                              child: Text(
                                  _rating == null
                                      ? 'Your rating'
                                      : '$_rating / 10',
                                  style: TextStyle(
                                      color: _rating == null
                                          ? context.colors.light
                                          : context.colors.warning,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700))),
                        ]),
                      ]))),
              TextButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => setState(() => _editingRating = !_editingRating),
                  child: Text(_editingRating ? 'Done' : 'Change rating')),
            ]),
        if (_editingRating) ...[
          const SizedBox(height: 8),
          ReviewRatingTiles(
              rating: _rating,
              onSelected: _isSubmitting
                  ? null
                  : (value) => setState(() {
                        _rating = value;
                        _editingRating = false;
                      })),
          if (_rating == null)
            Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Choose your rating to post a review.',
                    style:
                        TextStyle(color: context.colors.medium, fontSize: 12))),
        ],
      ]);

  @override
  Widget
      build(BuildContext context) =>
          LayoutBuilder(builder: (context, constraints) {
            final size = MediaQuery.sizeOf(context);
            final inset = MediaQuery.viewInsetsOf(context)
                .bottom
                .clamp(0.0, double.infinity)
                .toDouble();
            final available = (constraints.maxHeight - inset)
                .clamp(0.0, constraints.maxHeight);
            final height = widget.embedded
                ? available
                : (size.height * .9).clamp(0.0, available);
            final compact = height < 300;
            return Padding(
                padding: EdgeInsets.only(bottom: inset),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  heightFactor: 1,
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: SizedBox(
                          height: height,
                          child: Material(
                            color: context.colors.surface,
                            borderRadius: widget.embedded
                                ? BorderRadius.zero
                                : const BorderRadius.vertical(
                                    top: Radius.circular(24)),
                            clipBehavior: Clip.antiAlias,
                            child: SafeArea(
                                top: false,
                                child: Column(children: [
                                  if (!compact && !widget.embedded) ...[
                                    Container(
                                        margin: const EdgeInsets.only(
                                            top: 12, bottom: 4),
                                        width: 36,
                                        height: 4,
                                        decoration: BoxDecoration(
                                            color: context.colors.medium,
                                            borderRadius:
                                                BorderRadius.circular(4))),
                                    Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12),
                                        child: Row(children: [
                                          const SizedBox(width: 48),
                                          const Expanded(
                                              child: Text('Write your review',
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                      fontSize: 20,
                                                      fontWeight:
                                                          FontWeight.w700))),
                                          IconButton(
                                              tooltip: 'Close review',
                                              onPressed: _isSubmitting
                                                  ? null
                                                  : () => widget.onClose != null
                                                      ? widget.onClose!()
                                                      : Navigator.of(context)
                                                          .pop(),
                                              icon: const Icon(
                                                  Icons.close_rounded)),
                                        ])),
                                  ],
                                  Expanded(
                                      child: LayoutBuilder(
                                          builder:
                                              (context, viewport) =>
                                                  CustomScrollView(
                                                    keyboardDismissBehavior:
                                                        ScrollViewKeyboardDismissBehavior
                                                            .onDrag,
                                                    slivers: [
                                                      SliverPadding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .fromLTRB(24,
                                                                  6, 24, 12),
                                                          sliver:
                                                              SliverFillRemaining(
                                                                  hasScrollBody:
                                                                      false,
                                                                  child: Form(
                                                                      key:
                                                                          _formKey,
                                                                      child: Column(
                                                                          crossAxisAlignment:
                                                                              CrossAxisAlignment.stretch,
                                                                          children: [
                                                                            Expanded(child: _editor()),
                                                                            const SizedBox(height: 16),
                                                                            _reviewOptions(viewport.maxWidth -
                                                                                40),
                                                                            const SizedBox(height: 4),
                                                                            _toggle(
                                                                                title: 'Recommend',
                                                                                icon: Icons.thumb_up_alt_outlined,
                                                                                value: _recommended,
                                                                                onChanged: (value) => setState(() => _recommended = value)),
                                                                            _toggle(
                                                                                title: 'Contains spoilers',
                                                                                icon: Icons.visibility_off_outlined,
                                                                                value: _containsSpoilers,
                                                                                onChanged: (value) => setState(() => _containsSpoilers = value)),
                                                                            const SizedBox(height: 12),
                                                                          ]))))
                                                    ],
                                                  ))),
                                  Container(
                                      padding: EdgeInsets.fromLTRB(
                                          20, compact ? 6 : 10, 20, 4),
                                      decoration: BoxDecoration(
                                          border: Border(
                                              top: BorderSide(
                                                  color: context
                                                      .colors.tabBarBorder))),
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            if (_submitError != null) ...[
                                              ConstrainedBox(
                                                constraints: BoxConstraints(
                                                    maxHeight: (height * .24)
                                                        .clamp(40.0, 100.0)),
                                                child: SingleChildScrollView(
                                                  child: Semantics(
                                                    liveRegion: true,
                                                    child: Text(_submitError!,
                                                        key: const ValueKey(
                                                            'review-submit-error'),
                                                        style: TextStyle(
                                                            color: context
                                                                .colors.danger,
                                                            fontSize: 14,
                                                            height: 1.5)),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                            ],
                                            ElevatedButton.icon(
                                              style: ElevatedButton.styleFrom(
                                                  minimumSize:
                                                      const Size.fromHeight(50),
                                                  backgroundColor:
                                                      FlixieColors.primary,
                                                  foregroundColor: Colors.white,
                                                  shape: RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              15))),
                                              onPressed: _isSubmitting ||
                                                      _rating == null
                                                  ? null
                                                  : _submit,
                                              icon: _isSubmitting
                                                  ? const SizedBox(
                                                      width: 18,
                                                      height: 18,
                                                      child:
                                                          CircularProgressIndicator(
                                                              strokeWidth: 2,
                                                              color:
                                                                  Colors.white))
                                                  : const Icon(
                                                      Icons.send_rounded,
                                                      size: 18),
                                              label: Text(
                                                  _isSubmitting
                                                      ? 'Posting…'
                                                      : 'Post review',
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700)),
                                            ),
                                            if (!compact && inset == 0) ...[
                                              const SizedBox(height: 6),
                                              Text(
                                                  'Shared following your privacy settings.',
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                      color:
                                                          context.colors.medium,
                                                      fontSize: 11)),
                                            ],
                                          ])),
                                ])),
                          ))),
                ));
          });
}
