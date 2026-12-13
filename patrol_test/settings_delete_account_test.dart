import 'package:patrol/patrol.dart';

import '../test/features/settings/delete_account_navigation_test.dart'
    show exerciseAccountDeletion;

void main() {
  for (final delayed in [false, true]) {
    patrolTest(
        'account deletion opens guest Home without Back (delayed auth: $delayed)',
        ($) => exerciseAccountDeletion($.tester, delayedAuthEvent: delayed));
  }
  patrolTest('deletion from Terms opens guest Home',
      ($) => exerciseAccountDeletion($.tester, fromTerms: true));
  patrolTest(
      'a stale Terms route after deletion opens guest Home',
      ($) => exerciseAccountDeletion($.tester,
          fromTerms: true, revisitTermsAfterSignOut: true));
  patrolTest('failed deletion keeps Settings and shows an error',
      ($) => exerciseAccountDeletion($.tester, fails: true));
  patrolTest('late deletion completion preserves an opened signup link',
      ($) => exerciseAccountDeletion($.tester, openSignupWhileDeleting: true));
}
