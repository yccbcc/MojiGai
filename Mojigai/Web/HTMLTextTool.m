//
//  HTMLTextTool.m
//  Mojigai
//
//  Created by zhaohongbin on 2026/10/13.
//  Copyright © 2026 zhaohongbin. All rights reserved.
//

#import "HTMLTextTool.h"

// Base64 解码为 UTF-8 明文字符串,失败返回 nil
static NSString *MojiDecodeBase64(NSString *base64) {
    NSData *data = [[NSData alloc] initWithBase64EncodedString:base64 options:0];
    if (!data) return nil;
    return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
}

// 标题类文本归一化:去内层标签、还原常见 HTML 实体、连续空白压成一个空格。
// 结果为空时返回 nil,调用方据此判断「没取到标题」
static NSString *MojiNormalizeTitle(NSString *raw) {
    NSString *text = raw ?: @"";
    if (text.length == 0) return nil;
    NSRegularExpression *tagRegex = [NSRegularExpression regularExpressionWithPattern:@"<[^>]*>" options:0 error:nil];
    if (tagRegex) {
        text = [tagRegex stringByReplacingMatchesInString:text options:0 range:NSMakeRange(0, text.length) withTemplate:@""];
    }
    text = [text stringByReplacingOccurrencesOfString:@"&nbsp;" withString:@" "];
    text = [text stringByReplacingOccurrencesOfString:@"&lt;" withString:@"<"];
    text = [text stringByReplacingOccurrencesOfString:@"&gt;" withString:@">"];
    text = [text stringByReplacingOccurrencesOfString:@"&quot;" withString:@"\""];
    text = [text stringByReplacingOccurrencesOfString:@"&#39;" withString:@"'"];
    text = [text stringByReplacingOccurrencesOfString:@"&amp;" withString:@"&"];

    NSMutableArray<NSString *> *words = [NSMutableArray array];
    for (NSString *word in [text componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]) {
        if (word.length > 0) {
            [words addObject:word];
        }
    }
    if (words.count == 0) return nil;
    return [words componentsJoinedByString:@" "];
}

// 逗号分隔的串(如 keywords="甲,乙,丙")取第一段非空内容
static NSString *MojiFirstSegment(NSString *text) {
    if (text.length == 0) return nil;
    NSArray<NSString *> *parts = [text componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@",，、;；"]];
    for (NSString *part in parts) {
        NSString *trimmed = [part stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (trimmed.length > 0) {
            return trimmed;
        }
    }
    return nil;
}

@implementation HTMLTextTool

