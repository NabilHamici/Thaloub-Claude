import 'package:material_ui/material_ui.dart';

import '../../app/progress_scope.dart';
import '../../core/localization/profile_strings.dart';
import '../../data/repositories/progress_repository.dart';
import '../../design_system/design_system.dart';
import '../../domain/progress/progress_models.dart';
import 'profile_avatar.dart';

/// Shows [child] once a child profile is active. With several profiles and
/// none chosen yet (launch, or after the active one was deleted) it shows
/// the "who is playing?" picker first.
class ProfileGate extends StatelessWidget {
  const ProfileGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ProgressRepository? repo = ProgressScope.maybeOf(context);
    if (repo == null || (repo.ready && repo.activeChild != null)) {
      return child;
    }
    if (!repo.ready) {
      return const ColoredBox(color: NabilColors.night);
    }
    return ProfilePickerScreen(repository: repo);
  }
}

/// "مَن يلعب الآن؟" — shown at launch when the device has several profiles.
class ProfilePickerScreen extends StatelessWidget {
  const ProfilePickerScreen({super.key, required this.repository});

  final ProgressRepository repository;

  @override
  Widget build(BuildContext context) {
    final List<ChildProfile> all = repository.profiles;
    return Scaffold(
      backgroundColor: NabilColors.night,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Text(
                ProfileStrings.whoPlays,
                style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: NabilColors.white),
              ),
              const SizedBox(height: 28),
              Wrap(
                spacing: 28,
                runSpacing: 20,
                alignment: WrapAlignment.center,
                children: <Widget>[
                  for (final ChildProfile p in all)
                    GestureDetector(
                      key: Key('pick-${p.childId}'),
                      onTap: () => repository.selectChild(p.childId),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          ProfileAvatar(avatarKey: p.avatarKey, size: 104),
                          const SizedBox(height: 8),
                          Text(
                            profileName(p, all),
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: NabilColors.white),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
