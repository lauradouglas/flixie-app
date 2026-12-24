import 'package:flixie_app/features/flixie_picks/presentation/widgets/pick_collection_signup_context.dart';
import 'package:flixie_app/l10n/localization.dart';
import '../../models/signup_country.dart';
import '../widgets/signup_country_field.dart';
import '../widgets/signup_sharing_choice.dart';
import 'package:flixie_app/features/guest/presentation/widgets/bookmark_signup_context.dart';
import 'package:flixie_app/features/movies/presentation/widgets/watch_invite_signup_context.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/settings/data/reference_data_service.dart';
import 'package:flixie_app/core/legal/terms_agreement_field.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:flixie_app/models/country.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/auth/referral_attribution_store.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/app_logger.dart';
import 'package:flixie_app/core/widgets/flixie_wordmark.dart';
import 'package:flixie_app/features/authentication/presentation/pages/auth_ui.dart';
import 'social_auth_buttons.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';

String? validateSignupName(String? value, String label) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return 'Enter your $label';
  if (name.length > 100) return 'Use 100 characters or fewer';
  return null;
}

class SignupScreen extends StatefulWidget {
  const SignupScreen({
    super.key,
    this.referralCode,
    required this.referralStore,
    this.entryPoint,
  });

  final String? entryPoint;
  final String? referralCode;
  final ReferralAttributionStore referralStore;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  static const _usernameDebounceDuration = Duration(milliseconds: 350);

  final _formKey = GlobalKey<FormState>();
  bool _termsAccepted = false;
  bool _communitySharing = true;
  List<Country>? _countries;
  Country? _country;

  final _displayNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _referralCodeController = TextEditingController();

  Timer? _usernameDebounce;
  Timer? _referralDebounce;
  bool _checkingUsername = false;
  bool? _usernameAvailable;
  String? _usernameCheckError;
  late final Map<String, Object> _attribution;
  late final AnalyticsController _analytics;
  bool _signupViewLogged = false;
  bool _signupStartedLogged = false;
  bool _signupCompletedLogged = false;
  bool _checkingReferral = false;
  String? _resolvedReferralCode;
  bool? _referralCodeValid;
  String? _referrerUsername;
  String? _referralError;

