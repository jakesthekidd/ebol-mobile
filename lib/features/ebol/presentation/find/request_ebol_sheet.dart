import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

class RequestEbolSheet extends StatefulWidget {
  const RequestEbolSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const RequestEbolSheet(),
    );
  }

  @override
  State<RequestEbolSheet> createState() => _RequestEbolSheetState();
}

class _RequestEbolSheetState extends State<RequestEbolSheet> {
  final _controller = TextEditingController();
  String? _selectedDocType;
  bool _submitted = false;

  static const _docTypes = [
    'Bill of Lading (BOL)',
    'Proof of Delivery (POD)',
    'Invoice',
    'Customs Document',
  ];

  String? get _inputError {
    if (!_submitted) return null;
    final v = _controller.text.trim();
    if (v.isEmpty) return 'Enter an email or phone number';
    return null;
  }

  String? get _docError {
    if (!_submitted) return null;
    if (_selectedDocType == null) return 'Select a document type';
    return null;
  }

  void _submit() {
    setState(() => _submitted = true);
    if (_inputError != null || _docError != null) return;

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Request sent to ${_controller.text.trim()}.',
        ),
        backgroundColor: AppPalette.green500,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        boxShadow: [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 14,
            offset: Offset(0, -4),
          ),
        ],
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Handle + title ──────────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Color(0xFFE2E6EB)),
                ),
              ),
              child: Column(
                children: [
                  Center(
                    child: Container(
                      width: 45,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF7CACD6),
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Request eBOL',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Recipient field ─────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Recipient email or phone number',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF1A1A2E),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _controller,
                    keyboardType: TextInputType.emailAddress,
                    onChanged: (_) {
                      if (_submitted) setState(() {});
                    },
                    decoration: InputDecoration(
                      hintText: 'Email or number',
                      hintStyle: const TextStyle(
                        color: Color(0xFF8D9AAE),
                        fontSize: 16,
                      ),
                      errorText: _inputError,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 14),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(4),
                        borderSide: const BorderSide(
                            color: Color(0xFF8D9AAE), width: 2),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(4),
                        borderSide: BorderSide(
                            color: AppColors.primary, width: 2),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(4),
                        borderSide:
                            const BorderSide(color: Colors.red, width: 2),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(4),
                        borderSide:
                            const BorderSide(color: Colors.red, width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Please enter an email or mobile number to send a document request',
                    style: TextStyle(
                      fontSize: 10,
                      color: Color(0x80000000),
                    ),
                  ),
                ],
              ),
            ),

            // ── Divider ─────────────────────────────────────────────────
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Divider(color: Color(0xFFE2E6EB), height: 1),
            ),

            // ── Document type dropdown ───────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              child: DropdownButtonFormField<String>(
                value: _selectedDocType,
                hint: const Text(
                  'Select document type',
                  style: TextStyle(color: Color(0xFF8D9AAE), fontSize: 16),
                ),
                icon: const Icon(Icons.keyboard_arrow_down,
                    color: Color(0xFF8D9AAE)),
                decoration: InputDecoration(
                  errorText: _docError,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                    borderSide:
                        const BorderSide(color: Color(0xFF8D9AAE), width: 2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                    borderSide:
                        BorderSide(color: AppColors.primary, width: 2),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                    borderSide:
                        const BorderSide(color: Colors.red, width: 2),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                    borderSide:
                        const BorderSide(color: Colors.red, width: 2),
                  ),
                ),
                items: _docTypes
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) => setState(() {
                  _selectedDocType = v;
                }),
              ),
            ),

            // ── Submit button ────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4)),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Submit',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
