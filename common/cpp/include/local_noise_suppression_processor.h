#ifndef LOCAL_NOISE_SUPPRESSION_PROCESSOR_HXX
#define LOCAL_NOISE_SUPPRESSION_PROCESSOR_HXX

#include <vector>

#include "rtc_audio_processing.h"

struct DenoiseState;

namespace flutter_webrtc_plugin {

class LocalNoiseSuppressionProcessor
    : public libwebrtc::RTCAudioProcessing::CustomProcessing {
 public:
  enum Strength {
    kOff = 0,
    kStandard = 1,
    kStrong = 2,
  };

 public:
  LocalNoiseSuppressionProcessor();
  ~LocalNoiseSuppressionProcessor() override;

  void Initialize(int sample_rate_hz, int num_channels) override;
  void Process(int num_bands,
               int num_frames,
               int buffer_size,
               float* buffer) override;
  void Reset(int new_rate) override;
  void Release() override;

  void set_enabled(bool enabled);
  bool enabled() const;

  void set_strength(Strength strength);
  Strength strength() const;

  void set_voice_focus_enabled(bool enabled);
  bool voice_focus_enabled() const;

 private:
  void EnsureStates();
  void DestroyStates();
  void ApplyFallbackGate(float* buffer, int num_frames, int buffer_size);

 private:
  bool enabled_ = false;
  Strength strength_ = kStandard;
  bool voice_focus_enabled_ = false;
  int sample_rate_hz_ = 48000;
  int num_channels_ = 1;
  std::vector<DenoiseState*> rnnoise_states_;
  std::vector<float> frame_buffer_;
};

}  // namespace flutter_webrtc_plugin

#endif  // LOCAL_NOISE_SUPPRESSION_PROCESSOR_HXX
