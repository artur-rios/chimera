import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/confirmation_pages.dart';
import '../support/confirmation_pins.dart';

/// The clean page's confirmation, pinned as it was before the redesign
/// (plan Task 8, Step 1), in the test engine's own font. The narrowest
/// window is pinned in `confirmations_narrow_test.dart`, in the
/// application's fonts.
void main() {
  final page = CleanConfirmationPage();

  pinConfirmation(
    name: 'dotnet clean',
    pump: page.pump,
    opener: const Key('dotnet-clean-delete'),
    cancel: const Key('dotnet-clean-cancel'),
    confirm: const Key('dotnet-clean-confirm'),
    cancelText: 'Cancel',
    confirmText: 'Delete listed directories',
    texts: {
      // The page's button, the title and the confirming button.
      'Delete listed directories': 3,
      // The page's preview and the confirmation's.
      'Selected scope: /selected/src\n/selected/src/Project/bin': 2,
    },
    nothingDone: () => expect(page.deleted, isEmpty),
  );
}
