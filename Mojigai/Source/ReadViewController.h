//
//  ReadViewController.h
//  MojiGai
//
//  Created by zhaohongbin on 2023/8/25.
//  Copyright © 2023 zhaohongbin. All rights reserved.
//

/*
 阅读器页
 滚动式展示已保存的文本条目(按 row 索引定位);版式为固定样式:左右页边距、1.6 倍行高、
 段间距、首行缩进两字,正文占满顶栏以下的全部高度。点击正文切换沉浸式顶栏,
 顶栏内仅有返回与进度滑块(不提供字号/底色调节、无底部工具栏)。
 注:原 UIPageViewController + PageController 的分页实现已移除,后续需要再重写。
 */
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface ReadViewController : UIViewController

/// 对应 Source 数据列表中条目的下标
@property (nonatomic, assign) int row;

@end

NS_ASSUME_NONNULL_END
