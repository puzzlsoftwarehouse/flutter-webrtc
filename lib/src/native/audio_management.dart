import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:webrtc_interface/webrtc_interface.dart';

import 'media_stream_track_impl.dart';
import 'utils.dart';

class NativeAudioManagement {
  static Future<void> selectAudioInput(String deviceId) async {
    await WebRTC.invokeMethod('selectAudioInput', <String, dynamic>{
      'deviceId': deviceId,
    });
  }

  static Future<void> setSpeakerphoneOn(bool enable) async {
    await WebRTC.invokeMethod('enableSpeakerphone', <String, dynamic>{
      'enable': enable,
    });
  }

  static Future<void> ensureAudioSession() async {
    await WebRTC.invokeMethod('ensureAudioSession');
  }

  static Future<void> setSpeakerphoneOnButPreferBluetooth() async {
    await WebRTC.invokeMethod('enableSpeakerphoneButPreferBluetooth');
  }

  static Future<void> setVolume(double volume, MediaStreamTrack track) async {
    if (track.kind == 'audio') {
      if (kIsWeb) {
        final constraints = track.getConstraints();
        constraints['volume'] = volume;
        await track.applyConstraints(constraints);
      } else {
        await WebRTC.invokeMethod('setVolume', <String, dynamic>{
          'trackId': track.id,
          'volume': volume,
          'peerConnectionId': track is MediaStreamTrackNative
              ? track.peerConnectionId
              : null,
        });
      }
    }

    return Future.value();
  }

  static Future<void> setMicrophoneMute(
    bool mute,
    MediaStreamTrack track,
  ) async {
    if (track.kind != 'audio') {
      throw 'The is not an audio track => $track';
    }

    if (!kIsWeb) {
      try {
        await WebRTC.invokeMethod('setMicrophoneMute', <String, dynamic>{
          'trackId': track.id,
          'mute': mute,
        });
      } on PlatformException catch (e) {
        throw 'Unable to MediaStreamTrack::setMicrophoneMute: ${e.message}';
      }
    }
    track.enabled = !mute;
  }

  // ADM APIs
  static Future<void> startLocalRecording() async {
    if (!kIsWeb) {
      try {
        await WebRTC.invokeMethod('startLocalRecording', <String, dynamic>{});
      } on PlatformException catch (e) {
        throw 'Unable to start local recording: ${e.message}';
      }
    }
  }

  static Future<void> stopLocalRecording() async {
    if (!kIsWeb) {
      try {
        await WebRTC.invokeMethod('stopLocalRecording', <String, dynamic>{});
      } on PlatformException catch (e) {
        throw 'Unable to stop local recording: ${e.message}';
      }
    }
  }

  static Future<bool> isVoiceProcessingEnabled() async {
    if (kIsWeb) return false;

    try {
      final result = await WebRTC.invokeMethod(
        'isVoiceProcessingEnabled',
        <String, dynamic>{},
      );
      return result as bool;
    } on PlatformException catch (e) {
      throw 'Unable to get isVoiceProcessingEnabled: ${e.message}';
    }
  }

  static Future<bool> isVoiceProcessingBypassed() async {
    if (kIsWeb) return false;

    try {
      final result = await WebRTC.invokeMethod(
        'isVoiceProcessingBypassed',
        <String, dynamic>{},
      );
      return result as bool;
    } on PlatformException catch (e) {
      throw 'Unable to get isVoiceProcessingBypassed: ${e.message}';
    }
  }

  static Future<void> setIsVoiceProcessingBypassed(bool value) async {
    if (kIsWeb) return;

    try {
      await WebRTC.invokeMethod(
        'setIsVoiceProcessingBypassed',
        <String, dynamic>{"value": value},
      );
    } on PlatformException catch (e) {
      throw 'Unable to set isVoiceProcessingBypassed: ${e.message}';
    }
  }

  static Future<bool> isLocalNoiseSuppressionAvailable() async {
    if (kIsWeb) return false;

    try {
      final result = await WebRTC.invokeMethod(
        'isLocalNoiseSuppressionAvailable',
        <String, dynamic>{},
      );
      return result as bool? ?? false;
    } on PlatformException catch (e) {
      throw 'Unable to get isLocalNoiseSuppressionAvailable: ${e.message}';
    }
  }

  static Future<bool> isLocalNoiseSuppressionEnabled() async {
    if (kIsWeb) return false;

    try {
      final result = await WebRTC.invokeMethod(
        'isLocalNoiseSuppressionEnabled',
        <String, dynamic>{},
      );
      return result as bool? ?? false;
    } on PlatformException catch (e) {
      throw 'Unable to get isLocalNoiseSuppressionEnabled: ${e.message}';
    }
  }

  static Future<void> setLocalNoiseSuppressionEnabled(bool value) async {
    if (kIsWeb) return;

    try {
      await WebRTC.invokeMethod(
        'setLocalNoiseSuppressionEnabled',
        <String, dynamic>{"value": value},
      );
    } on PlatformException catch (e) {
      throw 'Unable to setLocalNoiseSuppressionEnabled: ${e.message}';
    }
  }

  static Future<void> setLocalNoiseSuppressionStrength(int value) async {
    if (kIsWeb) return;

    try {
      await WebRTC.invokeMethod(
        'setLocalNoiseSuppressionStrength',
        <String, dynamic>{"value": value},
      );
    } on PlatformException catch (e) {
      throw 'Unable to setLocalNoiseSuppressionStrength: ${e.message}';
    }
  }

  static Future<void> setLocalVoiceFocusEnabled(bool value) async {
    if (kIsWeb) return;

    try {
      await WebRTC.invokeMethod('setLocalVoiceFocusEnabled', <String, dynamic>{
        "value": value,
      });
    } on PlatformException catch (e) {
      throw 'Unable to setLocalVoiceFocusEnabled: ${e.message}';
    }
  }
}
