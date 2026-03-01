#import "AudioManager.h"
#import "AudioProcessingAdapter.h"
#import "LocalNoiseSuppressionProcessor.h"

@implementation AudioManager {
  RTCDefaultAudioProcessingModule* _audioProcessingModule;
  AudioProcessingAdapter* _capturePostProcessingAdapter;
  AudioProcessingAdapter* _renderPreProcessingAdapter;
  LocalNoiseSuppressionProcessor* _localNoiseSuppressionProcessor;
}

@synthesize capturePostProcessingAdapter = _capturePostProcessingAdapter;
@synthesize renderPreProcessingAdapter = _renderPreProcessingAdapter;
@synthesize audioProcessingModule = _audioProcessingModule;
@synthesize localNoiseSuppressionProcessor = _localNoiseSuppressionProcessor;

+ (instancetype)sharedInstance {
  static dispatch_once_t onceToken;
  static AudioManager* sharedInstance = nil;
  dispatch_once(&onceToken, ^{
    sharedInstance = [[self alloc] init];
  });
  return sharedInstance;
}

- (instancetype)init {
  if (self = [super init]) {
    _audioProcessingModule = [[RTCDefaultAudioProcessingModule alloc] init];
    _capturePostProcessingAdapter = [[AudioProcessingAdapter alloc] init];
    _renderPreProcessingAdapter = [[AudioProcessingAdapter alloc] init];
    _localNoiseSuppressionProcessor = [[LocalNoiseSuppressionProcessor alloc] init];
    _audioProcessingModule.capturePostProcessingDelegate = _capturePostProcessingAdapter;
    _audioProcessingModule.renderPreProcessingDelegate = _renderPreProcessingAdapter;
    [_capturePostProcessingAdapter addProcessing:_localNoiseSuppressionProcessor];
  }
  return self;
}

- (void)addLocalAudioRenderer:(nonnull id<RTCAudioRenderer>)renderer {
  [_capturePostProcessingAdapter addAudioRenderer:renderer];
}

- (void)removeLocalAudioRenderer:(nonnull id<RTCAudioRenderer>)renderer {
  [_capturePostProcessingAdapter removeAudioRenderer:renderer];
}

- (void)addRemoteAudioSink:(nonnull id<RTCAudioRenderer>)sink {
  [_renderPreProcessingAdapter addAudioRenderer:sink];
}

- (void)removeRemoteAudioSink:(nonnull id<RTCAudioRenderer>)sink {
  [_renderPreProcessingAdapter removeAudioRenderer:sink];
}

- (BOOL)isLocalNoiseSuppressionAvailable {
  return YES;
}

- (BOOL)isLocalNoiseSuppressionEnabled {
  return _localNoiseSuppressionProcessor.enabled;
}

- (void)setLocalNoiseSuppressionEnabled:(BOOL)enabled {
  _localNoiseSuppressionProcessor.enabled = enabled;
}

- (void)setLocalNoiseSuppressionStrength:(NSInteger)strength {
  _localNoiseSuppressionProcessor.strength = (LocalNoiseSuppressionStrength)strength;
}

- (void)setLocalVoiceFocusEnabled:(BOOL)enabled {
  _localNoiseSuppressionProcessor.voiceFocusEnabled = enabled;
}

@end
