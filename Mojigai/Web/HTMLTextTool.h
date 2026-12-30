//
//  HTMLTextTool.h
//  Mojigai
//
//  Created by zhaohongbin on 2026/10/13.
//  Copyright © 2026 zhaohongbin. All rights reserved.
//

/*
 网页 HTML 处理工具
 把网页 HTML 清洗成纯文本；从 HTML 中提取 m3u8 视频地址；过滤正文里的推广块
 */

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface HTMLTextTool : NSObject

/// 把网页 HTML 清洗成纯文本:整块去掉脚本/样式/注释,块级标签转换行,剩余标签去掉,还原常见 HTML 实体,逐行去首尾空白
+ (NSString *)filterHTML:(NSString *)html;

/// 用正则从 HTML 中提取 video/source 标签 src 里含 .m3u8 的地址(已还原 HTML 实体,结果去重)
+ (NSArray<NSString *> *)extractM3U8URLsFromHTML:(NSString *)html;

/// 用正则从 HTML 中提取第一个 class 值里含 py-3 的 h4 标签文本(如 <h4 class="container-title py-3 mb-0">名称</h4>),
/// 用于给下载后的 mp4 命名。内层标签去掉、HTML 实体还原、连续空白压成一个空格;找不到返回 nil
+ (nullable NSString *)extractPy3H4TitleFromHTML:(NSString *)html;

/// 取指定 name(或 property)的 meta 标签 content 内容,如 <meta name="description" content="名称">
/// 已去标签、还原 HTML 实体、压空白;找不到返回 nil
+ (nullable NSString *)metaContentNamed:(NSString *)name inHTML:(NSString *)html;

/// 取网页里的视频名,按优先级依次尝试:h4(class 含 py-3)文本 → meta description → meta keywords(取第一段)。
/// 都取不到返回 nil,调用方回退为时间戳命名
+ (nullable NSString *)extractVideoTitleFromHTML:(NSString *)html;

/// 去掉正文中的推广块:按推广块的首尾标记整段删除(标记以 Base64 常量内置,解码后参与匹配)
+ (NSString *)removePromoBlock:(NSString *)text;

@end

NS_ASSUME_NONNULL_END
