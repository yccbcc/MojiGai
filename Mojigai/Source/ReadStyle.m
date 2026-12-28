//
//  ReadStyle.m
//  MojiGai
//

#import "ReadStyle.h"

static NSString *const kReaderTextStyleKey = @"readerTextStyle";

@implementation ReadStyle

+ (ReaderTextStyle)currentStyle {
    NSInteger i = [[NSUserDefaults standardUserDefaults] integerForKey:kReaderTextStyleKey];
    if (i < ReaderTextStyleSmall || i > ReaderTextStyleLarge) {
        return ReaderTextStyleMedium;   // 首次打开默认"中"
    }
    return (ReaderTextStyle)i;
}

+ (void)setCurrentStyle:(ReaderTextStyle)style {
    [[NSUserDefaults standardUserDefaults] setInteger:style forKey:kReaderTextStyleKey];
}

+ (NSString *)titleForStyle:(ReaderTextStyle)style {
    switch (style) {
        case ReaderTextStyleSmall: return @"小";
        case ReaderTextStyleLarge: return @"大";
        case ReaderTextStyleMedium:
        default: return @"中";
    }
}

+ (CGFloat)fontSizeForStyle:(ReaderTextStyle)style {
    switch (style) {
        case ReaderTextStyleSmall:  return 16.0;
        case ReaderTextStyleLarge:  return 21.0;
        case ReaderTextStyleMedium:
        default:                    return 18.0;
    }
}

+ (CGFloat)lineHeightMultipleForStyle:(ReaderTextStyle)style {
    switch (style) {
        case ReaderTextStyleSmall:  return 1.70;
        case ReaderTextStyleLarge:  return 1.85;
        case ReaderTextStyleMedium:
        default:                    return 1.75;
    }
}

+ (CGFloat)sideInsetForStyle:(ReaderTextStyle)style {
    switch (style) {
        case ReaderTextStyleSmall:  return 22.0;
        case ReaderTextStyleLarge:  return 26.0;
        case ReaderTextStyleMedium:
        default:                    return 24.0;
    }
}

+ (CGFloat)fontSize {
    return [self fontSizeForStyle:[self currentStyle]];
}

+ (CGFloat)lineHeightMultiple {
    return [self lineHeightMultipleForStyle:[self currentStyle]];
}

+ (CGFloat)sideInset {
    return [self sideInsetForStyle:[self currentStyle]];
}

+ (UIColor *)paperColor {
    return [UIColor colorWithRed:0.976f green:0.961f blue:0.910f alpha:1.0f];
}

+ (UIColor *)inkColor {
    return [UIColor colorWithRed:0.141f green:0.137f blue:0.129f alpha:1.0f];
}

@end
