import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';

const _kSupportEmail = 'support@veil.app';

class AboutScreen extends StatefulWidget {
  final VoidCallback onBack;
  const AboutScreen({super.key, required this.onBack});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  PackageInfo? _info;

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _info = info);
    });
  }

  String get _version => _info?.version ?? '—';
  String get _build => _info?.buildNumber ?? '—';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VeilColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: widget.onBack,
        ),
        title: Text('About Veil', style: VeilTypography.titleLarge),
        centerTitle: true,
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        children: [
          _buildHero(context),
          const SizedBox(height: 36),
          _buildInfoCard(),
          const SizedBox(height: 24),
          _buildLinksCard(context),
          const SizedBox(height: 48),
          Center(
            child: Text(
              'Built for privacy. Designed for resilience.',
              style: VeilTypography.bodySmall.copyWith(color: VeilColors.textMuted),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildHero(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            gradient: VeilColors.purpleGradient,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: VeilColors.purple.withValues(alpha: 0.4),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Icon(Icons.lock_outlined, color: Colors.white, size: 48),
        ).animate().fadeIn(duration: 500.ms).scale(begin: const Offset(0.8, 0.8)),
        const SizedBox(height: 20),
        Text('Veil', style: VeilTypography.displayLarge).animate(delay: 100.ms).fadeIn(),
        const SizedBox(height: 8),
        Text(
          'Encrypted. Private. Untraceable.',
          style: VeilTypography.bodyMedium.copyWith(color: VeilColors.purpleLight),
          textAlign: TextAlign.center,
        ).animate(delay: 150.ms).fadeIn(),
        const SizedBox(height: 12),
        GestureDetector(
          onLongPress: () {
            Clipboard.setData(ClipboardData(text: '$_version+$_build'));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Version copied')),
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: VeilColors.surfaceElevated,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: VeilColors.surfaceBorder),
            ),
            child: Text(
              'v$_version (build $_build)',
              style: VeilTypography.labelMedium.copyWith(color: VeilColors.textMuted),
            ),
          ),
        ).animate(delay: 200.ms).fadeIn(),
      ],
    );
  }

  Widget _buildInfoCard() {
    return const _Card(
      children: [
        _InfoRow(
          icon: Icons.shield_outlined,
          label: 'Encryption',
          value: 'AES-256-GCM + Ed25519',
        ),
        _InfoRow(
          icon: Icons.cloud_off_rounded,
          label: 'Server Storage',
          value: 'Zero',
        ),
        _InfoRow(
          icon: Icons.cell_tower_rounded,
          label: 'Transport',
          value: 'End-to-End Encrypted',
        ),
        _InfoRow(
          icon: Icons.hub_outlined,
          label: 'Architecture',
          value: 'Decentralised',
        ),
      ],
    ).animate(delay: 250.ms).fadeIn().slideY(begin: 0.1, end: 0);
  }

  Widget _buildLinksCard(BuildContext context) {
    return _Card(
      children: [
        _TapRow(
          icon: Icons.mail_outline_rounded,
          label: 'Contact Support',
          onTap: () => _launch('mailto:$_kSupportEmail?subject=Veil Support', context),
        ),
        _TapRow(
          icon: Icons.bug_report_outlined,
          label: 'Report a Bug',
          onTap: () => _launch(
            'mailto:$_kSupportEmail?subject=Veil Bug Report&body=Version: $_version+$_build%0D%0A%0D%0ADescribe the issue:%0D%0A',
            context,
          ),
        ),
      ],
    ).animate(delay: 300.ms).fadeIn().slideY(begin: 0.1, end: 0);
  }

  Future<void> _launch(String url, BuildContext context) async {
    final uri = Uri.parse(url);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open link.')),
          );
        }
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open link.')),
        );
      }
    }
  }
}

class _Card extends StatelessWidget {
  final List<Widget> children;
  const _Card({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: VeilColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: VeilColors.surfaceBorder.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: children.asMap().entries.map((e) {
          return Column(
            children: [
              e.value,
              if (e.key < children.length - 1)
                Divider(
                  height: 1,
                  thickness: 1,
                  color: VeilColors.surfaceBorder.withValues(alpha: 0.5),
                  indent: 56,
                ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: VeilColors.surfaceElevated,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: VeilColors.textSecondary, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(child: Text(label, style: VeilTypography.bodyLarge)),
          Text(value, style: VeilTypography.bodyMedium.copyWith(color: VeilColors.textMuted)),
        ],
      ),
    );
  }
}

class _TapRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _TapRow({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        highlightColor: VeilColors.purpleFaint,
        splashColor: VeilColors.purpleFaint.withValues(alpha: 0.1),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: VeilColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: VeilColors.textSecondary, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(child: Text(label, style: VeilTypography.bodyLarge)),
              const Icon(Icons.chevron_right_rounded, color: VeilColors.surfaceBorder, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
