#import <React/RCTViewManager.h>

@interface RCT_EXTERN_MODULE (MPVPlayerViewManager, RCTViewManager)

RCT_EXPORT_VIEW_PROPERTY(source, NSDictionary)
RCT_EXPORT_VIEW_PROPERTY(paused, BOOL)
RCT_EXPORT_VIEW_PROPERTY(volume, NSNumber)
RCT_EXPORT_VIEW_PROPERTY(rate, NSNumber)
RCT_EXPORT_VIEW_PROPERTY(audioTrack, NSNumber)
RCT_EXPORT_VIEW_PROPERTY(textTrack, NSNumber)
RCT_EXPORT_VIEW_PROPERTY(resizeMode, NSString)
RCT_EXPORT_VIEW_PROPERTY(subtitleTextColor, NSString)
RCT_EXPORT_VIEW_PROPERTY(subtitleBackgroundColor, NSString)
RCT_EXPORT_VIEW_PROPERTY(subtitleFontSize, NSNumber)
RCT_EXPORT_VIEW_PROPERTY(subtitleBottomOffset, NSNumber)

RCT_EXPORT_VIEW_PROPERTY(onLoad, RCTDirectEventBlock)
RCT_EXPORT_VIEW_PROPERTY(onProgress, RCTDirectEventBlock)
RCT_EXPORT_VIEW_PROPERTY(onEnd, RCTDirectEventBlock)
RCT_EXPORT_VIEW_PROPERTY(onError, RCTDirectEventBlock)
RCT_EXPORT_VIEW_PROPERTY(onAudioTracks, RCTDirectEventBlock)
RCT_EXPORT_VIEW_PROPERTY(onTextTracks, RCTDirectEventBlock)

RCT_EXTERN_METHOD(seek : (nonnull NSNumber *)node time : (nonnull NSNumber *)
                      time)

RCT_EXTERN_METHOD(setAudioTrack : (nonnull NSNumber *)node
                  trackId : (nonnull NSNumber *)trackId)

RCT_EXTERN_METHOD(setTextTrack : (nonnull NSNumber *)node
                  trackId : (nonnull NSNumber *)trackId)

@end