+ (NSString *)filterHTML:(NSString *)html{
    NSString *content = html ?: @"";
    //整块去掉脚本/样式/头部/注释(连标签带内容),这些不是页面正文
    NSRegularExpression *regularExpretion=[NSRegularExpression regularExpressionWithPattern:@"<script[\\s\\S]*?</script>|<style[\\s\\S]*?</style>|<noscript[\\s\\S]*?</noscript>|<head[\\s\\S]*?</head>|<!--[\\s\\S]*?-->" options:NSRegularExpressionCaseInsensitive error:nil];
    content=[regularExpretion stringByReplacingMatchesInString:content options:0 range:NSMakeRange(0, content.length) withTemplate:@""];
    
    //块级标签的结束位置换成换行,避免相邻内容粘连成一行
    regularExpretion=[NSRegularExpression regularExpressionWithPattern:@"<br[^>]*>|</(p|div|li|h[1-6]|tr|td|th|section|article|header|footer|ul|ol|table|blockquote)>" options:NSRegularExpressionCaseInsensitive error:nil];
    content=[regularExpretion stringByReplacingMatchesInString:content options:0 range:NSMakeRange(0, content.length) withTemplate:@"\n"];
    
    //剩下的标签全部去掉
    regularExpretion=[NSRegularExpression regularExpressionWithPattern:@"<[^>]*>" options:0 error:nil];
    content=[regularExpretion stringByReplacingMatchesInString:content options:0 range:NSMakeRange(0, content.length) withTemplate:@""];
    
    //还原常见HTML实体(&amp;最后还原,避免二次解码)
    content=[content stringByReplacingOccurrencesOfString:@"&nbsp;" withString:@" "];
    content=[content stringByReplacingOccurrencesOfString:@"&lt;" withString:@"<"];
    content=[content stringByReplacingOccurrencesOfString:@"&gt;" withString:@">"];
    content=[content stringByReplacingOccurrencesOfString:@"&quot;" withString:@"\""];
    content=[content stringByReplacingOccurrencesOfString:@"&#39;" withString:@"'"];
    content=[content stringByReplacingOccurrencesOfString:@"&amp;" withString:@"&"];
    
    //逐行去首尾空白,丢弃空行
    NSMutableArray *marr=[NSMutableArray array];
    for (NSString *line in [content componentsSeparatedByString:@"\n"]) {
        NSString *trimmed = [line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (trimmed.length > 0) {
            [marr addObject:trimmed];
        }
    }
    return  [marr componentsJoinedByString:@"\n"];
}

+ (NSString *)removePromoBlock:(NSString *)text{
    NSString *content = text ?: @"";
    if (content.length == 0) {
        return content;
    }
    // 推广块的首尾标记以 Base64 常量内置,解码后再参与匹配,明文不落在代码与注释里
    NSString *headMark = MojiDecodeBase64(@"5bm/6ICM5ZGK5LmL77ya5peg6ZmQ5Yi25rap5rap");
    NSString *tailMark = MojiDecodeBase64(@"Pj4+5p+l55yL5pu05aSa5biW5Li756S+5Yy65Yqo5oCB");
    if (headMark.length == 0 || tailMark.length == 0) {
        return content;
    }
    // 中间内容惰性匹配跨行,遇到第一个尾标记即停止;尾标记后的省略号允许三个英文点或中文省略号,也没有时同样命中
    NSString *pattern = [NSString stringWithFormat:@"%@[\\s\\S]*?%@(?:\\.{3}|…{1,2})?", headMark, tailMark];
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:pattern options:0 error:nil];
    if (!regex) {
        return content;
    }
    return [regex stringByReplacingMatchesInString:content options:0 range:NSMakeRange(0, content.length) withTemplate:@""];
}

+ (NSArray<NSString *> *)extractM3U8URLsFromHTML:(NSString *)html{
    NSMutableArray<NSString *> *urls = [NSMutableArray array];
    NSError *regexError = nil;
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"src\\s*=\\s*[\"']([^\"']*\\.m3u8[^\"']*)[\"']"
                                                                            options:NSRegularExpressionCaseInsensitive
                                                                              error:&regexError];
    if (!regexError) {
        NSArray<NSTextCheckingResult *> *matches = [regex matchesInString:html
                                                                  options:0
                                                                    range:NSMakeRange(0, html.length)];
        for (NSTextCheckingResult *match in matches) {
            if (match.numberOfRanges >= 2) {
                NSString *src = [html substringWithRange:[match rangeAtIndex:1]];
                // HTML 实体还原：&amp; -> & 等
                src = [src stringByReplacingOccurrencesOfString:@"&amp;" withString:@"&"];
                src = [src stringByReplacingOccurrencesOfString:@"&quot;" withString:@"\""];
                src = [src stringByReplacingOccurrencesOfString:@"&#39;" withString:@"'"];
                src = [src stringByReplacingOccurrencesOfString:@"&lt;" withString:@"<"];
                src = [src stringByReplacingOccurrencesOfString:@"&gt;" withString:@">"];
                if (src.length > 0 && ![urls containsObject:src]) {
                    [urls addObject:src];
                }
            }
        }
    }
    return urls;
}