  @override
  void initState() {
    super.initState();
    unawaited(_loadCountries());
    final analytics = context.read<AnalyticsController>();
    _analytics = analytics;
    analytics.addListener(_recordSignupView);
    _attribution = analytics.signupAttribution(
      entryPoint: widget.entryPoint ??
          (widget.referralCode != null ? 'referral_link' : 'unknown'),
      action: GuestAccess.action,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _recordSignupView();
    });
    final auth = context.read<AuthProvider>();
    if (auth.needsSocialProfile) {
      _displayNameController.text = auth.firebaseUser?.displayName ?? '';
    }
    final referralCode = widget.referralCode?.trim();
    if (referralCode != null && referralCode.isNotEmpty) {
      _referralCodeController.text = referralCode.toUpperCase();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _checkReferralCode();
        }
      });
    }
  }

  Future<void> _loadCountries() async {
    if (_countries != null) setState(() => _countries = null);
    try {
      final countries = await ReferenceDataService.getCountries();
      if (!mounted) return;
      setState(() {
        _countries = countries;
        _country = signupCountry(countries,
            deviceRegion:
                WidgetsBinding.instance.platformDispatcher.locale.countryCode);
      });
    } catch (_) {
      // The catalogue can be retried without blocking account creation.
      if (mounted) setState(() => _countries = const []);
    }
  }

  Future<void> _chooseCountry() async {
    final countries = _countries;
    if (countries == null) return;
    if (countries.isEmpty) return _loadCountries();
    final selected =
        await showSignupCountryPicker(context, countries, _country);
    if (mounted && selected != null) setState(() => _country = selected);
  }

  void _recordSignupView() {
    if (!mounted || _signupViewLogged || !_analytics.isEnabled) return;
    _signupViewLogged = true;
    unawaited(_analytics.signupViewed(_attribution));
  }

  @override
  void dispose() {
    _analytics.removeListener(_recordSignupView);
    _usernameDebounce?.cancel();
    _referralDebounce?.cancel();
    _displayNameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _referralCodeController.dispose();
    super.dispose();
  }

  Future<void> _checkUsernameAvailability() async {
    final username = _usernameController.text.trim();
    if (username.length < 3) {
      if (mounted) {
        setState(() {
          _checkingUsername = false;
          _usernameAvailable = null;
          _usernameCheckError = null;
        });
      }
      return;
    }

    setState(() {
      _checkingUsername = true;
      _usernameAvailable = null;
      _usernameCheckError = null;
    });

    try {
      final exists = await UserService.usernameExists(username);
      if (!mounted) return;
      setState(() {
        _checkingUsername = false;
        _usernameAvailable = !exists;
        _usernameCheckError = null;
      });
    } catch (error) {
      logger.e('Username check failed: $error');
      if (!mounted) return;
      setState(() {
        _checkingUsername = false;
        _usernameAvailable = null;
        _usernameCheckError =
            'Unable to check usernames right now. Please try again.';
      });
    }
  }

  void _onUsernameChanged(String _) {
    _usernameDebounce?.cancel();
    setState(() {
      _usernameAvailable = null;
      _usernameCheckError = null;
    });
    _usernameDebounce = Timer(_usernameDebounceDuration, () {
      _checkUsernameAvailability();
    });
  }

  void _onReferralCodeChanged(String _) {
    _referralDebounce?.cancel();
    setState(() {
      _checkingReferral = false;
      _referralCodeValid = null;
      _resolvedReferralCode = null;
      _referrerUsername = null;
      _referralError = null;
    });
    final code = _referralCodeController.text.trim();
    if (code.isEmpty) return;
    _referralDebounce = Timer(
      _usernameDebounceDuration,
      _checkReferralCode,
    );
  }

  Future<void> _checkReferralCode() async {
    final code = _referralCodeController.text.trim();
    if (code.isEmpty) {
      if (mounted) {
        setState(() {
          _checkingReferral = false;
          _referralCodeValid = null;
          _resolvedReferralCode = null;
          _referrerUsername = null;
          _referralError = null;
        });
      }
      return;
    }
    setState(() {
      _checkingReferral = true;
      _referralCodeValid = null;
      _resolvedReferralCode = null;
      _referrerUsername = null;
      _referralError = null;
    });
    try {
      final referral = await UserService.resolveReferral(code);
      if (!mounted ||
          code.toUpperCase() !=
              _referralCodeController.text.trim().toUpperCase()) {
        return;
      }
      setState(() {
        _checkingReferral = false;
        _referralCodeValid = true;
        _referrerUsername = referral.username;
        _resolvedReferralCode = referral.code;
      });
    } on ApiException catch (error) {
      if (!mounted || code != _referralCodeController.text.trim()) return;
      setState(() {
        _checkingReferral = false;
        _referralCodeValid = false;
        _referralError = error.statusCode == 404
            ? 'We couldn’t find that code or username.'
            : 'Couldn’t check your friend right now. Please try again.';
      });
    } catch (_) {
      if (!mounted || code != _referralCodeController.text.trim()) return;
      setState(() {
        _checkingReferral = false;
        _referralCodeValid = false;
        _referralError =
            'Couldn’t check your friend right now. Please try again.';
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    // Never submit a default that appeared after Continue was pressed.
    final country = _country;
    final auth = context.read<AuthProvider>();
    final analytics = context.read<AnalyticsController>();

    // Always revalidate immediately before creating the Firebase account.
    // The earlier debounced result is only UI feedback and may be stale.
    await _checkUsernameAvailability();
    if (!mounted) return;
    if (_usernameAvailable != true) {
      ScaffoldMessenger.of(context).showFlixieToast(
        FlixieToast(
          type: FlixieToastType.error,
          content: Text(
              _usernameCheckError ?? 'Please choose an available username.'),
          backgroundColor: context.colors.danger,
        ),
      );
      return;
    }

    if (_referralCodeController.text.trim().isNotEmpty) {
      await _checkReferralCode();
      if (!mounted) return;
      if (_referralCodeValid != true) {
        ScaffoldMessenger.of(context).showFlixieToast(
          FlixieToast(
            type: FlixieToastType.error,
            content: Text(
              _referralError ?? 'Enter a valid referral code.',
            ),
            backgroundColor: context.colors.danger,
          ),
        );
        return;
      }
      try {
        await widget.referralStore.save(_resolvedReferralCode!);
      } catch (_) {
        // The validated code still travels to the backend in this submission.
      }
    }

    if (!mounted) return;
    if (!_signupStartedLogged) {
      _signupStartedLogged = true;
      unawaited(analytics.signupStarted(_attribution));
    }
    final success = await auth.beginAvatarSignUp(
      termsAccepted: _termsAccepted,
      communitySharing: _communitySharing,
      countryId: country?.id,
      email: _emailController.text.trim(),
      password: _passwordController.text,
      firstName: _displayNameController.text.trim(),
      lastName: '',
      username: _usernameController.text.trim(),
      referralCode: _resolvedReferralCode,
    );

    if (!mounted) return;
    if (success) {
      // Creation can return just the ID. Make the confirmed region available
      // to the first title opened before the full profile is refreshed.
      final user = auth.dbUser;
      if (country != null &&
          user != null &&
          user.countryId == country.id &&
          user.country == null) {
        auth.updateCachedUser(user.copyWith(country: country.toJson()));
      }
      TextInput.finishAutofillContext(shouldSave: true);
      await _completeSignup();
      return;
    }
    if (auth.errorCode == 'USERNAME_NOT_AVAILABLE' ||
        auth.errorCode == 'VALIDATION_ERROR') {
      setState(() => _usernameCheckError = auth.errorMessage);
    }
    ScaffoldMessenger.of(context).showFlixieToast(
      FlixieToast(
        type: FlixieToastType.error,
        content: Text(auth.errorMessage ?? 'Sign up failed.'),
        backgroundColor: context.colors.danger,
      ),
    );
  }

  Future<void> _leaveSignup() async {
    final auth = context.read<AuthProvider>();
    if (auth.isLoading) return;
    if (auth.needsSocialProfile) await auth.signOut();
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/auth/login');
    }
  }

  void _socialSignedIn() {
    final auth = context.read<AuthProvider>();
    if (auth.isAuthenticated) {
      context.go('/');
    } else {
      setState(() {
        if (_displayNameController.text.isEmpty) {
          _displayNameController.text = auth.firebaseUser?.displayName ?? '';
        }
      });
    }
  }

  Future<void> _completeSignup() async {
    final auth = context.read<AuthProvider>();
    final analytics = context.read<AnalyticsController>();
    final success = await auth.completeSignupWithDefaultAvatar();
    if (success && !_signupCompletedLogged) {
      _signupCompletedLogged = true;
      await analytics.signupCompleted(_attribution);
      if (_referralCodeController.text.trim().isNotEmpty) {
        await analytics.sharedLinkSignup(shareType: 'profile');
        await analytics.friendInviteConverted(
          inviteMethod: 'referral_link',
          source: 'shared_link',
        );
        await analytics.friendConnected(source: 'shared_link');
        try {
          await widget.referralStore.clear();
        } catch (_) {
          // Account creation succeeded; local cleanup cannot undo it.
        }
      }
    }
    if (!mounted || success) return;
    ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
      type: FlixieToastType.error,
      content: Text(
          auth.errorMessage ?? 'Unable to finish signup. Please try again.'),
      backgroundColor: context.colors.danger,
    ));
  }

  Widget? _buildUsernameSuffix() {
    if (_checkingUsername) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    if (_usernameAvailable == true) {
      return Icon(Icons.check_circle, color: context.colors.success);
    }
    if (_usernameAvailable == false) {
      return Icon(Icons.cancel, color: context.colors.danger);
    }
    return null;
  }

  Widget? _buildEmailSuffix() {
    final value = _emailController.text.trim();
    if (value.isEmpty) return null;
    return Icon(
      isValidEmailFormat(value) ? Icons.check_circle : Icons.error_outline,
      color: isValidEmailFormat(value)
          ? context.colors.success
          : context.colors.danger,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isLoading = context.select<AuthProvider, bool>((p) => p.isLoading);

    final socialProfile = context.watch<AuthProvider>().needsSocialProfile;
    return AuthScaffold(
      cinema: true,
      topLabel: 'Create your account',
      title: Text.rich(
        TextSpan(
          style: textTheme.displaySmall?.copyWith(
            color: context.colors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
          children: [
            const TextSpan(text: 'Join '),
            flixieWordmarkSpan(
              foregroundColor: context.colors.textPrimary,
              fontSize: textTheme.displaySmall?.fontSize ?? 36,
            ),
          ],
        ),
        textAlign: TextAlign.center,
      ),
      subtitle: context.l10n.yourNextFavouriteYourKindOfPeople,
      onBack: _leaveSignup,
      cardPadding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
      cardChild: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const BookmarkSignupContext(),
              const PickCollectionSignupContext(),
              const WatchInviteSignupContext(),
              if (!socialProfile) ...[
                SocialAuthButtons(onSignedIn: _socialSignedIn),
                const SizedBox(height: 20),
                const Text('Or create an account with email',
                    textAlign: TextAlign.center),
                const SizedBox(height: 20),
              ] else ...[
                const Text('Finish your Flixie profile',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(context.read<AuthProvider>().firebaseUser?.email ??
                    'Email unavailable'),
                const SizedBox(height: 20),
              ],
              AppTextField(
                controller: _displayNameController,
                label: 'Display name',
                validator: (value) => validateSignupName(value, 'display name'),
                prefixIcon: Icons.person_outline_rounded,
                keyboardType: TextInputType.name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.nickname],
              ),
              const SizedBox(height: 14),
              const Text(
                'What should we call you? Your display name is public. '
                'Use a first name, nickname or full name.',
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _usernameController,
                label: 'Username',
                keyboardType: TextInputType.emailAddress,
                prefixIcon: Icons.alternate_email_rounded,
                textInputAction: TextInputAction.next,
                onChanged: _onUsernameChanged,
                suffixIcon: _buildUsernameSuffix(),
                validator: (value) {
                  final raw = value?.trim() ?? '';
                  if (raw.isEmpty) return 'Please enter a username.';
                  if (raw.length < 3) {
                    return 'Username must be at least 3 characters.';
                  }
                  if (_usernameAvailable == false) {
                    return 'This username is already taken.';
                  }
                  return null;
                },
              ),
              if (_usernameCheckError != null) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _usernameCheckError!,
                    style: TextStyle(
                      color: context.colors.danger,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              if (!socialProfile)
                AppTextField(
                  controller: _emailController,
                  label: 'Email Address',
                  prefixIcon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [
                    AutofillHints.username,
                    AutofillHints.email,
                  ],
                  onChanged: (_) => setState(() {}),
                  suffixIcon: _buildEmailSuffix(),
                  validator: (value) {
                    final raw = value?.trim() ?? '';
                    if (raw.isEmpty) return 'Please enter your email.';
                    if (!isValidEmailFormat(raw)) {
                      return 'Please enter a valid email.';
                    }
                    return null;
                  },
                ),
              const SizedBox(height: 14),
              ExpansionTile(
                key: const ValueKey('signup-referral-toggle'),
                initiallyExpanded:
                    widget.referralCode?.trim().isNotEmpty ?? false,
                maintainState: true,
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 12),
                title: const Text('Referred by a friend?'),
                subtitle: const Text('Optional'),
                children: [
                  AppTextField(
                    controller: _referralCodeController,
                    label: 'Referral code or username',
                    prefixIcon: Icons.people_alt_outlined,
                    textCapitalization: TextCapitalization.none,
                    textInputAction: TextInputAction.next,
                    onChanged: _onReferralCodeChanged,
                    suffixIcon: _checkingReferral
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : _referralCodeValid == true
                            ? Icon(
                                Icons.check_circle,
                                color: context.colors.success,
                              )
                            : _referralCodeValid == false
                                ? Icon(
                                    Icons.cancel,
                                    color: context.colors.danger,
                                  )
                                : null,
                    validator: (value) {
                      final code = value?.trim() ?? '';
                      if (code.isNotEmpty &&
                          (code.length < 3 || code.length > 33)) {
                        return 'Enter your friend’s referral code or username.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _referrerUsername != null
                        ? '@$_referrerUsername referred you'
                        : _referralError ??
                            'Enter a referral code or your friend’s @username.',
                    style: TextStyle(
                      color: _referrerUsername != null
                          ? context.colors.success
                          : _referralError != null
                              ? context.colors.danger
                              : context.colors.medium,
                      fontSize: 12,
                      height: 1.35,
                      fontWeight: _referrerUsername != null
                          ? FontWeight.w700
                          : FontWeight.normal,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (!socialProfile) ...[
                PasswordField(
                  controller: _passwordController,
                  label: 'Password',
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  onChanged: (_) => setState(() {}),
                  validator: validateFirebasePassword,
                ),
                const SizedBox(height: 10),
                if (_passwordController.text.isNotEmpty)
                  PasswordStrengthBar(password: _passwordController.text),
                const SizedBox(height: 14),
                PasswordField(
                  controller: _confirmPasswordController,
                  label: 'Confirm Password',
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.newPassword],
                  onFieldSubmitted: (_) => _submit(),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please confirm your password.';
                    }
                    if (value != _passwordController.text) {
                      return 'Passwords do not match.';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 22),
              Text('Which country do you watch in?',
                  style: textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                  'We’ll show you where to stream, rent or buy films and shows. You can change this later.',
                  style: textTheme.bodyMedium),
              const SizedBox(height: 12),
              SignupCountryField(
                  country: _country,
                  loading: _countries == null,
                  retry: _countries?.isEmpty == true,
                  onPressed: isLoading ? null : _chooseCountry,
                  onClear:
                      isLoading ? null : () => setState(() => _country = null)),
              const SizedBox(height: 16),
              SignupSharingChoice(
                  value: _communitySharing,
                  onChanged: isLoading
                      ? null
                      : (value) => setState(() => _communitySharing = value)),
              const SizedBox(height: 16),
              TermsAgreementField(onChanged: (value) => _termsAccepted = value),
              const SizedBox(height: 16),
              if (!context.read<AuthProvider>().needsSocialProfile)
                TextButton(
                    onPressed: () {
                      GuestAccess.clear();
                      context.go('/');
                    },
                    child: const Text('Keep exploring')),
              PrimaryButton(
                label: 'Continue',
                isLoading: isLoading,
                onPressed: isLoading ? null : _submit,
              ),
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Already have an account?',
                    style: textTheme.bodyMedium
                        ?.copyWith(color: context.colors.light),
                  ),
                  TextButton(
                    onPressed: isLoading
                        ? null
                        : () => context.pushReplacement('/auth/login'),
                    style: TextButton.styleFrom(
                      foregroundColor: context.colors.primaryTint,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text(
                      'Sign In',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Country picker field (tappable, mimics AppTextField style)
// ---------------------------------------------------------------------------

Future<Country?> showSignupCountryPicker(
        BuildContext context, List<Country> countries, Country? selected) =>
    showModalBottomSheet<Country>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        builder: (_) =>
            SignupCountryPickerSheet(countries: countries, selected: selected));

class SignupCountryPickerSheet extends StatefulWidget {
  const SignupCountryPickerSheet(
      {super.key, required this.countries, this.selected});

  final List<Country> countries;
  final Country? selected;

  @override
  State<SignupCountryPickerSheet> createState() => _CountryPickerSheetState();
}

class _CountryPickerSheetState extends State<SignupCountryPickerSheet> {
  final _searchController = TextEditingController();
  late List<Country> _countries;
  bool _loadingCountries = false;

  @override
  void initState() {
    super.initState();
    _countries = widget.countries;
    if (_countries.isEmpty) _reloadCountries();
  }

  Future<void> _reloadCountries() async {
    setState(() => _loadingCountries = true);
    try {
      final countries = await ReferenceDataService.getCountries();
      if (!mounted) return;
      setState(() => _countries = countries);
    } catch (error) {
      apiLogger.e('Unable to load countries: $error');
    } finally {
      if (mounted) setState(() => _loadingCountries = false);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? _countries
        : _countries
            .where((country) =>
                country.name.toLowerCase().contains(query) ||
                country.nativeName.toLowerCase().contains(query) ||
                country.abbreviation.toLowerCase() == query)
            .toList();
    final bottom = MediaQuery.viewInsetsOf(context)
        .bottom
        .clamp(0.0, double.infinity)
        .toDouble();
    return Container(
      height: MediaQuery.sizeOf(context).height * (bottom > 0 ? 1 : 0.78),
      clipBehavior: Clip.antiAlias,
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottom),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(
          color: context.colors.tabBarBorder.withValues(alpha: 0.85),
        ),
      ),
      child: SafeArea(
        top: false,
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: context.colors.medium,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Select Country',
                    style: TextStyle(
                      color: context.colors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    autofocus: true,
                    style: TextStyle(color: context.colors.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Search countries...',
                      hintStyle: TextStyle(color: context.colors.medium),
                      prefixIcon:
                          Icon(Icons.search, color: context.colors.medium),
                      filled: true,
                      fillColor: context.colors.surfaceElevated,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: context.colors.tabBarBorder
                              .withValues(alpha: 0.85),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: context.colors.tabBarBorder
                              .withValues(alpha: 0.85),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: FlixieColors.primary,
                          width: 1.6,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ])),
            if (_loadingCountries)
              const SliverToBoxAdapter(
                  child: Center(child: CircularProgressIndicator()))
            else if (filtered.isEmpty)
              const SliverToBoxAdapter(child: Text('No matching countries.'))
            else
              SliverList.builder(
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final country = filtered[index];
                  final isSelected = country.id == widget.selected?.id;
                  return Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      tileColor: Colors.transparent,
                      title: Text(
                        country.name,
                        style: TextStyle(
                          color: isSelected
                              ? context.colors.primaryText
                              : context.colors.textPrimary,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.normal,
                        ),
                      ),
                      trailing: isSelected
                          ? Icon(Icons.check_rounded,
                              color: context.colors.primaryText)
                          : null,
                      onTap: () => Navigator.of(context).pop(country),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
