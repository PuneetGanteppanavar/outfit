import 'package:flutter/material.dart';

import '../models/wardrobe_item.dart';
import '../theme/app_theme.dart';

/// Asks shirt/pant/shoes + name after the user picks a photo.
class AddClothingDialog extends StatefulWidget {
  const AddClothingDialog({super.key});

  @override
  State<AddClothingDialog> createState() => _AddClothingDialogState();
}

class _AddClothingDialogState extends State<AddClothingDialog> {
  WardrobeSection _section = WardrobeSection.top;
  final TextEditingController _nameController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _handleSave() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please enter a name for this item.');
      return;
    }
    Navigator.of(context).pop<({WardrobeSection section, String name})>(
      (section: _section, name: name),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        'Add clothing',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'What type is this?',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            ...WardrobeSection.values.map(
              (s) => RadioListTile<WardrobeSection>(
                dense: true,
                title: Text(s.uploadLabel),
                value: s,
                groupValue: _section,
                onChanged: (v) {
                  if (v != null) setState(() => _section = v);
                },
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: 'Name (e.g. Blue denim shirt)',
                errorText: _error,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onSubmitted: (_) => _handleSave(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _handleSave,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
