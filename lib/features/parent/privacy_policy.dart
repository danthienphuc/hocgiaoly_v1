import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../ui/widgets.dart';

/// Chính sách quyền riêng tư — một nguồn duy nhất `assets/content/privacy_policy.json`,
/// dùng cho màn trong app và trang công khai `web/privacy.html` (tool/make_privacy_html.py).
class PrivacyPolicy {
  final String title;
  final String app;
  final String developer;
  final String contact;
  final String contactFallback;
  final String updated;
  final List<PolicySection> sections;
  const PrivacyPolicy({
    required this.title,
    required this.app,
    required this.developer,
    required this.contact,
    required this.contactFallback,
    required this.updated,
    required this.sections,
  });

  static const asset = 'assets/content/privacy_policy.json';

  factory PrivacyPolicy.fromJson(Map<String, dynamic> j) => PrivacyPolicy(
        title: '${j['title']}',
        app: '${j['app']}',
        developer: '${j['developer']}',
        contact: '${j['contact'] ?? ''}',
        contactFallback: '${j['contactFallback'] ?? ''}',
        updated: '${j['updated']}',
        sections: [for (final s in j['sections'] as List) PolicySection.fromJson(Map<String, dynamic>.from(s as Map))],
      );

  static Future<PrivacyPolicy> load([AssetBundle? bundle]) async =>
      PrivacyPolicy.fromJson(jsonDecode(await (bundle ?? rootBundle).loadString(asset)) as Map<String, dynamic>);

  /// Thay {developer}, {contact} (chưa có email thì dùng câu dự phòng).
  String fill(String s) =>
      s.replaceAll('{developer}', developer).replaceAll('{contact}', contact.isEmpty ? contactFallback : contact);

  /// "2026-10-13" → "13/10/2026".
  String get updatedDmy {
    final p = updated.split('-');
    return p.length == 3 ? '${p[2]}/${p[1]}/${p[0]}' : updated;
  }
}

class PolicySection {
  final String id;
  final String heading;
  final List<String> blocks;
  const PolicySection({required this.id, required this.heading, required this.blocks});
  factory PolicySection.fromJson(Map<String, dynamic> j) =>
      PolicySection(id: '${j['id']}', heading: '${j['h']}', blocks: [for (final b in j['blocks'] as List) '$b']);
}

class PrivacyPolicyScreen extends StatefulWidget {
  final AssetBundle? bundle;
  const PrivacyPolicyScreen({super.key, this.bundle});

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends State<PrivacyPolicyScreen> {
  late final Future<PrivacyPolicy> _policy = PrivacyPolicy.load(widget.bundle);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PrivacyPolicy>(
      future: _policy,
      builder: (context, snap) {
        final p = snap.data;
        if (p == null) {
          return AppPage(title: 'Chính sách quyền riêng tư', children: [
            if (snap.hasError) const Text('Không đọc được chính sách quyền riêng tư.') else const LinearProgressIndicator(),
          ]);
        }
        final t = Theme.of(context).textTheme;
        return AppPage(
          title: p.title,
          children: [
            Text('${p.app} · cập nhật ${p.updatedDmy}', style: t.bodyMedium),
            for (final s in p.sections) ...[
              SectionTitle(s.heading),
              for (final b in s.blocks) _Block(p.fill(b)),
            ],
            const SizedBox(height: 12),
          ],
        );
      },
    );
  }
}

class _Block extends StatelessWidget {
  final String text;
  const _Block(this.text);

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge;
    if (!text.startsWith('• ')) {
      return Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(text, style: style));
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 20, child: Text('•', style: style)),
        Expanded(child: Text(text.substring(2), style: style)),
      ]),
    );
  }
}
