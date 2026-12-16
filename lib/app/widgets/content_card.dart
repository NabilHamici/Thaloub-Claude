import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Big rounded picture card (HTML `.card`) with cream fill + purple shelf.
class ContentCard extends StatelessWidget {
  const ContentCard({
    super.key,
    required this.label,
    this.child,
    this.width = 232,
    this.height = 296,
    this.onTap,
    this.tilt = 0,
  });

  final String label;
  final Widget? child;
  final double width;
  final double height;
  final VoidCallback? onTap;
  final double tilt;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: tilt * 3.14159 / 180,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: width,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: AppColors.chipFill,
              borderRadius: BorderRadius.circular(36),
              boxShadow: const <BoxShadow>[
                BoxShadow(color: AppColors.shelfPurple, offset: Offset(0, 12)),
                BoxShadow(
                  color: Color(0x800A0428),
                  blurRadius: 44,
                  offset: Offset(0, 34),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  SizedBox(
                    height: height - 74,
                    width: double.infinity,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: child ??
                          const ColoredBox(color: AppColors.paperWarm),
                    ),
                  ),
                  SizedBox(
                    height: 62,
                    child: Center(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: AppTypography.cardTab.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          height: 1.8,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
