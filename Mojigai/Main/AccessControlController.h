//
//  AccessControlController.h
//  MojiGai
//
//  Created by zhaohongbin on 2026/10/15.
//  Copyright © 2026 zhaohongbin. All rights reserved.
//

/*
 门禁页
 每次打开 app 的首屏,中间放时钟;点击时钟输入密码，通过后切换根控制器到 MainController 主页
 */
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface AccessControlController : UIViewController

/// 构建主页(导航壳):MainController + 统一导航栏外观,供门禁通过后及模拟器调试跳过门禁时复用
+ (UIViewController *)mainNavigationController;

@end

NS_ASSUME_NONNULL_END
