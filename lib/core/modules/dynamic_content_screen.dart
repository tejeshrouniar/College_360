import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';
import '../widgets/college_ui.dart';
import 'module_definition.dart';
import 'module_registry.dart';

/// Generic screen that renders any admin-created `custom_card` module live.
class DynamicContentScreen extends StatelessWidget {
  final ModuleDefinition module;

  const DynamicContentScreen({super.key, required this.module});

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = ModuleRegistry.colorsFor(module.colorToken);
    final quote = module.config['quote'] as String?;
    final body = module.config['body'] as String?;
    final linkUrl = module.config['url'] as String?;
    final rawItems = module.config['items'];
    final items = rawItems is List
        ? rawItems.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
        : const <Map<String, dynamic>>[];

    return Scaffold(
      appBar: AppBar(title: Text(module.title)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxContentWidth,
          ),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              CollegeHeroCard(
                eyebrow: module.category.toUpperCase(),
                title: module.title,
                subtitle: module.subtitle,
              ),
              if (quote != null && quote.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                CollegeQuoteBlock(quote: quote.trim()),
              ],
              if (body != null && body.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Text(
                      body.trim(),
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                ),
              ],
              if (items.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Details',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.md),
                for (final item in items) ...[
                  CollegeModuleCard(
                    icon: ModuleRegistry.iconFor(module.iconName),
                    iconBg: bg,
                    iconColor: fg,
                    title: (item['title'] as String?) ?? 'Item',
                    preview: (item['detail'] as String?) ?? '',
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
              if (linkUrl != null && linkUrl.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                CollegeOneLineButton(
                  label: 'Open Resource',
                  icon: Icons.open_in_new_rounded,
                  onPressed: () async {
                    final uri = Uri.tryParse(linkUrl.trim());
                    if (uri != null) {
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
