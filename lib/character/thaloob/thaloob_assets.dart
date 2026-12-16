import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'thaloob_rig.dart';

/// Asset paths + SVG picture preload for flicker-free pose / view swaps.
abstract final class ThaloobAssets {
  static const String packDir = 'assets/packs/fatha_1_0_0/art/thaloob';
  static const String frontPartsDir = 'assets/dev/thaloob_spike/front';
  static const String sidePartsDir = 'assets/dev/thaloob_spike/side';

  static const String bodyFront = '$packDir/FTH-01-THALOOB-BODY-FRONT.svg';
  static const String bodyQ3Side = '$packDir/FTH-01-THALOOB-BODY-Q3-SIDE.svg';

  static const Size frontViewBox = Size(143.76499735514324, 150.0950050354004);
  static const Size sideViewBox = Size(142.05399068196616, 151.92301038106282);

  static String layer(String view, String name) =>
      '${view == 'side' ? sidePartsDir : frontPartsDir}/$name.svg';

  static List<String> get preloadPaths {
    return <String>[
      for (final String name in kPaintOrder) ...<String>[
        layer('front', name),
        layer('side', name),
      ],
    ];
  }

  static final Map<String, PictureInfo> pictures = <String, PictureInfo>{};

  static PictureInfo? pictureFor(String view, String name) =>
      pictures[layer(view, name)];

  static Future<void> preloadAll() async {
    for (final String path in preloadPaths) {
      if (pictures.containsKey(path)) continue;
      // clipViewbox off so a rotated limb can paint past the viewBox edge.
      pictures[path] = await vg.loadPicture(
        SvgAssetLoader(path),
        null,
        clipViewbox: false,
      );
    }
  }
}
