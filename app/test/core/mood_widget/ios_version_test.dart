import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/core/mood_widget/ios_version.dart';

void main() {
  test('reads the major iOS version however it is written', () {
    expect(iosMajorVersion('Version 17.4 (Build 21E213)'), 17);
    expect(iosMajorVersion('16.7.2'), 16);
    expect(iosMajorVersion('Version 26.0 (Build 23A341)'), 26);
  });

  test('no number, no version', () {
    expect(iosMajorVersion(''), isNull);
    expect(iosMajorVersion('unknown'), isNull);
  });
}
