import 'package:material_ui/material_ui.dart';

import '../../core/localization/profile_strings.dart';
import '../../design_system/design_system.dart';
import '../../domain/progress/progress_models.dart';

/// A child's avatar: a coloured disc with a friendly symbol.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.avatarKey, this.size = 64});

  final String avatarKey;
  final double size;

  static const Map<String, (Color, IconData)> _look = <String, (Color, IconData)>{
    'fox': (NabilColors.ma, Icons.pets_rounded),
    'star': (NabilColors.gold, Icons.star_rounded),
    'moon': (NabilColors.violet, Icons.nightlight_round),
    'sun': (Color(0xFFFF8A3D), Icons.wb_sunny_rounded),
    'leaf': (NabilColors.sa, Icons.eco_rounded),
    'drop': (Color(0xFF2F8FE8), Icons.water_drop_rounded),
  };

  @override
  Widget build(BuildContext context) {
    final (Color c, IconData icon) = _look[avatarKey] ?? _look['fox']!;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c,
        shape: BoxShape.circle,
        border: Border.all(color: NabilColors.white, width: size * .06),
        boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3))],
      ),
      child: Icon(icon, color: NabilColors.white, size: size * .55),
    );
  }
}

/// The name shown for a profile: its nickname, or «طفل ١» by position
/// («طفل 1» when [western], used by the adult area).
String profileName(ChildProfile p, List<ChildProfile> all, {bool western = false}) {
  if (p.nickname != null) {
    return p.nickname!;
  }
  final int i = all.indexWhere((ChildProfile q) => q.childId == p.childId);
  return ProfileStrings.childN(i < 0 ? 1 : i + 1, western: western);
}
