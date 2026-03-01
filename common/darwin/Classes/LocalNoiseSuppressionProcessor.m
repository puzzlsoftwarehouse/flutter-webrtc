#import "LocalNoiseSuppressionProcessor.h"

#include <math.h>

@implementation LocalNoiseSuppressionProcessor {
  size_t _channelCount;
  float _noiseFloor;
  float _smoothedGain;
}

- (instancetype)init {
  self = [super init];
  if (self) {
    _enabled = NO;
    _channelCount = 1;
    _noiseFloor = 0.004f;
    _smoothedGain = 1.0f;
  }
  return self;
}

- (void)audioProcessingInitializeWithSampleRate:(size_t)sampleRateHz channels:(size_t)channels {
  _channelCount = channels > 0 ? channels : 1;
  _noiseFloor = 0.004f;
  _smoothedGain = 1.0f;
}

- (void)audioProcessingProcess:(RTC_OBJC_TYPE(RTCAudioBuffer) *)audioBuffer {
  if (!self.enabled) {
    _smoothedGain = 1.0f;
    return;
  }

  const float minimumNoiseFloor = 0.0015f;
  const float thresholdMultiplier = 2.8f;
  const float releaseFactor = 0.992f;
  const float attackFactor = 0.70f;
  const float minimumGain = 0.12f;

  for (size_t channelIndex = 0; channelIndex < _channelCount; channelIndex++) {
    float *channelBuffer = [audioBuffer rawBufferForChannel:channelIndex];
    if (channelBuffer == NULL) {
      continue;
    }

    for (size_t frameIndex = 0; frameIndex < audioBuffer.frames; frameIndex++) {
      const float sample = channelBuffer[frameIndex];
      const float magnitude = fabsf(sample);

      if (magnitude < _noiseFloor) {
        _noiseFloor = (_noiseFloor * 0.96f) + (magnitude * 0.04f);
      } else {
        _noiseFloor = (_noiseFloor * 0.9995f) + (magnitude * 0.0005f);
      }

      if (_noiseFloor < minimumNoiseFloor) {
        _noiseFloor = minimumNoiseFloor;
      }

      const float threshold = fmaxf(_noiseFloor * thresholdMultiplier, 0.006f);
      float targetGain = 1.0f;

      if (magnitude < threshold) {
        const float normalizedLevel = magnitude / threshold;
        targetGain = fmaxf(minimumGain, normalizedLevel * normalizedLevel);
      }

      if (targetGain < _smoothedGain) {
        _smoothedGain = (_smoothedGain * attackFactor) + (targetGain * (1.0f - attackFactor));
      } else {
        _smoothedGain = (_smoothedGain * releaseFactor) + (targetGain * (1.0f - releaseFactor));
      }

      channelBuffer[frameIndex] = sample * _smoothedGain;
    }
  }
}

- (void)audioProcessingRelease {
  _noiseFloor = 0.004f;
  _smoothedGain = 1.0f;
}

@end
