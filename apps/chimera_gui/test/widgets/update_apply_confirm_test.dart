import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/confirmation_pages.dart';
import '../support/confirmation_pins.dart';

/// The update page's confirmation, pinned as it was before the redesign
/// (plan Task 8, Step 1), in the test engine's own font. The narrowest
/// window is pinned in `confirmations_narrow_test.dart`, in the
/// application's fonts.
void main() {
  final page = UpdateConfirmationPage();

  pinConfirmation(
    name: 'update apply',
    pump: page.pump,
    opener: const Key('update-apply-action'),
    cancel: const Key('update-apply-cancel'),
    confirm: const Key('update-apply-confirm'),
    cancelText: 'Cancel',
    confirmText: 'Download and install',
    texts: {
      'Install Chimera 2.0.0?': 1,
      'Chimera will download the installer package, verify SHA-256': 1,
      // The page's button and the confirming button.
      'Download and install': 2,
    },
    nothingDone: () => expect(page.applied, 0),
  );
}
