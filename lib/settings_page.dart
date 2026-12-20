import 'package:flutter/material.dart';

import 'group_card.dart';
import 'sheets.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Live(builder: (ctx) {
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              PageHeader(
                title: 'Settings',
                subtitle: 'Sections aur app ki maloomat',
                action: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: kPrimary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final name = await promptText(ctx, title: 'Add new section', hint: 'e.g. Toiletries');
                    if (name != null) store.addSection(name);
                  },
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add section'),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                  children: [
                    const SectionTitle(title: 'Group'),
                    const GroupCard(),
                    const SectionTitle(title: 'Sections'),
                    for (final s in store.sections)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                        child: ListTile(
                          leading: Icon(sectionStyle(s).icon, color: sectionStyle(s).accent),
                          title: Text(s, style: const TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                          subtitle: Text('${store.items.where((e) => e.section == s).length} items',
                              style: const TextStyle(color: kMuted)),
                          trailing: IconButton(
                            tooltip: 'Delete section',
                            icon: const Icon(Icons.delete_outline_rounded, color: kMuted),
                            onPressed: () {
                              if (!store.removeSection(s)) {
                                ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                                  content: Text('Section tabhi delete hoga jab usme koi item na ho aur ye aakhri section na ho.'),
                                ));
                              }
                            },
                          ),
                        ),
                      ),
                    const SectionTitle(title: 'About'),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                      child: const Text(
                        'Aap ka sara data is phone par save hota hai. Assistant bhi internet ke bina chalta hai.',
                        style: TextStyle(color: kMuted, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
