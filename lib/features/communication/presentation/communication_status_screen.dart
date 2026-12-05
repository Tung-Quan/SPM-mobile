import 'package:flutter/material.dart';

import '../../auth/data/auth_session.dart';
import 'chat_screen.dart';
import '../../codepulse/presentation/issue_notifications_screen.dart';

enum CommunicationFeature { notifications, chat }

class CommunicationStatusScreen extends StatelessWidget {
  const CommunicationStatusScreen({
    required this.feature,
    required this.ownerId,
    required this.role,
    super.key,
  });

  final CommunicationFeature feature;
  final String ownerId;
  final UserRole role;

  @override
  Widget build(BuildContext context) => switch (feature) {
    CommunicationFeature.notifications =>
      role == UserRole.lecturer || role == UserRole.admin
          ? const IssueNotificationsScreen()
          : Scaffold(
              appBar: AppBar(title: const Text('Thông báo')),
              body: const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Máy chủ hiện chỉ cung cấp thông báo CodePulse cho giảng viên và quản trị viên.',
                  ),
                ),
              ),
            ),
    CommunicationFeature.chat => ChatScreen(ownerId: ownerId, role: role),
  };
}
