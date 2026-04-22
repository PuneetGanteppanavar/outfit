import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Reads `app_messages/greeting` and shows field [message] at the top of the app.
class FirestoreHelloBanner extends StatelessWidget {
  const FirestoreHelloBanner({super.key});

  static final DocumentReference<Map<String, dynamic>> _docRef =
      FirebaseFirestore.instance.collection('app_messages').doc('greeting');

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) {
      return _buildBanner('hello');
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _docRef.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Material(
            color: Colors.red.shade50,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Firestore: ${snapshot.error}',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return Material(
            color: AppColors.navy.withValues(alpha: 0.06),
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              child: Text(
                'Loading…',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          );
        }

        final data = snapshot.data?.data();
        final value = data?['message'] as String? ?? 'hello';

        return _buildBanner(value);
      },
    );
  }

  Widget _buildBanner(String value) {
    return Material(
      color: AppColors.navy.withValues(alpha: 0.08),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          child: Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
        ),
      ),
    );
  }
}
