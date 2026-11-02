import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Policy'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Privacy Policy',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Last updated: December 2024',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 24),
            _buildSection(
              'Introduction',
              'ProfZone is committed to protecting your privacy. This Privacy Policy explains how we collect, use, and safeguard your information.',
            ),
            _buildSection(
              'Information We Collect',
              'We collect information that you provide directly to us, including:\n\n'
                  '• Name and email address\n'
                  '• Phone number\n'
                  '• Profile information\n'
                  '• Attendance records\n'
                  '• Payment information\n'
                  '• Homework submissions',
            ),
            _buildSection(
              'How We Use Your Information',
              'We use the information we collect to:\n\n'
                  '• Provide and maintain our services\n'
                  '• Send notifications and updates\n'
                  '• Generate reports and analytics\n'
                  '• Improve our platform\n'
                  '• Ensure security',
            ),
            _buildSection(
              'Data Security',
              'We implement appropriate security measures to protect your personal information. All data is encrypted and stored securely using Firebase services.',
            ),
            _buildSection(
              'Your Rights',
              'You have the right to:\n\n'
                  '• Access your personal data\n'
                  '• Correct inaccurate data\n'
                  '• Request deletion of your data\n'
                  '• Object to data processing\n'
                  '• Export your data',
            ),
            _buildSection(
              'Third-Party Services',
              'We use third-party services including Firebase for authentication, storage, and analytics. These services have their own privacy policies.',
            ),
            _buildSection(
              'Changes to Privacy Policy',
              'We may update this Privacy Policy from time to time. We will notify you of any changes by posting the new policy on this page.',
            ),
            _buildSection(
              'Contact Us',
              'If you have any questions about this Privacy Policy, please contact us at:\n\n'
                  'Email: privacy@profzone.app\n'
                  'Phone: +20 123 456 7890',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          content,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[800],
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

