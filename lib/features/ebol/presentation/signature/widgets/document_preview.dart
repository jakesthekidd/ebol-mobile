import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';

class DocumentPreview extends StatelessWidget {
  const DocumentPreview({
    super.key,
    required this.pageNumber,
    required this.totalPages,
  });

  final int pageNumber;
  final int totalPages;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: _BolDocumentPlaceholder(pageNumber: pageNumber),
      ),
    );
  }
}

class _BolDocumentPlaceholder extends StatelessWidget {
  const _BolDocumentPlaceholder({required this.pageNumber});

  final int pageNumber;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFFAFAFA),
      child: Column(
        children: [
          const SizedBox(height: 24),
          const Text(
            'BILL OF LADING',
            style: TextStyle(
              color: Color(0xFF333333),
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Page $pageNumber',
            style: const TextStyle(
              color: Color(0xFF666666),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  const _PlaceholderSection(title: 'SHIPPER'),
                  const SizedBox(height: 12),
                  const _PlaceholderSection(title: 'CONSIGNEE'),
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 8),
                  const _PlaceholderLine(width: 0.9),
                  const SizedBox(height: 6),
                  const _PlaceholderLine(width: 0.7),
                  const SizedBox(height: 6),
                  const _PlaceholderLine(width: 0.8),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Driver Signature',
                              style: TextStyle(
                                fontSize: 9,
                                color: Color(0xFF999999),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              height: 32,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: const Color(0xFFCCCCCC),
                                  style: BorderStyle.solid,
                                ),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Date',
                              style: TextStyle(
                                fontSize: 9,
                                color: Color(0xFF999999),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              height: 32,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: const Color(0xFFCCCCCC),
                                  style: BorderStyle.solid,
                                ),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceholderSection extends StatelessWidget {
  const _PlaceholderSection({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: Color(0xFF666666),
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 6),
        const _PlaceholderLine(width: 0.8),
        const SizedBox(height: 4),
        const _PlaceholderLine(width: 0.6),
      ],
    );
  }
}

class _PlaceholderLine extends StatelessWidget {
  const _PlaceholderLine({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: width,
      child: Container(
        height: 10,
        decoration: BoxDecoration(
          color: const Color(0xFFE8E8E8),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}
