import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../section_card.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    this.embedded = false,
  });

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final userDoc = user == null
        ? null
        : FirebaseFirestore.instance.collection('users').doc(user.uid);

    final body = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, embedded ? 20 : 16, 20, 40),
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: userDoc?.snapshots(),
        builder: (context, snapshot) {
          final data = snapshot.data?.data() ?? const <String, dynamic>{};
          final name = user?.displayName?.trim().isNotEmpty == true
              ? user!.displayName!.trim()
              : (data['name'] as String? ?? 'Wardrobe Guest');
          final email = user?.email ?? (data['email'] as String? ?? 'No email');
          final age = data['age']?.toString() ?? 'Not set';
          final photoUrl = user?.photoURL;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 56,
                backgroundColor: const Color(0xFFEDE7FF),
                backgroundImage: photoUrl != null && photoUrl.isNotEmpty
                    ? NetworkImage(photoUrl)
                    : null,
                child: photoUrl == null || photoUrl.isEmpty
                    ? Text(
                        name.characters.first.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primary,
                        ),
                      )
                    : null,
              ),
              const SizedBox(height: 18),
              Text(
                name,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF221A32),
                ),
              ),
              const SizedBox(height: 20),
              SectionCard(
                title: 'Profile',
                child: Column(
                  children: [
                    _SimpleLine(label: 'Email', value: email),
                    _SimpleLine(label: 'Age', value: age),
                    _SimpleLine(
                      label: 'Password',
                      value: user == null ? 'Log in to manage' : 'Tap below to change',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: user == null
                      ? null
                      : () async {
                          await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Password reset email sent.'),
                            ),
                          );
                        },
                  icon: const Icon(Icons.lock_reset_rounded),
                  label: const Text('Change Password'),
                ),
              ),
            ],
          );
        },
      ),
    );

    if (embedded) return body;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: body,
    );
  }
}

class _SimpleLine extends StatelessWidget {
  const _SimpleLine({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.primary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Color(0xFF221A32),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
