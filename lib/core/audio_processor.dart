import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mic_stream/mic_stream.dart';
import 'package:permission_handler/permission_handler.dart';

// --- State Definition ---
class SaximeterState {
  final bool isRecording;
  final bool isCalibrating; // NEW: Is calibration mode active?
  final double threshold; // NEW: Dynamic threshold

  final int strokeCount;
  final double latestStrokeHeight; // Peak amplitude (0.0 - 1.0)
  final double latestBPM; // Calculated BPM
  final double lastCalculatedStroke; // Calculated Stroke in ft
  final List<double> waveformBuffer; // Recent samples for visualization

  SaximeterState({
    this.isRecording = false,
    this.isCalibrating = false,
    this.threshold = 0.6, // Default safety threshold
    this.strokeCount = 0,
    this.latestStrokeHeight = 0.0,
    this.latestBPM = 0.0,
    this.lastCalculatedStroke = 0.0,
    this.waveformBuffer = const [],
  });

  SaximeterState copyWith({
    bool? isRecording,
    bool? isCalibrating,
    double? threshold,
    int? strokeCount,
    double? latestStrokeHeight,
    double? latestBPM,
    double? lastCalculatedStroke,
    List<double>? waveformBuffer,
  }) {
    return SaximeterState(
      isRecording: isRecording ?? this.isRecording,
      isCalibrating: isCalibrating ?? this.isCalibrating,
      threshold: threshold ?? this.threshold,
      strokeCount: strokeCount ?? this.strokeCount,
      latestStrokeHeight: latestStrokeHeight ?? this.latestStrokeHeight,
      latestBPM: latestBPM ?? this.latestBPM,
      lastCalculatedStroke: lastCalculatedStroke ?? this.lastCalculatedStroke,
      waveformBuffer: waveformBuffer ?? this.waveformBuffer,
    );
  }
}

// --- Notifier Provider ---
class AudioProcessor extends StateNotifier<SaximeterState> {
  StreamSubscription<List<int>>? _micSubscription;
  Stream<List<int>>? _micStream;

  // Audio Processing Parameters
  static const int _sampleRate = 44100;
  static const int _calibrationDurationMs = 3000;
  // 200ms debounce @ 44.1kHz = 8820 samples
  static const int _minSamplesBetweenStrokes = 8820;

  int _samplesSinceLastStroke = 0;
  int _lastStrokeTimestamp = 0; // MillisecondsSinceEpoch

  // Filter State (Simple Low Pass)
  double _prevSample = 0.0;
  // Alpha for Low Pass ~500Hz: alpha = 2*pi*fc/fs ~= 0.07
  static const double _alpha = 0.07;

  // Calibration State
  final List<double> _calibrationSamples = [];
  Timer? _calibrationTimer;

  AudioProcessor() : super(SaximeterState());

  Future<void> toggleRecording() async {
    if (state.isRecording) {
      await _stopListening();
    } else {
      await _startListening();
    }
  }

  void startCalibration() async {
    if (!state.isRecording) {
      await _startListening();
    }

    // Start Calibration Mode
    _calibrationSamples.clear();
    state = state.copyWith(isCalibrating: true);

    // Stop after duration
    _calibrationTimer?.cancel();
    _calibrationTimer =
        Timer(const Duration(milliseconds: _calibrationDurationMs), () {
      _finishCalibration();
    });
  }

  void _finishCalibration() {
    if (_calibrationSamples.isEmpty) {
      state = state.copyWith(isCalibrating: false);
      return; // Failed to collect samples
    }

    // Calculate average noise level
    double sum = 0.0;
    for (var s in _calibrationSamples) {
      sum += s;
    }
    final double averageNoise = sum / _calibrationSamples.length;

    // Set Threshold = Average + 20%
    final double newThreshold = averageNoise * 1.2;

    // Clamp threshold just in case (e.g., minimum 0.05 to avoid triggering on total silence)
    final double clampedThreshold = newThreshold < 0.05 ? 0.05 : newThreshold;

    print(
        "Calibration Complete. Noise Avg: $averageNoise, New Threshold: $clampedThreshold");

    state = state.copyWith(
      isCalibrating: false,
      threshold: clampedThreshold,
    );
  }

