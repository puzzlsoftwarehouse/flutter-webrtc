#import "LocalNoiseSuppressionProcessor.h"
#include "../../third_party/rnnoise_legacy/src/rnnoise.h"
#include "../../third_party/rnnoise_legacy/src/kiss_fft.c"
#include "../../third_party/rnnoise_legacy/src/celt_lpc.c"
#include "../../third_party/rnnoise_legacy/src/pitch.c"
#include "../../third_party/rnnoise_legacy/src/rnn_data.c"
#include "../../third_party/rnnoise_legacy/src/rnn.c"
#include "../../third_party/rnnoise_legacy/src/denoise.c"
#include <math.h>

static const float kRNNoisePcmScale = 32768.0f;
static const float kRNNoiseInversePcmScale = 1.0f / 32768.0f;

@implementation LocalNoiseSuppressionProcessor {
  size_t _channelCount;
  size_t _sampleRateHz;
  NSMutableArray<NSValue*>* _states;
}

- (instancetype)init {
  self = [super init];
  if (self) {
    _enabled = NO;
    _strength = LocalNoiseSuppressionStrengthStandard;
    _voiceFocusEnabled = NO;
    _channelCount = 1;
    _sampleRateHz = 48000;
    _states = [[NSMutableArray<NSValue*> alloc] init];
  }
  return self;
}

- (void)audioProcessingInitializeWithSampleRate:(size_t)sampleRateHz channels:(size_t)channels {
  _channelCount = channels > 0 ? channels : 1;
  _sampleRateHz = sampleRateHz > 0 ? sampleRateHz : 48000;
  [self audioProcessingRelease];
  for (size_t channelIndex = 0; channelIndex < _channelCount; channelIndex++) {
    DenoiseState* state = rnnoise_create(NULL);
    if (state != NULL) {
      [_states addObject:[NSValue valueWithPointer:state]];
    }
  }
}

- (void)audioProcessingProcess:(RTC_OBJC_TYPE(RTCAudioBuffer) *)audioBuffer {
  if (!self.enabled) {
    return;
  }

  if (self.strength == LocalNoiseSuppressionStrengthOff) {
    return;
  }

  if (_sampleRateHz != 48000) {
    return;
  }

  const int frameSize = rnnoise_get_frame_size();
  if ((int)audioBuffer.frames != frameSize) {
    return;
  }

  for (size_t channelIndex = 0; channelIndex < _channelCount; channelIndex++) {
    if (channelIndex >= _states.count) {
      break;
    }

    float *channelBuffer = [audioBuffer rawBufferForChannel:channelIndex];
    if (channelBuffer == NULL) {
      continue;
    }

    DenoiseState* state = (DenoiseState*)[_states[channelIndex] pointerValue];
    float inputFrame[480];
    float outputFrame[480];
    float dryFrame[480];

    for (int frameIndex = 0; frameIndex < frameSize; frameIndex++) {
      dryFrame[frameIndex] = channelBuffer[frameIndex];
      inputFrame[frameIndex] = channelBuffer[frameIndex] * kRNNoisePcmScale;
    }

    float voiceProbability = rnnoise_process_frame(state, outputFrame, inputFrame);
    float wetMix = self.strength == LocalNoiseSuppressionStrengthStrong ? 1.0f : 0.82f;
    float focusAttenuation = 1.0f;
    float voiceBoost = 1.0f;

    if (self.voiceFocusEnabled) {
      float clampedVoiceProbability = fmaxf(0.0f, fminf(voiceProbability, 1.0f));
      focusAttenuation = 0.55f + (0.45f * clampedVoiceProbability);
      voiceBoost = 0.96f + (0.12f * clampedVoiceProbability);
    }

    for (int frameIndex = 0; frameIndex < frameSize; frameIndex++) {
      float processedSample = outputFrame[frameIndex] * kRNNoiseInversePcmScale;
      float mixedSample =
          (processedSample * wetMix) + (dryFrame[frameIndex] * (1.0f - wetMix));

      if (self.strength == LocalNoiseSuppressionStrengthStrong) {
        mixedSample *= self.voiceFocusEnabled ? focusAttenuation : 0.9f;
      } else if (self.voiceFocusEnabled) {
        mixedSample *= focusAttenuation;
      }

      channelBuffer[frameIndex] = mixedSample * voiceBoost;
    }
  }
}

- (void)audioProcessingRelease {
  for (NSValue* stateValue in _states) {
    DenoiseState* state = (DenoiseState*)stateValue.pointerValue;
    if (state != NULL) {
      rnnoise_destroy(state);
    }
  }
  [_states removeAllObjects];
}

@end
