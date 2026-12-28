//
//  ReadStyle.h
//  MojiGai
//

/*
 阅读器文字样式预设(小/中/大)
 三档参数取自成熟阅读器的常见默认值:字号递增、行高随字号略放大、左右页边距同步微调;
 首行缩进始终为两个字、段间距为 0。选择结果存 NSUserDefaults,首次打开默认"中"。
 */
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, ReaderTextStyle) {
    ReaderTextStyleSmall  = 0,   // 小
    ReaderTextStyleMedium = 1,   // 中(默认)
    ReaderTextStyleLarge  = 2    // 大
};

@interface ReadStyle : NSObject

/// 当前样式;未设置或越界时返回"中"
+ (ReaderTextStyle)currentStyle;
+ (void)setCurrentStyle:(ReaderTextStyle)style;

/// 样式名(小/中/大)
+ (NSString *)titleForStyle:(ReaderTextStyle)style;

/// 版式参数(按样式)
+ (CGFloat)fontSizeForStyle:(ReaderTextStyle)style;
+ (CGFloat)lineHeightMultipleForStyle:(ReaderTextStyle)style;
+ (CGFloat)sideInsetForStyle:(ReaderTextStyle)style;

/// 当前样式的版式参数(便捷入口)
+ (CGFloat)fontSize;
+ (CGFloat)lineHeightMultiple;
+ (CGFloat)sideInset;

/// 统一的纸面底色 / 正文墨色
+ (UIColor *)paperColor;
+ (UIColor *)inkColor;

@end

NS_ASSUME_NONNULL_END
