#include "local_noise_suppression_processor.h"

#include <algorithm>
#include <cmath>

extern "C" {
#include "rnnoise.h"
}

namespace flutter_webrtc_plugin {

LocalNoiseSuppressionProcessor::LocalNoiseSuppressionProcessor() {}

LocalNoiseSuppressionProcessor::~LocalNoiseSuppressionProcessor() {
  DestroyStates();
}

void LocalNoiseSuppressionProcessor::Initialize(int sample_rate_hz,
                                                int num_channels) {
  sample_rate_hz_ = sample_rate_hz > 0 ? sample_rate_hz : 48000;
  num_channels_ = num_channels > 0 ? num_channels : 1;
  EnsureStates();
}

void LocalNoiseSuppressionProcessor::Process(int num_bands,
                                             int num_frames,
                                             int buffer_size,
                                             float* buffer) {
  if (!enabled_ || buffer == nullptr || num_frames <= 0 || buffer_size <= 0) {
    return;
  }

  if (strength_ == kOff) {
    return;
  }

  if (num_bands != 1 || sample_rate_hz_ != 48000) {
    ApplyFallbackGate(buffer, num_frames, buffer_size);
    return;
  }

  const int channels = (std::max)(1, num_channels_);
  if (buffer_size < num_frames * channels || num_frames != rnnoise_get_frame_size()) {
    ApplyFallbackGate(buffer, num_frames, buffer_size);
    return;
  }

  EnsureStates();
  if (rnnoise_states_.size() < static_cast<size_t>(channels)) {
    ApplyFallbackGate(buffer, num_frames, buffer_size);
    return;
  }

  if (frame_buffer_.size() < static_cast<size_t>(num_frames)) {
    frame_buffer_.resize(static_cast<size_t>(num_frames), 0.0f);
  }

  const float wet_mix = strength_ == kStrong ? 1.0f : 0.65f;
  for (int channel = 0; channel < channels; ++channel) {
    float* channel_data = buffer + (channel * num_frames);
    std::copy(channel_data, channel_data + num_frames, frame_buffer_.begin());
    rnnoise_process_frame(
        rnnoise_states_[channel], frame_buffer_.data(), frame_buffer_.data());

    for (int i = 0; i < num_frames; ++i) {
      float processed =
          (frame_buffer_[i] * wet_mix) + (channel_data[i] * (1.0f - wet_mix));
      if (voice_focus_enabled_) {
        const float abs_value = std::fabs(processed);
        if (abs_value < 0.015f) {
          processed *= 0.25f;
        } else if (abs_value < 0.05f) {
          processed *= 0.65f;
        }
      }
      channel_data[i] = std::clamp(processed, -1.0f, 1.0f);
    }
  }
}

void LocalNoiseSuppressionProcessor::Reset(int new_rate) {
  sample_rate_hz_ = new_rate > 0 ? new_rate : sample_rate_hz_;
  DestroyStates();
  EnsureStates();
}

void LocalNoiseSuppressionProcessor::Release() {
  DestroyStates();
}

void LocalNoiseSuppressionProcessor::set_enabled(bool enabled) {
  enabled_ = enabled;
}

bool LocalNoiseSuppressionProcessor::enabled() const {
  return enabled_;
}

void LocalNoiseSuppressionProcessor::set_strength(Strength strength) {
  strength_ = strength;
}

LocalNoiseSuppressionProcessor::Strength
LocalNoiseSuppressionProcessor::strength() const {
  return strength_;
}

void LocalNoiseSuppressionProcessor::set_voice_focus_enabled(bool enabled) {
  voice_focus_enabled_ = enabled;
}

bool LocalNoiseSuppressionProcessor::voice_focus_enabled() const {
  return voice_focus_enabled_;
}

void LocalNoiseSuppressionProcessor::EnsureStates() {
  const int channels = (std::max)(1, num_channels_);
  if (rnnoise_states_.size() == static_cast<size_t>(channels)) {
    return;
  }
  DestroyStates();
  rnnoise_states_.reserve(static_cast<size_t>(channels));
  for (int i = 0; i < channels; ++i) {
    rnnoise_states_.push_back(rnnoise_create(nullptr));
  }
}

void LocalNoiseSuppressionProcessor::DestroyStates() {
  for (DenoiseState* state : rnnoise_states_) {
    if (state != nullptr) {
      rnnoise_destroy(state);
    }
  }
  rnnoise_states_.clear();
}

void LocalNoiseSuppressionProcessor::ApplyFallbackGate(float* buffer,
                                                       int num_frames,
                                                       int buffer_size) {
  if (buffer == nullptr || num_frames <= 0 || buffer_size <= 0) {
    return;
  }

  const int channels = (std::max)(1, num_channels_);
  if (buffer_size < (num_frames * channels)) {
    return;
  }

  const float minimum_gain = strength_ == kStrong ? 0.08f : 0.15f;
  const float voice_floor = voice_focus_enabled_ ? 0.02f : 0.008f;
  const float threshold = strength_ == kStrong ? 0.030f : 0.022f;

  for (int channel = 0; channel < channels; ++channel) {
    float* channel_data = buffer + (channel * num_frames);
    for (int i = 0; i < num_frames; ++i) {
      const float sample = channel_data[i];
      const float magnitude = std::fabs(sample);

      if (magnitude < voice_floor) {
        channel_data[i] = sample * minimum_gain;
        continue;
      }

      if (magnitude < threshold) {
        const float normalized = magnitude / threshold;
        const float gain =
            minimum_gain + ((1.0f - minimum_gain) * normalized * normalized);
        channel_data[i] = sample * gain;
      }
    }
  }
}

}  // namespace flutter_webrtc_plugin
