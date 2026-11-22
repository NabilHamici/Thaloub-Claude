import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/system/orientation_lock.dart';

void main() {
  test('OrientationLock prefers landscape only', () {
    expect(OrientationLock.preferred, hasLength(2));
    expect(
      OrientationLock.preferred,
      containsAll(<DeviceOrientation>[
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]),
    );
    expect(
      OrientationLock.preferred,
      isNot(contains(DeviceOrientation.portraitUp)),
    );
    expect(
      OrientationLock.preferred,
      isNot(contains(DeviceOrientation.portraitDown)),
    );
  });
}