+ (NSString *)extractPy3H4TitleFromHTML:(NSString *)html{
    NSString *content = html ?: @"";
    if (content.length == 0) {
        return nil;
    }
    // 逐个匹配完整的 h4 元素,拿到「属性串」和「内层内容」两组
    NSRegularExpression *h4Regex = [NSRegularExpression regularExpressionWithPattern:@"<h4\\b([^>]*)>([\\s\\S]*?)</h4>"
                                                                            options:NSRegularExpressionCaseInsensitive
                                                                              error:nil];
    // 从属性串里取 class 的值(单双引号都支持)
    NSRegularExpression *classRegex = [NSRegularExpression regularExpressionWithPattern:@"class\\s*=\\s*[\"']([^\"']*)[\"']"
                                                                               options:NSRegularExpressionCaseInsensitive
                                                                                 error:nil];
    if (!h4Regex || !classRegex) {
        return nil;
    }

    NSArray<NSTextCheckingResult *> *matches = [h4Regex matchesInString:content
                                                               options:0
                                                                 range:NSMakeRange(0, content.length)];
    for (NSTextCheckingResult *match in matches) {
        if (match.numberOfRanges < 3) continue;

        NSString *attributes = [content substringWithRange:[match rangeAtIndex:1]];
        NSTextCheckingResult *classMatch = [classRegex firstMatchInString:attributes
                                                                   options:0
                                                                     range:NSMakeRange(0, attributes.length)];
        if (!classMatch || classMatch.numberOfRanges < 2) continue;

        // class 按空白拆成多个类名,必须完整命中 py-3(排除 py-30、py-3x 这类前缀相同的类)
        NSString *classValue = [attributes substringWithRange:[classMatch rangeAtIndex:1]];
        NSArray<NSString *> *classTokens = [classValue componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (![classTokens containsObject:@"py-3"]) continue;

        // 内层内容去标签、还原实体、压空白,得到单行标题
        NSString *title = MojiNormalizeTitle([content substringWithRange:[match rangeAtIndex:2]]);
        if (title.length > 0) {
            return title;
        }
    }
    return nil;
}

+ (NSString *)metaContentNamed:(NSString *)name inHTML:(NSString *)html{
    NSString *content = html ?: @"";
    if (content.length == 0 || name.length == 0) {
        return nil;
    }
    NSRegularExpression *metaRegex = [NSRegularExpression regularExpressionWithPattern:@"<meta\\b([^>]*)>"
                                                                             options:NSRegularExpressionCaseInsensitive
                                                                               error:nil];
    // name / property 谁写在前面都支持
    NSRegularExpression *keyRegex = [NSRegularExpression regularExpressionWithPattern:@"(?:name|property)\\s*=\\s*[\"']([^\"']*)[\"']"
                                                                             options:NSRegularExpressionCaseInsensitive
                                                                               error:nil];
    NSRegularExpression *contentRegex = [NSRegularExpression regularExpressionWithPattern:@"content\\s*=\\s*[\"']([^\"']*)[\"']"
                                                                                options:NSRegularExpressionCaseInsensitive
                                                                                  error:nil];
    if (!metaRegex || !keyRegex || !contentRegex) {
        return nil;
    }

    NSString *wanted = name.lowercaseString;
    NSArray<NSTextCheckingResult *> *matches = [metaRegex matchesInString:content
                                                                 options:0
                                                                   range:NSMakeRange(0, content.length)];
    for (NSTextCheckingResult *match in matches) {
        if (match.numberOfRanges < 2) continue;
        NSString *attributes = [content substringWithRange:[match rangeAtIndex:1]];

        NSTextCheckingResult *keyMatch = [keyRegex firstMatchInString:attributes options:0 range:NSMakeRange(0, attributes.length)];
        if (!keyMatch || keyMatch.numberOfRanges < 2) continue;
        NSString *keyValue = [[attributes substringWithRange:[keyMatch rangeAtIndex:1]] lowercaseString];
        if (![keyValue isEqualToString:wanted]) continue;

        NSTextCheckingResult *contentMatch = [contentRegex firstMatchInString:attributes options:0 range:NSMakeRange(0, attributes.length)];
        if (!contentMatch || contentMatch.numberOfRanges < 2) continue;

        NSString *value = MojiNormalizeTitle([attributes substringWithRange:[contentMatch rangeAtIndex:1]]);
        if (value.length > 0) {
            return value;
        }
    }
    return nil;
}

+ (NSString *)extractVideoTitleFromHTML:(NSString *)html{
    // 首选 h4(class 含 py-3)的文本
    NSString *title = [self extractPy3H4TitleFromHTML:html];
    if (title.length > 0) {
        return title;
    }
    // 兜底①:meta description 的 content(通常就是视频标题)
    title = [self metaContentNamed:@"description" inHTML:html];
    if (title.length > 0) {
        return title;
    }
    // 兜底②:meta keywords 的 content,取逗号分隔的第一段
    return MojiFirstSegment([self metaContentNamed:@"keywords" inHTML:html]);
}

@end
