import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../domain/signature_model.dart';
import 'signature_renderer.dart';

class SignatureThumbnail extends StatelessWidget {
  const SignatureThumbnail({
    super.key,
    required this.signature,
    required this.onTap,
  });

  final SignatureData signature;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 80,
        height: 56,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: SignatureRenderer(signature: signature),
          ),
        ),
      ),
    );
  }
}
