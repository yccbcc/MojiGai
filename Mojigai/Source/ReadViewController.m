//
//  ReadViewController.m
//  MojiGai
//
//  Created by zhaohongbin on 2023/8/25.
//  Copyright © 2023 zhaohongbin. All rights reserved.
//

#import "ReadViewController.h"
#import "TxtStore.h"
#import "ReadStyle.h"

/*
 阅读器(滚动式)
 版式:左右 24pt 页边距、约 1.6 倍行高、段间距、首行缩进两字、微字距;字号与底色固定,
 不再提供调节。正文占满顶栏以下的全部高度,不加标题、不加底部工具条。
 控制层:点击正文切换沉浸,顶部毛玻璃栏只有返回箭头 + 进度滑块。
 注:原 UIPageViewController + PageController 分页实现已移除,后续需要再重写。
 */

#pragma mark - 版式常量

static const CGFloat kReaderTopGap      = 12.0;   // 正文与顶栏的间距
static const CGFloat kReaderBottomGap   = 16.0;   // 正文与底部的间距
static const CGFloat kReaderNavHeight   = 44.0;

// 版式(左右页边距、字号、行高)由设置页的"文字样式"决定,见 ReadStyle

@interface ReadViewController () <UIGestureRecognizerDelegate, UITextViewDelegate>

@property (nonatomic, strong) NSMutableArray *udData;
@property (nonatomic, strong) NSMutableDictionary *oriDict;

@property (nonatomic, strong) UITextView *textView;
@property (nonatomic, strong) UIVisualEffectView *navBar;
@property (nonatomic, strong) UISlider *readerSlider;

@property (nonatomic, assign) BOOL chromeVisible;
@property (nonatomic, assign) CFTimeInterval lastSliderUpdate;   // 进度条回调节流时间戳
@property (nonatomic, assign) BOOL restoredPosition;                 // 是否已完成首次阅读位置恢复

@end

@implementation ReadViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [self bgColor];

    [self.view addSubview:self.textView];
    [self reloadText];

    [self configNavigationBar];
    [self setupTapGesture];

    [self setChromeVisible:YES animated:NO];

    // 首帧先隐藏正文与顶栏,等阅读位置恢复后再显示,避免"从顶部跳到上次位置"
    self.textView.alpha = 0.0;
    self.navBar.alpha = 0.0;
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self revealAfterRestoreIfNeeded];   // 兜底:正常情况下早在布局阶段已恢复
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGFloat top = self.view.safeAreaInsets.top;
    CGFloat bottom = self.view.safeAreaInsets.bottom;

    // 顶栏:刘海区 + 44pt,只有返回箭头和进度滑块
    CGFloat navH = top + kReaderNavHeight;
    self.navBar.frame = CGRectMake(0, 0, w, navH);
    UIButton *backBtn = [self.navBar.contentView viewWithTag:2010];
    backBtn.frame = CGRectMake(6, top, 44, kReaderNavHeight);
    self.readerSlider.frame = CGRectMake(50, top, w - 50 - 16, kReaderNavHeight);

    // 正文:顶栏下方到安全区底部,占满整个高度
    CGFloat textY = top + kReaderNavHeight + kReaderTopGap;
    CGFloat textH = h - textY - bottom - kReaderBottomGap;
    CGFloat sideInset = [ReadStyle sideInset];
    self.textView.frame = CGRectMake(sideInset, textY,
                                     w - sideInset * 2,
                                     MAX(textH, 80));

    // 帧尺寸定下来之后再恢复位置并显示,此时还没上屏
    [self revealAfterRestoreIfNeeded];
}

// 首次恢复阅读位置 + 淡入。必须在正文排版区域确定后执行,否则 contentSize 还是旧布局
- (void)revealAfterRestoreIfNeeded {
    if (self.restoredPosition) return;
    // 版面尚未算完(有内容但 contentSize 还没出来)时留给下一次布局;
    // 短内容没有可滚动高度属于正常情况,不能因此一直不显示
    if (self.textView.text.length > 0 && self.textView.contentSize.height <= 0) return;

    [self.textView.layoutManager ensureLayoutForTextContainer:self.textView.textContainer];
    [self.textView layoutIfNeeded];
    [self restoreReadingPosition];

    self.restoredPosition = YES;
    [UIView animateWithDuration:0.12 animations:^{
        self.textView.alpha = 1.0;
        self.navBar.alpha = self.chromeVisible ? 1.0 : 0.0;
    }];
}

#pragma mark - 正文排版

- (UITextView *)textView {
    if (!_textView) {
        _textView = [[UITextView alloc] initWithFrame:CGRectZero];
        _textView.editable = NO;
        _textView.selectable = YES;          // 允许选中/复制
        _textView.scrollEnabled = YES;
        _textView.alwaysBounceVertical = YES;
        _textView.showsVerticalScrollIndicator = NO;
        _textView.backgroundColor = [self bgColor];
        _textView.textColor = [self textColor];
        _textView.textContainerInset = UIEdgeInsetsZero;
        _textView.textContainer.lineFragmentPadding = 0;
        _textView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
        _textView.delegate = self;   // 滚动回调经 UITextViewDelegate(UIScrollViewDelegate) 转发到本类
    }
    return _textView;
}

