import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// "A new version is ready": offers to restart into the update that Google
/// Play has downloaded. Stands in the room above the abacus, because a
/// snack bar at the bottom would cover the wires of ones and tens.
class UpdateCard extends StatelessWidget {
  const UpdateCard({super.key, required this.onRestart, required this.onClose});

  final VoidCallback onRestart;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Card(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 4),
        color: const Color(0xFF402A1A),
        child: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    t.updateReady,
                    style: const TextStyle(color: Color(0xFFF6EEE0)),
                  ),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFFFC27A),
                ),
                onPressed: onRestart,
                child: Text(t.updateRestart),
              ),
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                color: const Color(0xFFF6EEE0),
                icon: const Icon(Icons.close),
                onPressed: onClose,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
