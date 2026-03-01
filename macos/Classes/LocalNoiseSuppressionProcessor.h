#import <Foundation/Foundation.h>
#import "AudioProcessingAdapter.h"

typedef NS_ENUM(NSInteger, LocalNoiseSuppressionStrength) {
  LocalNoiseSuppressionStrengthOff = 0,
  LocalNoiseSuppressionStrengthStandard = 1,
  LocalNoiseSuppressionStrengthStrong = 2,
};

@interface LocalNoiseSuppressionProcessor : NSObject <ExternalAudioProcessingDelegate>

@property(nonatomic, assign, getter=isEnabled) BOOL enabled;
@property(nonatomic, assign) LocalNoiseSuppressionStrength strength;
@property(nonatomic, assign, getter=isVoiceFocusEnabled) BOOL voiceFocusEnabled;

- (instancetype)init;

@end