- (UIColor *)bgColor {
    return [ReadStyle paperColor];
}

- (UIColor *)textColor {
    return [ReadStyle inkColor];
}

- (NSDictionary *)textAttributes {
    CGFloat size = [ReadStyle fontSize];
    NSMutableParagraphStyle *p = [[NSMutableParagraphStyle alloc] init];
    p.lineHeightMultiple = [ReadStyle lineHeightMultiple];   // 总行高 = 字号 x 倍数,段落间距保持为 0
    p.paragraphSpacing = 0;
    p.firstLineHeadIndent = size * 2;           // 首行缩进两字
    p.headIndent = 0;
    p.alignment = NSTextAlignmentLeft;          // 中文左对齐是主流(两端对齐在 CJK 下易出现字距不均)
    p.lineBreakMode = NSLineBreakByCharWrapping;         // 中文按字断行,避免英文式断词
    p.lineBreakStrategy = NSLineBreakStrategyPushOut;    // 行末标点尽量推挤出去,近似"避头尾"
    return @{
        NSFontAttributeName: [UIFont systemFontOfSize:size],  // 中文环境下即苹方
        NSParagraphStyleAttributeName: p                       // 正文字距保持 0,与主流阅读器一致
    };
}

- (void)reloadText {
    NSString *text = [self curOriginString] ?: @"";
    NSAttributedString *attr = [[NSAttributedString alloc] initWithString:text attributes:[self textAttributes]];
    self.textView.attributedText = attr;
    self.textView.textColor = [self textColor];
    [self.textView.layoutManager ensureLayoutForTextContainer:self.textView.textContainer];
    [self.textView layoutIfNeeded];
}

- (CGFloat)maxOffsetSpan {
    CGFloat span = self.textView.contentSize.height - self.textView.bounds.size.height;
    return span > 0 ? span : 0;
}

- (CGFloat)currentRatio {
    CGFloat span = [self maxOffsetSpan];
    if (span <= 0) return 0;
    return MAX(0, MIN(1, self.textView.contentOffset.y / span));
}

- (void)restoreReadingPosition {
    CGFloat span = [self maxOffsetSpan];
    if (span <= 0) return;
    CGFloat off = [self curOffSet];
    if (off <= 0) {
        // 兼容旧的分页模式条目:只有 sliderValue 时按比例换算
        CGFloat ratio = [self curSliderValue];
        if (ratio > 0) off = ratio * span;
    }
    off = MAX(0, MIN(off, span));
    [self.textView setContentOffset:CGPointMake(0, off) animated:NO];
    self.readerSlider.value = [self currentRatio];
}

#pragma mark - 滚动 / 进度

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    if (self.readerSlider.isTracking) return;

    // 节流:限制到约 10 次/秒,减少高频写值
    CFTimeInterval now = CACurrentMediaTime();
    if (now - self.lastSliderUpdate < 1.0 / 10.0) return;
    self.lastSliderUpdate = now;

    // 抖动根源是亚像素:浮点比例每帧都在变,拇指按像素取整后就会左右来回跳 1px。
    // 这里把比例对齐到滑块可走行程的整像素档位,只有真正翻过 1pt 才更新一次。
    CGFloat travel = MAX(CGRectGetWidth(self.readerSlider.bounds) - 14.0, 1.0);   // 扣掉拇指直径
    CGFloat ratio = [self currentRatio];
    CGFloat quantized = round(ratio * travel) / travel;
    if (fabs(quantized - self.readerSlider.value) > 0.5 / travel) {
        self.readerSlider.value = quantized;
    }
}

- (void)scrollViewDidEndDragging:(UIScrollView *)scrollView willDecelerate:(BOOL)decelerate {
    if (!decelerate) [self syncSliderToCurrentPosition];
}

- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView {
    [self syncSliderToCurrentPosition];
}

// 滚动停止后把滑块落到精确位置,避免停在档位之间
- (void)syncSliderToCurrentPosition {
    self.lastSliderUpdate = 0;
    CGFloat travel = MAX(CGRectGetWidth(self.readerSlider.bounds) - 14.0, 1.0);
    CGFloat ratio = [self currentRatio];
    self.readerSlider.value = round(ratio * travel) / travel;
}

- (void)pressSlider:(UISlider *)slider {
    CGFloat span = [self maxOffsetSpan];
    if (span > 0) {
        [self.textView setContentOffset:CGPointMake(0, span * slider.value) animated:NO];
    }
}

#pragma mark - Data

- (NSMutableArray *)udData {
    if (!_udData) {
        NSArray *saved = [[NSUserDefaults standardUserDefaults] valueForKey:@"names"];
        _udData = ([saved isKindOfClass:[NSArray class]]) ? [saved mutableCopy] : [NSMutableArray array];
    }
    return _udData;
}

