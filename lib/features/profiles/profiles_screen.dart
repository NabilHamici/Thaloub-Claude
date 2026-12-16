import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/progress_scope.dart';
import '../../core/localization/profile_strings.dart';
import '../../data/repositories/progress_repository.dart';
import '../../design_system/design_system.dart';
import '../../domain/progress/progress_ids.dart';
import '../../domain/progress/progress_models.dart';
import '../observer/child_learning_results_screen.dart';
import '../observer/cold_read_screen.dart';
import '../observer/retention_review_screen.dart';
import 'adult_gate.dart';
import 'profile_avatar.dart';

/// Opens the adult area after the adult gate (long press on Home's gear).
Future<void> openProfilesArea(BuildContext context) async {
  final ProgressRepository? repo = ProgressScope.maybeOf(context);
  if (repo == null || !await AdultGate.show(context)) {
    return;
  }
  if (!context.mounted) {
    return;
  }
  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ProfilesScreen()));
}

/// Adult area: switch, add, reset or delete child profiles. Reached only
/// through [AdultGate].
class ProfilesScreen extends StatefulWidget {
  const ProfilesScreen({super.key});

  @override
  State<ProfilesScreen> createState() => _ProfilesScreenState();
}

class _ProfilesScreenState extends State<ProfilesScreen> {
  final Map<String, int> _stars = <String, int>{};

