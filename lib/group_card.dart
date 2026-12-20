import 'package:flutter/material.dart';

import 'group.dart';
import 'sheets.dart';
import 'theme.dart';

/// Group section for the Settings screen: create a group, join one, or show the invite code.
class GroupCard extends StatelessWidget {
  const GroupCard({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: group,
      builder: (ctx, _) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: group.groupId == null ? _noGroup(ctx) : _inGroup(ctx),
        );
      },
    );
  }

  Widget _noGroup(BuildContext ctx) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Group', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: kInk)),
        const SizedBox(height: 4),
        const Text(
          'Group banayen, ya kisi ka invite code daal kar join karein. Dono ek hi stock dekh sakein ge.',
          style: TextStyle(color: kMuted, height: 1.4),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: kPrimary, foregroundColor: Colors.white),
                onPressed: group.busy ? null : () => _create(ctx),
                child: const Text('Naya group'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: group.busy ? null : () => _join(ctx),
                child: const Text('Code se join'),
              ),
            ),
          ],
        ),
        if (group.busy) const Padding(
          padding: EdgeInsets.only(top: 12),
          child: LinearProgressIndicator(),
        ),
      ],
    );
  }

  Widget _inGroup(BuildContext ctx) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(group.groupName ?? 'Group',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: kInk)),
        const SizedBox(height: 8),
        const Text('Invite code (dusron ko dein):', style: TextStyle(color: kMuted)),
        const SizedBox(height: 4),
        SelectableText(
          group.inviteCode ?? '-',
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: 4,
            color: kPrimaryDark,
          ),
        ),
        const SizedBox(height: 4),
        TextButton.icon(
          onPressed: group.busy ? null : () => _leave(ctx),
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Group chhodein'),
        ),
        if (group.busy) const LinearProgressIndicator(),
      ],
    );
  }

  Future<void> _create(BuildContext ctx) async {
    final name = await promptText(ctx, title: 'Group ka naam', hint: 'e.g. Ghar');
    if (name == null || name.trim().isEmpty) return;
    final err = await group.create(name.trim());
    if (err != null) _show(ctx, err);
  }

  Future<void> _join(BuildContext ctx) async {
    final code = await promptText(ctx, title: 'Invite code daalein', hint: 'e.g. K7P2QX');
    if (code == null || code.trim().isEmpty) return;
    final err = await group.join(code);
    if (err != null) _show(ctx, err);
  }

  Future<void> _leave(BuildContext ctx) async {
    final err = await group.leave();
    if (err != null) _show(ctx, err);
  }

  void _show(BuildContext ctx, String msg) {
    if (!ctx.mounted) return;
    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(msg)));
  }
}