- (NSMutableDictionary *)oriDict {
    if (!_oriDict) {
        // 越界判空:Source 列表变化/条目被删时 row 可能失效,返回 nil 避免崩溃
        if (self.row < 0 || self.row >= self.udData.count) {
            return nil;
        }
        _oriDict = [self.udData[self.row] mutableCopy];
    }
    return _oriDict;
}

- (NSString *)curOriginString {
    return [TxtStore readValueForEntry:self.oriDict] ?: @"";
}

- (CGFloat)curOffSet {
    return [self.oriDict[@"offsety"] floatValue];
}

- (CGFloat)curSliderValue {
    return [self.oriDict[@"sliderValue"] floatValue];
}

// 写回当前条目(通用)
- (void)persistCurrentDict {
    if (!self.oriDict || self.row < 0 || self.row >= self.udData.count) return;
    [self.udData removeObjectAtIndex:self.row];
    [self.udData insertObject:self.oriDict atIndex:self.row];
    [[NSUserDefaults standardUserDefaults] setObject:self.udData forKey:@"names"];
}

// 退出时保存:偏移量 + 进度比例
- (void)saveCurrentProgress {
    if (!self.oriDict) return;
    self.oriDict[@"offsety"] = [NSString stringWithFormat:@"%f", self.textView.contentOffset.y];
    self.oriDict[@"sliderValue"] = [NSString stringWithFormat:@"%f", self.readerSlider.value];
    [self persistCurrentDict];
}

#pragma mark - UI

- (void)configNavigationBar {
    UIVisualEffectView *nav = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialLight]];
    [self.view addSubview:nav];
    self.navBar = nav;

    UIButton *backBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    backBtn.tag = 2010;
    backBtn.tintColor = [self textColor];
    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:17 weight:UIImageSymbolWeightSemibold];
    UIImage *chevron = [[UIImage systemImageNamed:@"chevron.left" withConfiguration:cfg] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    [backBtn setImage:chevron forState:UIControlStateNormal];
    [backBtn addTarget:self action:@selector(back) forControlEvents:UIControlEventTouchUpInside];
    [nav.contentView addSubview:backBtn];

    // 进度滑块:占用原"标题"位置,极简轨道 + 小圆点
    UISlider *slider = [[UISlider alloc] initWithFrame:CGRectZero];
    slider.minimumValue = 0;
    slider.maximumValue = 1;
    slider.minimumTrackTintColor = [[self textColor] colorWithAlphaComponent:0.55f];
    slider.maximumTrackTintColor = [[self textColor] colorWithAlphaComponent:0.12f];
    [slider setThumbImage:[self thumbImageWithDiameter:14] forState:UIControlStateNormal];
    [slider setThumbImage:[self thumbImageWithDiameter:14] forState:UIControlStateHighlighted];
    [slider addTarget:self action:@selector(pressSlider:) forControlEvents:UIControlEventValueChanged];
    [nav.contentView addSubview:slider];
    self.readerSlider = slider;
}

- (UIImage *)thumbImageWithDiameter:(CGFloat)d {
    CGRect rect = CGRectMake(0, 0, d, d);
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:rect.size];
    UIColor *fill = [self textColor];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        CGContextRef c = ctx.CGContext;
        [fill setFill];
        CGContextFillEllipseInRect(c, CGRectInset(rect, 1, 1));
    }];
}

#pragma mark - 点击切换控制层(沉浸式)

- (void)setupTapGesture {
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(toggleChrome)];
    tap.cancelsTouchesInView = NO;
    tap.delegate = self;
    [self.view addGestureRecognizer:tap];
}

// 顶栏上的控件直接响应;顶栏空白处也不触发显隐
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
    UIView *v = touch.view;
    if ([v isKindOfClass:[UIControl class]]) return NO;
    if ([v isDescendantOfView:self.navBar]) return NO;
    return YES;
}

- (void)toggleChrome {
    [self setChromeVisible:!self.chromeVisible animated:YES];
}

- (void)setChromeVisible:(BOOL)visible animated:(BOOL)animated {
    self.chromeVisible = visible;
    if (visible) {
        self.navBar.hidden = NO;
    }
    void (^anim)(void) = ^{
        self.navBar.alpha = visible ? 1.0 : 0.0;
    };
    void (^done)(BOOL) = ^(BOOL finished) {
        if (!visible) {
            self.navBar.hidden = YES;
        }
    };
    if (animated) {
        [UIView animateWithDuration:0.25 delay:0 options:UIViewAnimationOptionCurveEaseOut
                         animations:anim completion:done];
    } else {
        anim();
        done(YES);
    }
    [self setNeedsUpdateOfHomeIndicatorAutoHidden];
}

#pragma mark - Actions

- (void)back {
    [self saveCurrentProgress];
    [self dismissViewControllerAnimated:YES completion:nil];
}

#pragma mark - 系统外观

- (UIStatusBarStyle)preferredStatusBarStyle {
    return UIStatusBarStyleDarkContent;
}

- (BOOL)prefersHomeIndicatorAutoHidden {
    return !self.chromeVisible;
}

@end
