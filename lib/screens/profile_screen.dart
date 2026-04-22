import 'package:flutter/material.dart';

import '../models/user_profile.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';

/// Profile: avatar (male/female), first name, phone. Edit form until complete;
/// saved state shows a summary card with **Edit** at the top.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.profileService});

  final ProfileService profileService;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  ProfileGender _gender = ProfileGender.male;
  bool _loading = true;
  bool _editing = true;

  static bool _isCompleteProfile(UserProfile p) {
    return p.firstName.trim().isNotEmpty && p.phone.trim().isNotEmpty;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await widget.profileService.load();
    if (!mounted) return;
    setState(() {
      _firstNameController.text = p.firstName;
      _phoneController.text = p.phone;
      _gender = p.gender;
      _editing = !_isCompleteProfile(p);
      _loading = false;
    });
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    print('Saving user...');
    final profile = UserProfile(
      firstName: _firstNameController.text.trim(),
      phone: _phoneController.text.trim(),
      gender: _gender,
    );

    if (!_isCompleteProfile(profile)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add your name and phone to save your profile.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    try {
      await widget.profileService.save(profile);
      if (!mounted) return;
      setState(() => _editing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile saved to Firebase.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save profile: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _handleEditTap() {
    setState(() => _editing = true);
  }

  IconData _faceIcon() {
    return _gender == ProfileGender.male ? Icons.man : Icons.woman;
  }

  String _genderLabel() {
    return _gender == ProfileGender.male ? 'Male' : 'Female';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  'Profile',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                if (!_editing && _isCompleteProfile(_currentDraft()))
                  TextButton.icon(
                    onPressed: _handleEditTap,
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    label: const Text('Edit'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.softBlue,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            if (_editing) _buildEditBody() else _buildSummaryBody(),
          ],
        ),
      ),
    );
  }

  UserProfile _currentDraft() {
    return UserProfile(
      firstName: _firstNameController.text,
      phone: _phoneController.text,
      gender: _gender,
    );
  }

  Widget _buildSummaryBody() {
    final name = _firstNameController.text.trim();
    final phone = _phoneController.text.trim();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: cardShadow(),
        border: Border.all(color: AppColors.searchBorder),
      ),
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
      child: Column(
        children: [
          CircleAvatar(
            radius: 52,
            backgroundColor: AppColors.softBlue.withValues(alpha: 0.2),
            child: CircleAvatar(
              radius: 44,
              backgroundColor: AppColors.navy,
              child: Icon(
                _faceIcon(),
                size: 56,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.phone_outlined, size: 18, color: AppColors.textMuted),
              const SizedBox(width: 8),
              Text(
                phone,
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Chip(
            avatar: Icon(_faceIcon(), size: 18, color: AppColors.navy),
            label: Text(_genderLabel()),
            backgroundColor: AppColors.pastelPink.withValues(alpha: 0.35),
            side: BorderSide.none,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: CircleAvatar(
            radius: 56,
            backgroundColor: AppColors.softBlue.withValues(alpha: 0.25),
            child: CircleAvatar(
              radius: 48,
              backgroundColor: AppColors.navy,
              child: Icon(
                _faceIcon(),
                size: 64,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SegmentedButton<ProfileGender>(
          segments: const [
            ButtonSegment(
              value: ProfileGender.male,
              label: Text('Male'),
              icon: Icon(Icons.man_outlined),
            ),
            ButtonSegment(
              value: ProfileGender.female,
              label: Text('Female'),
              icon: Icon(Icons.woman_outlined),
            ),
          ],
          selected: {_gender},
          onSelectionChanged: (s) {
            setState(() => _gender = s.first);
          },
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _firstNameController,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.words,
          decoration: _fieldDecoration('First name'),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          decoration: _fieldDecoration('Phone number'),
        ),
        const SizedBox(height: 28),
        FilledButton(
          onPressed: _handleSave,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            backgroundColor: AppColors.softBlue,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          child: const Text(
            'Save profile',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  InputDecoration _fieldDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.searchBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.searchBorder),
      ),
    );
  }
}
