import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Terms of Service'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Terms of Service',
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
              'Agreement to Terms',
              'By accessing and using ProfZone, you agree to be bound by these Terms of Service and all applicable laws and regulations.',
            ),
            _buildSection(
              'User Accounts',
              'You are responsible for:\n\n'
                  '• Maintaining the confidentiality of your account\n'
                  '• All activities under your account\n'
                  '• Notifying us of unauthorized use\n'
                  '• Providing accurate information',
            ),
            _buildSection(
              'Acceptable Use',
              'You agree not to:\n\n'
                  '• Use the service for illegal purposes\n'
                  '• Attempt to gain unauthorized access\n'
                  '• Interfere with the service\n'
                  '• Transmit harmful code\n'
                  '• Harass or harm others',
            ),
            _buildSection(
              'Content',
              'You retain ownership of content you submit. By submitting content, you grant us a license to use, modify, and display that content as necessary to provide the service.',
            ),
            _buildSection(
              'Intellectual Property',
              'The service and its original content, features, and functionality are owned by ProfZone and are protected by copyright, trademark, and other laws.',
            ),
            _buildSection(
              'Termination',
              'We may terminate or suspend your account immediately, without prior notice, for conduct that we believe violates these Terms or is harmful to other users.',
            ),
            _buildSection(
              'Limitation of Liability',
              'ProfZone shall not be liable for any indirect, incidental, special, consequential, or punitive damages resulting from your use of the service.',
            ),
            _buildSection(
              'Changes to Terms',
              'We reserve the right to modify these terms at any time. We will notify users of any material changes.',
            ),
            _buildSection(
              'Contact Information',
              'For questions about these Terms, contact us at:\n\n'
                  'Email: legal@profzone.app\n'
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

