import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/signature_model.dart';

/// Bottom-sheet menu that lets the user choose HOW to create a signature.
///
/// Navigation is intentionally NOT performed here.  Instead the drawer calls
/// [onDrawTapped], [onTypeSignatureTapped], or [onTypeValueTapped] so that the
/// parent screen (which owns a stable [BuildContext]) can handle the push.
/// This avoids the silent-push-failure that occurs when we try to push from
/// the bottom sheet's own context after it has been popped.
class SignatureCreationDrawer extends StatelessWidget {
  const SignatureCreationDrawer({
    super.key,
    required this.onSignatureCreated,
    required this.onDrawTapped,
    required this.onTypeSignatureTapped,
    required this.onTypeValueTapped,
  });

  final void Function(SignatureData signature) onSignatureCreated;
  final VoidCallback onDrawTapped;
  final VoidCallback onTypeSignatureTapped;
  final VoidCallback onTypeValueTapped;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: const BoxDecoration(
                  color: Color(0xFF5D5D5D),
                  borderRadius: BorderRadius.all(Radius.circular(2)),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Add Signature',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            _OptionTile(
              icon: Icons.edit,
              title: 'Create a signature',
              subtitle: 'Draw your signature',
              onTap: () {
                Navigator.pop(context);
                onDrawTapped();
              },
            ),
            const SizedBox(height: 12),
            _OptionTile(
              icon: Icons.keyboard,
              title: 'Type a signature',
              subtitle: 'Type your name in script font',
              onTap: () {
                Navigator.pop(context);
                onTypeSignatureTapped();
              },
            ),
            const SizedBox(height: 12),
            _OptionTile(
              icon: Icons.text_fields_rounded,
              title: 'Type a value',
              subtitle: 'Add a reference, PO number, or note',
              onTap: () {
                Navigator.pop(context);
                onTypeValueTapped();
              },
            ),
            const SizedBox(height: 24),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF4D4D4D),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: AppColors.primary, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.white60,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: Colors.white60,
            ),
          ],
        ),
      ),
    );
  }
}
