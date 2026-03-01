#import <Foundation/Foundation.h>
#import <WebRTC/WebRTC.h>
#import "AudioProcessingAdapter.h"

@class LocalNoiseSuppressionProcessor;

@interface AudioManager : NSObject

@property(nonatomic, strong) RTCDefaultAudioProcessingModule* _Nonnull audioProcessingModule;

@property(nonatomic, strong) AudioProcessingAdapter* _Nonnull capturePostProcessingAdapter;

@property(nonatomic, strong) AudioProcessingAdapter* _Nonnull renderPreProcessingAdapter;

@property(nonatomic, strong) LocalNoiseSuppressionProcessor* _Nonnull localNoiseSuppressionProcessor;

+ (_Nonnull instancetype)sharedInstance;

- (void)addLocalAudioRenderer:(nonnull id<RTCAudioRenderer>)renderer;

- (void)removeLocalAudioRenderer:(nonnull id<RTCAudioRenderer>)renderer;

- (BOOL)isLocalNoiseSuppressionAvailable;

- (BOOL)isLocalNoiseSuppressionEnabled;

- (void)setLocalNoiseSuppressionEnabled:(BOOL)enabled;

- (void)setLocalNoiseSuppressionStrength:(NSInteger)strength;

- (void)setLocalVoiceFocusEnabled:(BOOL)enabled;

@end
