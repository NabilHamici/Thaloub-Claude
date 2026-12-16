import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:osratouna_fatha/data/content_pack/content_pack.dart';
import 'package:osratouna_fatha/data/content_pack/pack_sources.dart';

/// Test-only packs built from the shipped pack. Not shipped, never shown to
/// a child: they exercise engine behaviour the shipped content no longer
/// uses (e.g. Pop & Catch decoys in the balloon skin).

/// The shipped pack with two رَ decoys in step 4's round (engine tests of the
/// decoy mechanics; the client's FTH-01 step 4 shows سَ only).
ContentPack balloonDecoyTestPack() {
  final Map<String, Object?> body = (jsonDecode(fathaPackSource) as Map<String, Object?>)..remove('checksum');
  for (final Object? a in body['activities']! as List<Object?>) {
    final Map<String, Object?> m = a! as Map<String, Object?>;
    if (m['id'] == 'sa_balloons') {
      for (final Object? r in m['rounds']! as List<Object?>) {
        (r! as Map<String, Object?>)['decoys'] = <String>['ra', 'ra'];
      }
    }
  }
  final String sum = sha256.convert(utf8.encode(canonicalJson(body))).toString();
  return ContentPack.parse(jsonEncode(<String, Object?>{...body, 'checksum': sum}));
}
