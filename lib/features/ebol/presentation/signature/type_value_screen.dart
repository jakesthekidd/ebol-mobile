import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/signature_model.dart';

/// Lets the user type a freeform text value (e.g. a PO number, reference, or
/// note) that is placed on the document as a draggable overlay — distinct from
/// a typed *signature* ([TypeSignatureScreen]) which renders in script font.
class TypeValueScreen extends StatefulWidget {
  const TypeValueScreen({
    super.key,
    required this.onValueCreated,
  });

  final void Function(SignatureData value) onValueCreated;

  @override
  State<TypeValueScreen> createState() => _TypeValueScreenState();
}

class _TypeValueScreenState extends State<TypeValueScreen> {
  final _controller = TextEditingController();
  final _uuid = const Uuid();

  static const _darkSurface = Color(0xFF3D3D3D);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final value = _controller.text.trim();
    if (value.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a value'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final data = SignatureData(
      id: _uuid.v4(),
      type: SignatureType.typedValue,
      typedValue: value,
      createdAt: DateTime.now(),
    );

    Navigator.pop(context);
    widget.onValueCreated(data);
  }

  @override
  Widget build(BuildContext context) {
    final hasText = _controller.text.isNotEmpty;

    return Scaffold(
      backgroundColor: _darkSurface,
      appBar: AppBar(
        backgroundColor: _darkSurface,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.chevron_left, color: Colors.white),
        ),
        title: const Text(
          'Type a Value',
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text(
              'Done',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Enter any value to place on the document — e.g. a PO number, reference code, or note.',
              style: TextStyle(
                color: Colors.white54,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              autofocus: true,
              cursorColor: Colors.white,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: 'Enter value',
                hintStyle: const TextStyle(
                  color: Color(0xFF888888),
                  fontSize: 16,
                ),
                filled: true,
                fillColor: const Color(0xFF2D2D2D),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Color(0xFF5D5D5D)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Color(0xFF5D5D5D)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide:
                      const BorderSide(color: AppColors.primary, width: 2),
                ),
                contentPadding: const EdgeInsets.all(16),
                suffixIcon: hasText
                    ? IconButton(
                        onPressed: () {
                          _controller.clear();
                          setState(() {});
                        },
                        icon:
                            const Icon(Icons.cancel, color: Colors.white54),
                      )
                    : null,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 24),
            const Text(
              'Preview',
              style: TextStyle(
                color: Colors.white60,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              height: 72,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderLight),
              ),
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                hasText ? _controller.text : 'Your value will appear here',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.3,
                  color: hasText ? Colors.black87 : Colors.black26,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
