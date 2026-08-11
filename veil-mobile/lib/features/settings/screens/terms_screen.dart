import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';

class TermsScreen extends StatelessWidget {
  final VoidCallback onBack;
  const TermsScreen({super.key, required this.onBack});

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
        title: Text('Terms of Service', style: VeilTypography.titleLarge),
        centerTitle: true,
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        children: [
          _buildEffectiveDate(),
          const SizedBox(height: 24),
          ..._sections.asMap().entries.map(
            (e) => _TermsSection(
              section: e.value,
              delay: Duration(milliseconds: 80 + e.key * 60),
            ),
          ),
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
          const Icon(Icons.gavel_rounded, color: VeilColors.purple, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Effective: January 1, 2025',
                    style: VeilTypography.labelMedium
                        .copyWith(color: VeilColors.purpleLight)),
                const SizedBox(height: 4),
                Text(
                  'By using Veil, you agree to these terms. Please read them carefully.',
                  style: VeilTypography.bodySmall
                      .copyWith(color: VeilColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }
}

class _TermsSection extends StatelessWidget {
  final _Section section;
  final Duration delay;
  const _TermsSection({required this.section, required this.delay});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: VeilColors.surface,
          borderRadius: BorderRadius.circular(20),
          border:
              Border.all(color: VeilColors.surfaceBorder.withValues(alpha: 0.5)),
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
                  child: Icon(section.icon,
                      color: VeilColors.purpleLight, size: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                    child:
                        Text(section.title, style: VeilTypography.titleMedium)),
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
    icon: Icons.check_circle_outline_rounded,
    title: '1. Acceptance of Terms',
    body:
        'By downloading, installing, or using Veil ("the App"), you agree to be bound by these Terms of Service. If you do not agree, do not use the App.',
  ),
  _Section(
    icon: Icons.person_outline_rounded,
    title: '2. Eligibility',
    body:
        'You must be at least 13 years old to use Veil. By using the App you represent that you meet this requirement. Users in jurisdictions with a higher age of digital consent must meet that local requirement.',
  ),
  _Section(
    icon: Icons.lock_outline_rounded,
    title: '3. Your Account',
    body:
        'You are responsible for maintaining the confidentiality of your account credentials. You agree to notify us immediately of any unauthorised use of your account.\n\n'
        'You may not share your account or transfer it to another person.',
  ),
  _Section(
    icon: Icons.thumb_up_outlined,
    title: '4. Acceptable Use',
    body:
        'You agree not to use Veil to:\n\n'
        '• Transmit any content that is unlawful, harmful, threatening, abusive, harassing, defamatory, or otherwise objectionable\n'
        '• Violate any applicable local, national, or international law or regulation\n'
        '• Attempt to gain unauthorised access to any part of the service or its related systems\n'
        '• Interfere with or disrupt the integrity or performance of the App',
  ),
  _Section(
    icon: Icons.shield_outlined,
    title: '5. End-to-End Encryption',
    body:
        'All messages sent through Veil are end-to-end encrypted. We have no ability to read your message content. You acknowledge that you are solely responsible for the content you transmit.\n\n'
        'The encryption tools provided by Veil are for lawful private communication only.',
  ),
  _Section(
    icon: Icons.copyright_outlined,
    title: '6. Intellectual Property',
    body:
        'The Veil name, logo, and original code are owned by their respective authors. Open-source components are licensed under their respective licences (see Settings > About > Open Source Licenses).\n\n'
        'You may not copy, modify, or distribute the App\'s proprietary components without express written permission.',
  ),
  _Section(
    icon: Icons.warning_amber_rounded,
    title: '7. Disclaimer of Warranties',
    body:
        'Veil is provided "as is" without warranties of any kind, express or implied, including fitness for a particular purpose or non-infringement.\n\n'
        'We do not guarantee that the App will be uninterrupted, error-free, or that any defects will be corrected.',
  ),
  _Section(
    icon: Icons.block_outlined,
    title: '8. Limitation of Liability',
    body:
        'To the fullest extent permitted by law, Veil and its authors shall not be liable for any indirect, incidental, special, consequential, or punitive damages arising from your use of the App.',
  ),
  _Section(
    icon: Icons.update_rounded,
    title: '9. Changes to Terms',
    body:
        'We reserve the right to modify these Terms at any time. We will notify you of material changes via an in-app notice. Continued use after the effective date constitutes acceptance of the revised Terms.',
  ),
  _Section(
    icon: Icons.mail_outline_rounded,
    title: '10. Contact',
    body:
        'For questions about these Terms, contact us at:\nsupport@veil.app',
  ),
];
