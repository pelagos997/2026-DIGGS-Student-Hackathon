import 'package:flutter_test/flutter_test.dart';
import 'package:saximeter/core/audio_processor.dart';

void main() {
  group('AudioProcessor Logic Tests', () {
    test('calculateStrokeDepth returns correct values', () {
      // Test Case 1: 1000ms (1 second)
      // T = 1.0
      // T/2 = 0.5
      // (T/2)^2 = 0.25
      // 1/2 * g * 0.25 = 0.5 * 32.174 * 0.25 = 4.02175
      // stroke = 4.02175 - 0.3 = 3.72175
      expect(AudioProcessor.calculateStrokeDepth(1000), closeTo(3.72175, 0.0001));

      // Test Case 2: 2000ms (2 seconds)
      // T = 2.0
      // T/2 = 1.0
      // (T/2)^2 = 1.0
      // 1/2 * g * 1.0 = 0.5 * 32.174 * 1.0 = 16.087
      // stroke = 16.087 - 0.3 = 15.787
      expect(AudioProcessor.calculateStrokeDepth(2000), closeTo(15.787, 0.0001));

      // Test Case 3: Small value where result might be negative without clamping
      // If result < 0, it should return 0.0
      // Let's find T for stroke = 0
      // 0 = 0.5 * 32.174 * (T/2)^2 - 0.3
      // 0.3 = 16.087 * (T/2)^2
      // (T/2)^2 = 0.3 / 16.087 = 0.0186486
      // T/2 = sqrt(0.0186486) = 0.13656
      // T = 0.27312 seconds = 273.12 ms
      // So if deltaMs is 200ms, it should be 0.
      expect(AudioProcessor.calculateStrokeDepth(200), 0.0);
    });
  });
}