  Future<void> _loadStars(ProgressRepository repo) async {
    for (final ChildProfile p in repo.profiles) {
      final ChildProgress pr = await repo.store.progress(p.childId);
      _stars[p.childId] = pr.pathStars;
    }
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_loadStars(ProgressScope.of(context)));
  }

  @override
  Widget build(BuildContext context) {
    final ProgressRepository repo = ProgressScope.of(context);
    final List<ChildProfile> all = repo.profiles;
    return Scaffold(
      backgroundColor: NabilColors.paper,
      appBar: AppBar(title: const Text(ProfileStrings.adultArea)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          for (final ChildProfile p in all) _tile(context, repo, p, all),
          const SizedBox(height: 12),
          Align(
            child: FilledButton.icon(
              key: const Key('profiles-add'),
              onPressed: () => _add(context, repo),
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text(ProfileStrings.addChild),
            ),
          ),
          const SizedBox(height: 16),
          Align(
            child: FilledButton(
              key: const Key('cold-read-open'),
              onPressed: () {
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ColdReadScreen()));
              },
              child: const Text(ObserverStrings.open, style: TextStyle(fontSize: 18)),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            child: FilledButton(
              key: const Key('retention-open'),
              onPressed: () {
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const RetentionReviewScreen()));
              },
              child: const Text(RetentionStrings.open, style: TextStyle(fontSize: 18)),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            child: FilledButton(
              key: const Key('learning-results-open'),
              onPressed: () {
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ChildLearningResultsScreen()));
              },
              child: const Text(LearningResultsStrings.open, style: TextStyle(fontSize: 18)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, ProgressRepository repo, ChildProfile p, List<ChildProfile> all) {
    final bool active = repo.activeChild?.childId == p.childId;
    final String name = profileName(p, all, western: true);
    final int stars = _stars[p.childId] ?? 0;
    return Card(
      key: Key('profile-${p.childId}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ProfileAvatar(avatarKey: p.avatarKey, size: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: NabilColors.ink)),
                  Text(
                    '${ProfileStrings.stars}: ${ProfileStrings.westernDigits(stars)} / ${ProfileStrings.westernDigits(FathaIds.steps.length)}'
                    '${active ? ' · ${ProfileStrings.playingNow}' : ''}',
                  ),
                  // Actions wrap onto a new line on narrow phones.
                  Wrap(
                    spacing: 4,
                    children: <Widget>[
                      if (!active)
                        TextButton(
                          key: Key('profile-play-${p.childId}'),
                          onPressed: () async {
                            await repo.selectChild(p.childId);
                            if (context.mounted) {
                              Navigator.of(context).pop();
                            }
                          },
                          child: const Text(ProfileStrings.playAs),
                        ),
                      TextButton(
                        key: Key('profile-reset-${p.childId}'),
                        onPressed: () => _reset(context, repo, p, name),
                        child: const Text(ProfileStrings.reset),
                      ),
                      TextButton(
                        key: Key('profile-delete-${p.childId}'),
                        onPressed: () => _delete(context, repo, p, name),
                        child: const Text(ProfileStrings.delete, style: TextStyle(color: Color(0xFFC62828))),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _reset(BuildContext context, ProgressRepository repo, ChildProfile p, String name) async {
    final String? choice = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        key: const Key('reset-dialog'),
        title: Text(ProfileStrings.resetTitle(name)),
        content: const Text(ProfileStrings.resetBody),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text(ProfileStrings.cancel)),
          TextButton(
            key: const Key('reset-keep'),
            onPressed: () => Navigator.of(ctx).pop('keep'),
            child: const Text(ProfileStrings.resetKeepEvidence),
          ),
          FilledButton(
            key: const Key('reset-all'),
            onPressed: () => Navigator.of(ctx).pop('all'),
            child: const Text(ProfileStrings.resetDeleteAll),
          ),
        ],
      ),
    );
    if (choice == null || !context.mounted) {
      return;
    }
    bool retain = false;
    if (choice == 'keep') {
      // Keeping learning evidence needs its own, explicit confirmation.
      final bool? sure = await showDialog<bool>(
        context: context,
        builder: (BuildContext ctx) => AlertDialog(
          key: const Key('keep-dialog'),
          title: const Text(ProfileStrings.keepTitle),
          content: const Text(ProfileStrings.keepBody),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text(ProfileStrings.back)),
            FilledButton(
              key: const Key('keep-confirm'),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text(ProfileStrings.keepConfirm),
            ),
          ],
        ),
      );
      if (sure != true) {
        return;
      }
      retain = true;
    }
    await repo.resetLearning(p.childId, retainEvidence: retain);
    await _loadStars(repo);
  }

  Future<void> _delete(BuildContext context, ProgressRepository repo, ChildProfile p, String name) async {
    final bool? sure = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        key: const Key('delete-dialog'),
        title: Text(ProfileStrings.deleteTitle(name)),
        content: const Text(ProfileStrings.deleteBody),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text(ProfileStrings.cancel)),
          FilledButton(
            key: const Key('delete-confirm'),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFC62828)),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(ProfileStrings.deleteConfirm),
          ),
        ],
      ),
    );
    if (sure != true) {
      return;
    }
    await repo.deleteChild(p.childId);
    if (!context.mounted) {
      return;
    }
    // Several profiles left and none chosen: back to Home, where the picker
    // asks who is playing.
    if (repo.activeChild == null) {
      Navigator.of(context).pop();
      return;
    }
    await _loadStars(repo);
  }

  Future<void> _add(BuildContext context, ProgressRepository repo) async {
    String avatar = FathaIds.avatars[repo.profiles.length % FathaIds.avatars.length];
    final TextEditingController nick = TextEditingController();
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx, void Function(void Function()) set) => AlertDialog(
          key: const Key('add-dialog'),
          title: const Text(ProfileStrings.addChild),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: <Widget>[
                  for (final String a in FathaIds.avatars)
                    GestureDetector(
                      key: Key('add-avatar-$a'),
                      onTap: () => set(() => avatar = a),
                      child: Opacity(opacity: a == avatar ? 1 : .45, child: ProfileAvatar(avatarKey: a, size: 52)),
                    ),
                ],
              ),
              TextField(
                key: const Key('add-nickname'),
                controller: nick,
                maxLength: 24,
                decoration: const InputDecoration(hintText: ProfileStrings.nicknameHint),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text(ProfileStrings.cancel)),
            FilledButton(key: const Key('add-confirm'), onPressed: () => Navigator.of(ctx).pop(true), child: const Text(ProfileStrings.add)),
          ],
        ),
      ),
    );
    final String text = nick.text;
    nick.dispose();
    if (ok == true) {
      await repo.addChild(avatarKey: avatar, nickname: text);
      await _loadStars(repo);
    }
  }
}
