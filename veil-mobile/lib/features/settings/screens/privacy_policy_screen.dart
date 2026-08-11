import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  final VoidCallback onBack;
  const PrivacyPolicyScreen({super.key, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VeilColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: onBack,
        ),
        title: Text('Privacy Policy', style: VeilTypography.titleLarge),
        centerTitle: true,
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        children: [
          _buildEffectiveDate(),
          const SizedBox(height: 24),
          ..._sections.asMap().entries.map(
            (e) => _PolicySection(
              section: e.value,
              delay: Duration(milliseconds: 100 + e.key * 60),
            ),
          ),
          const SizedBox(height: 32),
          _buildContactCard(context),
          const SizedBox(height: 60),
        ],
      ),
    );
  }

  Widget _buildEffectiveDate() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VeilColors.purpleFaint,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VeilColors.purple.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.verified_user_outlined, color: VeilColors.purple, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Effective: January 1, 2025', style: VeilTypography.labelMedium.copyWith(color: VeilColors.purpleLight)),
                const SizedBox(height: 4),
                Text(
                  'Veil is designed from the ground up to collect as little data as possible.',
                  style: VeilTypography.bodySmall.copyWith(color: VeilColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildContactCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: VeilColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: VeilColors.surfaceBorder.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Questions?', style: VeilTypography.titleMedium),
          const SizedBox(height: 8),
          Text(
            'If you have any questions about this Privacy Policy, please contact us.',
            style: VeilTypography.bodyMedium.copyWith(color: VeilColors.textSecondary),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () async {
                final uri = Uri.parse(
                  'mailto:support@veil.app?subject=Privacy Policy Question',
                );
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                } else if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Could not open email client.')),
                  );
                }
              },
              icon: const Icon(Icons.mail_outline_rounded, size: 18),
              label: const Text('Contact Us'),
              style: FilledButton.styleFrom(
                backgroundColor: VeilColors.purple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    ).animate(delay: 600.ms).fadeIn().slideY(begin: 0.1, end: 0);
  }
}

class _PolicySection extends StatelessWidget {
  final _Section section;
  final Duration delay;
  const _PolicySection({required this.section, required this.delay});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: VeilColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: VeilColors.surfaceBorder.withValues(alpha: 0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: VeilColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(section.icon, color: VeilColors.purpleLight, size: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(section.title, style: VeilTypography.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              section.body,
              style: VeilTypography.bodyMedium.copyWith(
                color: VeilColors.textSecondary,
                height: 1.6,
              ),
            ),
          ],
        ),
      ).animate(delay: delay).fadeIn(duration: 400.ms).slideY(begin: 0.08, end: 0),
    );
  }
}

class _Section {
  final IconData icon;
  final String title;
  final String body;
  const _Section({required this.icon, required this.title, required this.body});
}

const _sections = <_Section>[
  _Section(
    icon: Icons.block_outlined,
    title: 'What We Do Not Collect',
    body:
        'Veil never reads, stores, or logs your messages. All communication is end-to-end encrypted before leaving your device using AES-256-GCM. Your message content is mathematically inaccessible to us.\n\n'
        'We do not collect your contacts, location, device identifiers, or any behavioural analytics.',
  ),
  _Section(
    icon: Icons.person_outline_rounded,
    title: 'Account Information',
    body:
        'When you register, we collect your email address and a chosen username. This information is required solely to authenticate you and allow friends to find you by username.\n\n'
        'Your email is never sold, rented, or shared with third parties for marketing purposes.',
  ),
  _Section(
    icon: Icons.cloud_off_rounded,
    title: 'Zero Server Message Storage',
    body:
        'Messages are never written to our servers. Online mode uses a relay to forward encrypted packets in real-time; once delivered (or after a short TTL), packets are discarded.\n\n'
        'There is nothing to subpoena, compel, or leak.',
  ),
  _Section(
    icon: Icons.key_outlined,
    title: 'Cryptographic Keys',
    body:
        'Your Ed25519 signing key pair and AES session keys are generated on-device and stored exclusively in your device\'s secure enclave (via flutter_secure_storage). Private keys never leave your device.\n\n'
        'We hold no copies of any cryptographic material.',
  ),

  _Section(
    icon: Icons.notifications_outlined,
    title: 'Push Notifications',
    body:
        'If you enable push notifications, your device\'s push token is stored server-side solely to route delivery notifications. Notification payloads contain no message content — only a signal that a new encrypted message is waiting.',
  ),
  _Section(
    icon: Icons.business_outlined,
    title: 'Third-Party Services',
    body:
        'Veil uses the following sub-processors:\n\n'
        '• Supabase — authentication and account management (GDPR-compliant)\n'
        '• Firebase — crash reporting (Crashlytics) and push notifications (FCM). Crash reports contain device model, OS version, and stack traces. They never include message content.\n\n'
        'These services operate under their own privacy policies, which we recommend you review.',
  ),
  _Section(
    icon: Icons.delete_outline_rounded,
    title: 'Data Retention & Deletion',
    body:
        'You may delete your account at any time from the Settings screen. Upon deletion, your email, username, and push token are permanently removed from our databases within 30 days.\n\n'
        'Because we do not store messages, there is no message data to delete.',
  ),
  _Section(
    icon: Icons.child_care_outlined,
    title: "Children's Privacy",
    body:
        'Veil is not directed at children under the age of 13. We do not knowingly collect personal information from children. If you believe a child has provided us with personal information, please contact us and we will delete it promptly.',
  ),
  _Section(
    icon: Icons.update_rounded,
    title: 'Changes to This Policy',
    body:
        'We may update this Privacy Policy from time to time. When we do, we will update the effective date at the top and, for material changes, notify you via in-app notice. Continued use of Veil after changes constitutes acceptance of the updated policy.',
  ),
];
