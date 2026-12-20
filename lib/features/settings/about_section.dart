import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:deutsch_geschichten/features/shared/feedback.dart';

class AboutSection extends StatefulWidget {
  const AboutSection({super.key});

  @override
  State<AboutSection> createState() => _AboutSectionState();
}

class _AboutSectionState extends State<AboutSection> {
  final _package = PackageInfo.fromPlatform();

  Future<void> _openLink(String url) async {
    try {
      if (await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {
      // Show the same message when the platform cannot open the link.
    }
    if (mounted) notify(context, 'Could not open the link.');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('About', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        FutureBuilder<PackageInfo>(
          future: _package,
          builder: (context, snapshot) {
            final info = snapshot.data;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  info?.appName ?? 'Deutsch Geschichten',
                  style: theme.textTheme.bodyMedium,
                ),
                if (info != null)
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text('Version: ${info.version}+${info.buildNumber}', style: secondary),
                    ],
                  )
                else if (snapshot.hasError)
                  Text('Version information unavailable.', style: secondary),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        Text('Developer', style: secondary),
        const SizedBox(height: 4),
        Row(
          children: [
            const CircleAvatar(
              radius: 20,
              backgroundImage: AssetImage('assets/ss/riz1_scholars.webp'),
            ),
            const SizedBox(width: 10),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Rizwan Ahmed', style: theme.textTheme.bodyMedium),
                  Wrap(
                    spacing: 4,
                    children: [
                      InkWell(
                        onTap: () => _openLink('https://github.com/Riz1ahmed'),
                        child: Text(
                          'GitHub',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.primary,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => _openLink('https://riz1dev.web.app'),
                        child: Text(
                          'Portfolio',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.primary,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      )
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