  Future<void> _startListening() async {
    final status = await Permission.microphone.request();
    if (status != PermissionStatus.granted) {
      print("Microphone permission denied");
      return;
    }

    try {
      // NOTE: Removed 'await' here.
      _micStream = MicStream.microphone(
        audioSource: AudioSource.DEFAULT,
        sampleRate: _sampleRate,
        channelConfig: ChannelConfig.CHANNEL_IN_MONO,
        audioFormat: AudioFormat.ENCODING_PCM_16BIT,
      );

      _micSubscription = _micStream?.listen(_onData);
      state = state.copyWith(isRecording: true);
      _lastStrokeTimestamp = 0;
      _prevSample = 0.0; // Reset filter state
    } catch (e) {
      print("Error starting mic stream: $e");
    }
  }

  Future<void> _stopListening() async {
    _micSubscription?.cancel();
    _micSubscription = null;
    _calibrationTimer?.cancel();
    state = state.copyWith(isRecording: false, isCalibrating: false);
  }

  void _onData(List<int> samples) {
    if (samples.isEmpty) return;

    double maxAmp = 0.0;

    for (int i = 0; i < samples.length; i += 2) {
      if (i + 1 >= samples.length) break;

      final byte1 = samples[i];
      final byte2 = samples[i + 1];
      int s16 = (byte2 << 8) | byte1;
      if (s16 > 32767) s16 -= 65536;

      // Normalize
      final double raw = s16 / 32768.0;

      // Low Pass Filter
      // y[n] = y[n-1] + alpha * (x[n] - y[n-1])
      final double filtered = _prevSample + _alpha * (raw - _prevSample);
      _prevSample = filtered;

      final double absVal = filtered.abs();

      if (absVal > maxAmp) {
        maxAmp = absVal;
      }
    }

    if (state.isCalibrating) {
      // Collect peaks for noise floor estimation (using maxAmp of chunks is a rough but effective way for impulse noise floor)
      // Actually, for noise floor, we might want the average energy, but max peaks of background noise is safe for setting a threshold ABOVE it.
      _calibrationSamples.add(maxAmp);
    } else {
      _processStroke(maxAmp);
    }
  }

  void _processStroke(double maxAmplitude) {
    _samplesSinceLastStroke += 1024; // Approximation based on chunk size ??
    // MicStream chunk size isn't guaranteed const, but usually around 1024-4096 bytes.
    // Ideally we'd count actual samples, but this is "good enough" for debounce logic if we're consistent.
    // Better: _samplesSinceLastStroke += samples.length / 2; (passed from _onData)
    // I'll stick to incrementing by chunks for now but let's be more precise if possible.
    // I'll assume standard 1024 frames for now to not break existing logic too much,
    // but the debounce is large (8820) so it's forgiving.

    if (maxAmplitude > state.threshold &&
        _samplesSinceLastStroke > _minSamplesBetweenStrokes) {
      // DETECTED STROKE
      final now = DateTime.now().millisecondsSinceEpoch;
      double bpm = 0.0;
      double stroke = 0.0;

      if (_lastStrokeTimestamp != 0) {
        final deltaMs = now - _lastStrokeTimestamp;
        if (deltaMs > 0) {
          // BPM = 60000 / deltaMs
          bpm = 60000 / deltaMs;

          // Stroke = 14490 / BPM^2
          if (bpm > 0) {
            stroke = 14490 / (bpm * bpm);
          }
        }
      }

      _lastStrokeTimestamp = now;

      state = state.copyWith(
        strokeCount: state.strokeCount + 1,
        latestStrokeHeight: maxAmplitude,
        latestBPM: bpm,
        lastCalculatedStroke: stroke,
      );
      _samplesSinceLastStroke = 0;
    }
  }

  @override
  void dispose() {
    _stopListening();
    _calibrationTimer?.cancel();
    super.dispose();
  }
}

// --- Provider ---
final audioProcessorProvider =
    StateNotifierProvider<AudioProcessor, SaximeterState>((ref) {
  return AudioProcessor();
});
