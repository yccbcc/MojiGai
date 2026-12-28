//
//  SettingsViewController.m
//  MojiGai
//

#import "SettingsViewController.h"
#import "ReadStyle.h"

#pragma mark - 预览单元格

@interface RSStylePreviewCell : UITableViewCell
@property (nonatomic, strong) UILabel *previewLabel;
- (void)applyPreviewText;
@end

@implementation RSStylePreviewCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        self.backgroundColor = [ReadStyle paperColor];

        UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
        label.numberOfLines = 0;
        label.backgroundColor = [UIColor clearColor];
        [self.contentView addSubview:label];
        self.previewLabel = label;
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.previewLabel.frame = CGRectInset(self.contentView.bounds, 16, 14);
}

// 用当前样式渲染示例段落,让用户在设置页就能看到真实观感
- (void)applyPreviewText {
    CGFloat size = [ReadStyle fontSize];
    NSMutableParagraphStyle *p = [[NSMutableParagraphStyle alloc] init];
    p.lineHeightMultiple = [ReadStyle lineHeightMultiple];
    p.firstLineHeadIndent = size * 2;   // 首行缩进两字,与阅读器保持一致
    p.lineBreakMode = NSLineBreakByCharWrapping;
    p.lineBreakStrategy = NSLineBreakStrategyPushOut;

    NSString *text = @"夜色从窗缝里漏进来，像一层薄薄的灰。他合上手里的册子，忽然听见远处有人在数更声。\n数到第七下，声音就停了。";
    self.previewLabel.attributedText =
        [[NSAttributedString alloc] initWithString:text
                                        attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:size],
        NSForegroundColorAttributeName: [ReadStyle inkColor],
        NSParagraphStyleAttributeName: p
    }];
}

@end

#pragma mark - 设置页

@interface SettingsViewController ()

@property (nonatomic, assign) ReaderTextStyle selectedStyle;

@end

@implementation SettingsViewController

- (instancetype)init {
    return [self initWithStyle:UITableViewStyleInsetGrouped];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"设置";
    self.tableView.backgroundColor = [UIColor systemGroupedBackgroundColor];
    self.selectedStyle = [ReadStyle currentStyle];
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 2;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return section == 0 ? 1 : 3;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return section == 0 ? @"预览" : @"文字样式";
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 0) return nil;
    return @"只影响阅读器正文：所有条目共用同一样式，列表与网页视图不受影响。";
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    return indexPath.section == 0 ? 136 : 56;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0) {
        RSStylePreviewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"preview"];
        if (!cell) {
            cell = [[RSStylePreviewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"preview"];
        }
        [cell applyPreviewText];
        return cell;
    }

    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"style"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"style"];
    }
    ReaderTextStyle style = (ReaderTextStyle)(indexPath.row);
    cell.textLabel.text = [ReadStyle titleForStyle:style];
    cell.detailTextLabel.text = [self detailForStyle:style];
    cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
    cell.accessoryType = (style == self.selectedStyle) ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    cell.tintColor = [UIColor systemBlueColor];
    return cell;
}

// 小 / 中 / 大 对应的具体参数,让选择有据可依
- (NSString *)detailForStyle:(ReaderTextStyle)style {
    NSString *detail = [NSString stringWithFormat:@"%dpt 字号 · %.2f 倍行高 · %dpt 页边距",
                        (int)[ReadStyle fontSizeForStyle:style],
                        [ReadStyle lineHeightMultipleForStyle:style],
                        (int)[ReadStyle sideInsetForStyle:style]];
    if (style == ReaderTextStyleMedium) {
        detail = [detail stringByAppendingString:@"（默认）"];
    }
    return detail;
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section != 1) return;

    ReaderTextStyle style = (ReaderTextStyle)(indexPath.row);
    if (style == self.selectedStyle) return;

    self.selectedStyle = style;
    [ReadStyle setCurrentStyle:style];
    [tableView reloadData];   // 同时刷新勾选状态与预览
}

@end
