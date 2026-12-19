// PVZHook.dylib — PvZ 3.19.0 运行时数值面板
// 关键约束(实测): 植物表 __DATA/__data, vm 0x103ace5c0, stride 0x30, 53 项
//   与原版 PvZ PlantDefinition 一致(已对照 3.19.0 二进制核实):
//   +0x10 动画类型(勿改, 改了贴图崩) +0x14 卡片序号 +0x18 阳光 +0x1C 冷却(厘秒) +0x20 子类 +0x24 攻击/产出间隔 +0x28 名称指针
//   生命值不在表里, 由植物初始化代码写入 Plant+0x54
// 冷却为 0 会 fdiv 除零 -> inf -> 转 int 越界 -> PAC 崩溃, 所以冷却下限 1

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <QuartzCore/QuartzCore.h>
#include <dlfcn.h>
#include <mach-o/dyld.h>
#include <mach-o/getsect.h>
#include <errno.h>
#include <stdint.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>

#define LOGP "/tmp/PVZHook.log"

static void plog(NSString *fmt, ...) {
    va_list ap; va_start(ap, fmt);
    NSString *s = [[NSString alloc] initWithFormat:fmt arguments:ap];
    va_end(ap);
    FILE *f = fopen(LOGP, "a");
    if (f) { fprintf(f, "%s\n", s.UTF8String); fflush(f); fclose(f); }
}

static const uint32_t TABLE_OFF = 0x3ace5c0;
static const uint32_t STRIDE    = 0x30;
static const int      COUNT     = 53;
enum { ORIGINAL_TABLE_BYTES = 53 * 0x30 };

static int gSun = -1;   // -1 = 原版
static int gHP = -1;
static int gAtk = -1;
static int gCd = -1;   // 停用: 改档位会让卡片卡死
static BOOL gEnabled = YES;

static uint8_t gOriginalTable[ORIGINAL_TABLE_BYTES];
static BOOL gHasOriginalTable = NO;

static uint32_t read_u32(const void *base, size_t offset) {
    uint32_t value = 0;
    memcpy(&value, (const uint8_t *)base + offset, sizeof(value));
    return value;
}

static void write_u32(void *base, size_t offset, uint32_t value) {
    memcpy((uint8_t *)base + offset, &value, sizeof(value));
}

static uint32_t value_from_backup(int rowIndex, size_t offset) {
    return read_u32(gOriginalTable + (size_t)rowIndex * STRIDE, offset);
}

// 冷却档是枚举/索引, 只能用游戏自己表里出现过的值 (写 1 会跳到野指针崩溃)
static uint32_t gCdTiers[64];
static int gCdTierCount = 0;

static void compute_cd_tiers(const uint8_t *table) {
    gCdTierCount = 0;
    for (int i = 0; i < 53; i++) {
        const uint8_t *row = table + (size_t)i * 0x30;
        if (*(const uint32_t *)row >= 53u) continue;
        uint32_t v = *(const uint32_t *)(row + 0x10);
        BOOL seen = NO;
        for (int k = 0; k < gCdTierCount; k++) if (gCdTiers[k] == v) { seen = YES; break; }
        if (!seen && gCdTierCount < 64) gCdTiers[gCdTierCount++] = v;
    }
    // 升序
    for (int a = 0; a < gCdTierCount; a++)
        for (int b = a + 1; b < gCdTierCount; b++)
            if (gCdTiers[b] < gCdTiers[a]) { uint32_t t = gCdTiers[a]; gCdTiers[a] = gCdTiers[b]; gCdTiers[b] = t; }
}

static int cd_tier_index(uint32_t v) {
    for (int k = 0; k < gCdTierCount; k++) if (gCdTiers[k] == v) return k;
    return 0;
}

// 攻击间隔: gAtk 表示加速倍数 (2/3/5), 间隔 = 原值/倍数, 下限 15 (太小会被射击动画卡住, 看起来无效)
static uint32_t atk_value(int mult, uint32_t original) {
    if (mult <= 1) return original;
    uint32_t v = original / (uint32_t)mult;
    return v < 15 ? 15 : v;
}

// ═══════════ 子弹伤害表 ═══════════
// 与原版 PvZ 相同的 ProjectileDefinition {type, imageRow, damage}, stride 12
// 运行时在 pvz 镜像的数据段里按特征 (0..3 号伤害 20/20/40/80) 搜索, 找不到就不改
typedef struct { int32_t type, row, damage; } PVZProjDef;
static PVZProjDef *gProj = NULL;
static int gProjCount = 0;
static int32_t gProjOrig[64];
static BOOL gProjSearched = NO;
static int gDmg = -1;   // -1 原版, 其余为倍数, 9999 = 秒杀

static PVZProjDef *scan_proj(uint8_t *p, unsigned long size, int *outCount) {
    if (!p || size < 12 * 4) return NULL;
    for (unsigned long off = 0; off + 12 * 4 <= size; off += 4) {
        PVZProjDef *d = (PVZProjDef *)(p + off);
        if (d[0].type != 0 || d[1].type != 1 || d[2].type != 2 || d[3].type != 3) continue;
        if (d[0].damage != 20 || d[1].damage != 20 || d[2].damage != 40 || d[3].damage != 80) continue;
        int n = 0;
        while ((unsigned long)(off + (n + 1) * 12) <= size && n < 64 && d[n].type == n &&
               d[n].damage > 0 && d[n].damage < 10000) n++;
        *outCount = n;
        return d;
    }
    return NULL;
}

static void find_proj_table(void) {
    if (gProjSearched) return;
    gProjSearched = YES;
    for (uint32_t i = 0; i < _dyld_image_count(); i++) {
        const char *name = _dyld_get_image_name(i);
        if (!name || !strstr(name, "/pvz.app/pvz")) continue;
        const struct mach_header_64 *h = (const struct mach_header_64 *)_dyld_get_image_header(i);
        const char *segs[][2] = {{"__DATA", "__data"}, {"__DATA", "__const"}, {"__DATA_CONST", "__const"}, {"__TEXT", "__const"}};
        for (int k = 0; k < 4 && !gProj; k++) {
            unsigned long size = 0;
            uint8_t *p = getsectiondata(h, segs[k][0], segs[k][1], &size);
            int n = 0;
            PVZProjDef *d = scan_proj(p, size, &n);
            if (d) {
                gProj = d; gProjCount = n;
                for (int j = 0; j < n; j++) gProjOrig[j] = d[j].damage;
                plog(@"找到子弹表 %s,%s +0x%lx 共 %d 项", segs[k][0], segs[k][1],
                     (unsigned long)((uint8_t *)d - (uint8_t *)h), n);
            }
        }
        break;
    }
    if (!gProj) plog(@"未找到子弹伤害表");
}

static void apply_damage(BOOL enabled) {
    find_proj_table();
    if (!gProj) return;
    int req = enabled ? gDmg : -1;
    long ps = sysconf(_SC_PAGESIZE); if (ps <= 0) ps = 16384;
    uintptr_t b = (uintptr_t)gProj, e = b + (uintptr_t)gProjCount * 12;
    uintptr_t pg = b & ~(uintptr_t)(ps - 1);
    size_t len = (e - pg + (size_t)ps - 1) & ~((size_t)ps - 1);
    if (mprotect((void *)pg, len, PROT_READ | PROT_WRITE) != 0) {
        plog(@"子弹表 mprotect 失败 (%s)，放弃", strerror(errno));
        return;
    }
    for (int j = 0; j < gProjCount; j++) {
        int32_t o = gProjOrig[j];
        int32_t v = req == -1 ? o : (req == 9999 ? 9999 : o * req);
        gProj[j].damage = v;
    }
    plog(@"子弹伤害已写入 倍数=%d 豌豆=%d", req, gProj[0].damage);
}

static uint32_t requested_value(int requested, uint32_t original) {
    return requested == -1 ? original : (uint32_t)requested;
}

static int first_original_value(size_t offset) {
    if (!gHasOriginalTable) return 1;
    uint32_t value = value_from_backup(0, offset);
    if (value < 1 || value > 1000000) return 1;
    return (int)value;
}

// 在 pvz 镜像里定位 __data 段里那张植物表
static void *find_table(void) {
    for (uint32_t i = 0; i < _dyld_image_count(); i++) {
        const char *name = _dyld_get_image_name(i);
        if (!name) continue;
        if (!strstr(name, "/pvz.app/pvz")) continue;
        const struct mach_header *header = _dyld_get_image_header(i);
        if (!header) continue;
        return (void *)((uintptr_t)header + TABLE_OFF);
    }

    if (_dyld_image_count() > 0) {
        const struct mach_header *header = _dyld_get_image_header(0);
        if (header) {
            plog(@"未匹配到 /pvz.app/pvz，使用主程序镜像 index 0");
            return (void *)((uintptr_t)header + TABLE_OFF);
        }
    }
    return NULL;
}

static int apply_table(void) {
    uint8_t *t = (uint8_t *)find_table();
    if (!t) { plog(@"未找到植物表"); return 0; }

    if (!gHasOriginalTable) {
        memcpy(gOriginalTable, t, sizeof(gOriginalTable));
        gHasOriginalTable = YES;
        compute_cd_tiers(gOriginalTable);
        NSMutableString *tiers = [NSMutableString string];
        for (int k = 0; k < gCdTierCount; k++) [tiers appendFormat:@"%u ", gCdTiers[k]];
        plog(@"冷却档可选值: %@", tiers);
        plog(@"已备份植物表原始数据 %d 行，每行 0x%02x 字节", COUNT, STRIDE);
    }

    uint32_t beforeSeed = read_u32(t, 0x00);
    uint32_t beforeSun = read_u32(t, 0x18);
    uint32_t beforeHP = read_u32(t, 0x1C);
    plog(@"写前第一行 seed=%u 阳光=%u 生命=%u", beforeSeed, beforeSun, beforeHP);

    long ps = sysconf(_SC_PAGESIZE);
    if (ps <= 0) ps = 4096;
    uintptr_t begin = (uintptr_t)t;
    uintptr_t end = begin + (uintptr_t)COUNT * STRIDE;
    uintptr_t pg = begin & ~(uintptr_t)(ps - 1);
    size_t len = (end - pg + (size_t)ps - 1) & ~((size_t)ps - 1);
    if (mprotect((void *)pg, len, PROT_READ | PROT_WRITE) != 0) {
        int protectError = errno;
        plog(@"mprotect RW 失败 (%d: %s)，继续直接写", protectError,
             strerror(protectError));
    }

    int requestedSun = gEnabled ? gSun : -1;
    int requestedHP = gEnabled ? gHP : -1;
    int requestedAtk = gEnabled ? gAtk : -1;
    int requestedCd = gEnabled ? gCd : -1;
    int n = 0;
    for (int i = 0; i < COUNT; i++) {
        uint8_t *row = t + (uint32_t)i * STRIDE;
        uint32_t seed = read_u32(row, 0x00);
        if (seed >= (uint32_t)COUNT) continue;   // 空槽
        write_u32(row, 0x18, requested_value(requestedSun, value_from_backup(i, 0x18)));
        write_u32(row, 0x1C, requested_value(requestedHP, value_from_backup(i, 0x1C)));
        write_u32(row, 0x24, atk_value(requestedAtk, value_from_backup(i, 0x24)));
        n++;
    }

    uint32_t afterSeed = read_u32(t, 0x00);
    uint32_t afterSun = read_u32(t, 0x18);
    uint32_t afterHP = read_u32(t, 0x1C);
    uint32_t afterAtk = read_u32(t, 0x24);
    uint32_t afterCd = read_u32(t, 0x10);
    if (beforeSeed < (uint32_t)COUNT) {
        BOOL verified = afterSun == requested_value(requestedSun, value_from_backup(0, 0x18)) &&
                        afterHP == requested_value(requestedHP, value_from_backup(0, 0x1C)) &&
                        afterAtk == atk_value(requestedAtk, value_from_backup(0, 0x24)) &&
                        afterCd == value_from_backup(0, 0x10);
        plog(@"写后第一行 seed=%u 阳光=%u 生命=%u 攻速=%u 冷却=%u 验证=%@",
             afterSeed, afterSun, afterHP, afterAtk, afterCd,
             verified ? @"成功" : @"失败");
    } else {
        plog(@"写后第一行 seed=%u 阳光=%u 生命=%u 攻速=%u 冷却=%u 验证=跳过空槽",
             afterSeed, afterSun, afterHP, afterAtk, afterCd);
    }

    plog(@"已应用 %d 项 阳光%d 生命%d 攻速%d 冷却%d 总开关%@", n,
         requestedSun, requestedHP, requestedAtk, requestedCd,
         gEnabled ? @"开" : @"关");
    apply_damage(gEnabled);
    return n;
}

// ═══════════ 窗口基类：命中测试透传 ═══════════
// 面板/悬浮球窗口默认全屏覆盖时会把所有触摸吃掉 -> 游戏中点击失效
// 这里只让子视图自己接收触摸，窗口本身永不拦截

// 用屏幕坐标计算拖动位移（窗口本身在移动，不能用窗口内坐标）
static id<UICoordinateSpace> screen_space_for_window(UIWindow *window) {
    return window.windowScene.coordinateSpace ?: (window.screen ?: UIScreen.mainScreen).coordinateSpace;
}

static CGPoint screen_point(UIGestureRecognizer *gesture, UIWindow *window) {
    return [window convertPoint:[gesture locationInView:window]
              toCoordinateSpace:screen_space_for_window(window)];
}
static CGPoint gPanLast;

@interface PassthroughWindow : UIWindow
@end

@implementation PassthroughWindow
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *v = [super hitTest:point withEvent:event];
    if (v == self || v == self.rootViewController.view) return nil;
    return v;
}
@end

// ═══════════ 面板视觉：玻璃卡片 ═══════════
@class PVZPanelVC;

static UIWindow *gPanel = nil;
static UIWindow *gBallWin = nil;
static PVZPanelVC *gVC = nil;

static const CGFloat PVZPanelRadius = 28.0;
static const CGFloat PVZHeaderHeight = 76.0;
static const CGFloat PVZRowInset = 12.0;

static CGRect screen_bounds_for_window(UIWindow *window) {
    return screen_space_for_window(window).bounds;
}

static UIEdgeInsets screen_safe_insets_for_window(UIWindow *window) {
    UIWindowScene *scene = window.windowScene;
    if (!scene) return UIEdgeInsetsZero;

    UIWindow *fallback = nil;
    for (UIWindow *candidate in scene.windows) {
        if (candidate == gBallWin || candidate == gPanel || candidate.hidden) continue;
        if (candidate.isKeyWindow) return candidate.safeAreaInsets;
        if (!fallback) fallback = candidate;
    }
    return fallback ? fallback.safeAreaInsets : UIEdgeInsetsZero;
}

static CGRect screen_safe_rect_for_window(UIWindow *window) {
    CGRect bounds = screen_bounds_for_window(window);
    CGRect safe = UIEdgeInsetsInsetRect(bounds, screen_safe_insets_for_window(window));
    if (CGRectGetWidth(safe) <= 0 || CGRectGetHeight(safe) <= 0) return bounds;
    return safe;
}

static CGPoint constrained_center_for_window(UIWindow *window, CGPoint center,
                                             CGRect bounds) {
    CGFloat halfWidth = CGRectGetWidth(window.bounds) * 0.5;
    CGFloat halfHeight = CGRectGetHeight(window.bounds) * 0.5;
    CGFloat minX = CGRectGetMinX(bounds) + halfWidth;
    CGFloat maxX = CGRectGetMaxX(bounds) - halfWidth;
    CGFloat minY = CGRectGetMinY(bounds) + halfHeight;
    CGFloat maxY = CGRectGetMaxY(bounds) - halfHeight;

    if (minX > maxX) {
        center.x = CGRectGetMidX(bounds);
    } else {
        center.x = MIN(MAX(center.x, minX), maxX);
    }

    if (minY > maxY) {
        center.y = CGRectGetMidY(bounds);
    } else {
        center.y = MIN(MAX(center.y, minY), maxY);
    }
    return center;
}

static CGPoint displayed_center_for_window(UIWindow *window) {
    CALayer *presentation = window.layer.presentationLayer;
    return presentation ? presentation.position : window.center;
}

static void begin_window_drag(UIWindow *window) {
    CGPoint center = displayed_center_for_window(window);
    [window.layer removeAllAnimations];
    [UIView performWithoutAnimation:^{ window.center = center; }];
}

static UIViewAnimationOptions interactive_animation_options(void) {
    return UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction;
}

static void settle_window_drag(UIWindow *window, UIPanGestureRecognizer *pan, UIView *scaledView) {
    CGPoint target = window.center;
    if (pan.state == UIGestureRecognizerStateEnded) {
        id<UICoordinateSpace> space = screen_space_for_window(window);
        CGPoint origin = [window convertPoint:CGPointZero toCoordinateSpace:space];
        CGPoint velocity = [window convertPoint:[pan velocityInView:window] toCoordinateSpace:space];
        target.x += (velocity.x - origin.x) * 0.12;
        target.y += (velocity.y - origin.y) * 0.12;
    }
    target = constrained_center_for_window(window, target, screen_safe_rect_for_window(window));
    [UIView animateWithDuration:0.45 delay:0 usingSpringWithDamping:0.78 initialSpringVelocity:0
                        options:interactive_animation_options() animations:^{
        window.center = target;
        if (scaledView) scaledView.transform = CGAffineTransformIdentity;
    } completion:nil];
}

static UIColor *pvzGreen(void) {
    return [UIColor colorWithRed:0.36 green:0.75 blue:0.25 alpha:1.0];
}

static void selection_feedback(void) {
    static UISelectionFeedbackGenerator *feedback;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ feedback = [UISelectionFeedbackGenerator new]; });
    [feedback selectionChanged];
}

static UIVisualEffectView *make_glass_view(CGRect frame, CGFloat radius) {
    UIVisualEffectView *glass = [[UIVisualEffectView alloc] initWithEffect:nil];
    glass.frame = frame;
    glass.layer.cornerRadius = radius;
    glass.layer.cornerCurve = kCACornerCurveContinuous;
    glass.clipsToBounds = YES;
    glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    return glass;
}

static CAGradientLayer *make_glass_wash(void) {
    CAGradientLayer *wash = [CAGradientLayer layer];
    wash.startPoint = CGPointMake(0.5, 0.0);
    wash.endPoint = CGPointMake(0.5, 1.0);
    wash.colors = @[
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.035].CGColor,
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.005].CGColor,
        (__bridge id)[UIColor colorWithWhite:0.0 alpha:0.12].CGColor
    ];
    wash.locations = @[@0.0, @0.45, @1.0];
    return wash;
}

static CAGradientLayer *make_glass_rim(void) {
    CAGradientLayer *rim = [CAGradientLayer layer];
    rim.type = kCAGradientLayerAxial;
    rim.colors = @[
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.62].CGColor,
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.22].CGColor,
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.02].CGColor,
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.05].CGColor,
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.30].CGColor,
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.50].CGColor
    ];
    rim.locations = @[@0.0, @0.18, @0.40, @0.62, @0.84, @1.0];

    CAShapeLayer *stroke = [CAShapeLayer layer];
    stroke.fillColor = NULL;
    stroke.strokeColor = [UIColor whiteColor].CGColor;
    stroke.lineWidth = 1.0;
    rim.mask = stroke;
    return rim;
}

static void layout_glass_layers(CAGradientLayer *wash, CAGradientLayer *rim,
                                CGRect bounds, CGFloat radius) {
    wash.frame = bounds;
    rim.frame = bounds;
    CAShapeLayer *stroke = (CAShapeLayer *)rim.mask;
    stroke.frame = rim.bounds;
    CGFloat width = CGRectGetWidth(bounds);
    CGFloat height = CGRectGetHeight(bounds);
    CGFloat inset = stroke.lineWidth * 0.5;
    if (width <= stroke.lineWidth || height <= stroke.lineWidth) {
        stroke.path = NULL;
        return;
    }

    CGFloat rise = MIN(height, width * 1.19);
    CGFloat offsetX = rise / (2.0 * 1.19 * width);
    CGFloat offsetY = rise / (2.0 * height);
    rim.startPoint = CGPointMake(0.5 - offsetX, 0.5 - offsetY);
    rim.endPoint = CGPointMake(0.5 + offsetX, 0.5 + offsetY);
    stroke.path = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(stroke.bounds, inset, inset)
                                             cornerRadius:MAX(radius - inset, 0.0)].CGPath;
}

static void update_glass_material(UIVisualEffectView *glass, CAGradientLayer *wash, UIColor *tint) {
    static UIBlurEffect *blur;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark]; });

    BOOL reduced = UIAccessibilityIsReduceTransparencyEnabled();
    glass.effect = reduced ? nil : blur;
    glass.contentView.backgroundColor = reduced
        ? [UIColor colorWithRed:0.08 green:0.09 blue:0.11 alpha:1.0] : tint;
    wash.hidden = reduced;
}

static CGSize panel_size_for_window(UIWindow *window, CGFloat contentHeight) {
    CGRect safe = screen_safe_rect_for_window(window);
    return CGSizeMake(MIN(360.0, MAX(1.0, CGRectGetWidth(safe) - 24.0)),
                      MIN(contentHeight, MAX(1.0, CGRectGetHeight(safe) - 24.0)));
}

static UILabel *make_ui_label(CGRect frame, NSString *text, CGFloat size,
                              UIFontWeight weight, UIColor *color) {
    UILabel *label = [[UILabel alloc] initWithFrame:frame];
    label.text = text;
    label.font = [UIFont systemFontOfSize:size weight:weight];
    label.textColor = color;
    label.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    return label;
}

static UIView *make_setting_row(CGRect frame, NSString *title, NSString *hint, BOOL hasBadge) {
    UIView *row = [[UIView alloc] initWithFrame:frame];
    row.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.06];
    row.layer.cornerRadius = 16.0;
    row.layer.cornerCurve = kCACornerCurveContinuous;
    row.autoresizingMask = UIViewAutoresizingFlexibleWidth;

    CGFloat width = CGRectGetWidth(frame) - 2.0 * PVZRowInset;
    [row addSubview:make_ui_label(CGRectMake(PVZRowInset, 10, width - (hasBadge ? 110 : 62), 20),
                                 title, 15, UIFontWeightSemibold, [UIColor whiteColor])];
    [row addSubview:make_ui_label(CGRectMake(PVZRowInset, 32, width - (hasBadge ? 0 : 62), 17),
                                 hint, 12, UIFontWeightRegular, [UIColor colorWithWhite:1.0 alpha:0.60])];
    return row;
}

static UISegmentedControl *make_segmented_control(NSArray<NSString *> *items, UIView *row,
                                                  UIColor *accent, id target, SEL action) {
    UISegmentedControl *control = [[UISegmentedControl alloc] initWithItems:items];
    control.frame = CGRectMake(PVZRowInset, 52, CGRectGetWidth(row.bounds) - 2.0 * PVZRowInset, 34);
    control.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    control.selectedSegmentTintColor = accent;
    control.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
    [control setTitleTextAttributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:13 weight:UIFontWeightRegular],
        NSForegroundColorAttributeName: [UIColor colorWithWhite:1.0 alpha:0.75]
    } forState:UIControlStateNormal];
    [control setTitleTextAttributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold],
        NSForegroundColorAttributeName: [UIColor whiteColor]
    } forState:UIControlStateSelected];
    // 按下(高亮)时也保持白字, 否则浅色模式下按住的分段是一块不透明浅色, 文字看不见
    [control setTitleTextAttributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold],
        NSForegroundColorAttributeName: [UIColor whiteColor]
    } forState:UIControlStateHighlighted];
    [control setTitleTextAttributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold],
        NSForegroundColorAttributeName: [UIColor whiteColor]
    } forState:UIControlStateSelected | UIControlStateHighlighted];
    control.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    [control addTarget:target action:action forControlEvents:UIControlEventValueChanged];
    [row addSubview:control];
    return control;
}

@interface PVZPanelVC : UIViewController
@property (nonatomic, strong) UIView *cardContainer;
@property (nonatomic, strong) UIVisualEffectView *cardGlass;
@property (nonatomic, strong) CAGradientLayer *cardWash;
@property (nonatomic, strong) CAGradientLayer *cardRim;
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic) CGFloat scrollContentHeight;
@property (nonatomic, strong) UIButton *applyButton;
@property (nonatomic, strong) CAGradientLayer *applyGradient;
@property (nonatomic, strong) UIView *applyBack;
@property (nonatomic) BOOL panelPresented;
@property (nonatomic) CGPoint panelPanLast;
@property (nonatomic, strong) NSMutableArray<UILabel *> *valueLabels;
@property (nonatomic, strong) UISegmentedControl *sunControl;
@property (nonatomic, strong) UISegmentedControl *hpControl;
@property (nonatomic, strong) UISegmentedControl *atkControl;
@property (nonatomic, strong) UISegmentedControl *dmgControl;
@property (nonatomic, strong) UIStepper *cdControl;
@property (nonatomic, strong) UISwitch *masterSwitch;
@property (nonatomic, strong) UIButton *atkOriginalButton;
@property (nonatomic, strong) UIButton *cdOriginalButton;
- (void)setPanelVisible:(BOOL)visible;
@end

static NSString *sun_display_value(int value) {
    return value == -1 ? @"原版" : [NSString stringWithFormat:@"%d", value];
}

// gHP 现在表示冷却时间 +0x1C (厘秒)
static NSString *hp_display_value(int value) {
    if (value == -1) return @"原版";
    return [NSString stringWithFormat:@"%.1f 秒", value / 100.0];
}

static NSString *integer_display_value(int value) {
    return value == -1 ? @"原版" : [NSString stringWithFormat:@"%d", value];
}

static NSInteger sun_segment_index(int value) {
    if (value == -1) return 0;
    if (value == 1) return 1;
    if (value == 25) return 2;
    if (value == 50) return 3;
    return UISegmentedControlNoSegment;
}

static NSInteger hp_segment_index(int value) {
    if (value == -1) return 0;
    if (value == 10) return 1;
    if (value == 100) return 2;
    if (value == 300) return 3;
    return UISegmentedControlNoSegment;
}

@implementation PVZPanelVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];
    self.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.view.clipsToBounds = NO;

    NSArray<NSString *> *names = @[@"阳光价格", @"冷却时间", @"攻击速度", @"子弹伤害"];
    NSArray<NSString *> *hints = @[@"种植所需阳光", @"种下后卡片恢复时间", @"新种下的植物生效",
                                   @"豌豆、西瓜等所有子弹"];
    const CGFloat rowHeight = 96;
    const CGFloat rowGap = 10;
    const CGFloat masterHeight = 62;
    const CGFloat buttonHeight = 48;
    const CGFloat headerInset = 16;
    CGFloat firstRowY = PVZRowInset + masterHeight + rowGap;
    CGFloat applyY = firstRowY + names.count * (rowHeight + rowGap);
    CGFloat resetY = applyY + buttonHeight + rowGap;
    self.scrollContentHeight = resetY + buttonHeight + PVZRowInset;
    UIColor *accent = pvzGreen();

    CGSize size = panel_size_for_window(gPanel, PVZHeaderHeight + self.scrollContentHeight);
    CGFloat width = size.width;
    CGFloat rowWidth = width - 2.0 * PVZRowInset;
    self.view.frame = CGRectMake(0, 0, width, size.height);
    self.preferredContentSize = size;

    UIView *container = [[UIView alloc] initWithFrame:self.view.bounds];
    container.clipsToBounds = NO;
    container.layer.allowsGroupOpacity = NO;
    container.layer.shadowColor = [UIColor colorWithRed:0.18 green:0.20 blue:0.28 alpha:1.0].CGColor;
    container.layer.shadowOpacity = 0.5;
    container.layer.shadowRadius = 18.0;
    container.layer.shadowOffset = CGSizeMake(0, 8);
    self.cardContainer = container;
    [self.view addSubview:container];

    self.cardGlass = make_glass_view(container.bounds, PVZPanelRadius);
    [container addSubview:self.cardGlass];
    self.cardWash = make_glass_wash();
    [self.cardGlass.contentView.layer addSublayer:self.cardWash];
    self.cardRim = make_glass_rim();
    [container.layer addSublayer:self.cardRim];
    update_glass_material(self.cardGlass, self.cardWash, [UIColor colorWithWhite:0.0 alpha:0.38]);
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(panelTransparencyChanged:)
                                                 name:UIAccessibilityReduceTransparencyStatusDidChangeNotification object:nil];

    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, PVZHeaderHeight)];
    header.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self.cardGlass.contentView addSubview:header];
    [header addSubview:make_ui_label(CGRectMake(headerInset, 14, width - 84, 24), @"植物属性",
                                    19, UIFontWeightSemibold, [UIColor whiteColor])];
    [header addSubview:make_ui_label(CGRectMake(headerInset, 40, width - 84, 18), @"实时修改 · 改动后立即生效",
                                    12, UIFontWeightRegular, [UIColor colorWithWhite:1.0 alpha:0.60])];

    UIPanGestureRecognizer *panelPan = [[UIPanGestureRecognizer alloc]
        initWithTarget:self action:@selector(onPanelPan:)];
    [header addGestureRecognizer:panelPan];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(width - headerInset - 44, 12, 44, 44);
    close.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    close.accessibilityLabel = @"关闭面板";
    UIView *closeBackground = [[UIView alloc] initWithFrame:CGRectMake(7, 7, 30, 30)];
    closeBackground.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
    closeBackground.layer.cornerRadius = 15;
    closeBackground.userInteractionEnabled = NO;
    UIImageSymbolConfiguration *closeConfig =
        [UIImageSymbolConfiguration configurationWithPointSize:13 weight:UIImageSymbolWeightSemibold];
    [close setImage:[UIImage systemImageNamed:@"xmark" withConfiguration:closeConfig]
            forState:UIControlStateNormal];
    [close insertSubview:closeBackground atIndex:0];
    close.tintColor = [UIColor colorWithWhite:1.0 alpha:0.78];
    [close addTarget:self action:@selector(closeTapped)
    forControlEvents:UIControlEventTouchUpInside];
    [header addSubview:close];

    UIView *line = [[UIView alloc] initWithFrame:CGRectMake(headerInset, PVZHeaderHeight - 1, width - headerInset * 2, 1)];
    line.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
    line.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [header addSubview:line];

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, PVZHeaderHeight, width,
                                                                        MAX(0, size.height - PVZHeaderHeight))];
    scroll.contentSize = CGSizeMake(width, self.scrollContentHeight);
    scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    scroll.showsVerticalScrollIndicator = YES;
    scroll.indicatorStyle = UIScrollViewIndicatorStyleWhite;
    scroll.alwaysBounceVertical = NO;
    scroll.delaysContentTouches = NO;
    self.scroll = scroll;
    [self.cardGlass.contentView addSubview:scroll];

    UIView *masterRow = make_setting_row(CGRectMake(PVZRowInset, PVZRowInset, rowWidth, masterHeight),
                                         @"启用修改", @"关闭后全部恢复备份里的原值", NO);
    [scroll addSubview:masterRow];
    self.masterSwitch = [[UISwitch alloc] initWithFrame:CGRectMake(rowWidth - PVZRowInset - 51, 15.5, 51, 31)];
    self.masterSwitch.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    self.masterSwitch.on = gEnabled;
    self.masterSwitch.onTintColor = accent;
    [self.masterSwitch addTarget:self action:@selector(masterChanged:)
                forControlEvents:UIControlEventValueChanged];
    [masterRow addSubview:self.masterSwitch];

    self.valueLabels = [NSMutableArray arrayWithCapacity:names.count];
    NSMutableArray<UIView *> *rows = [NSMutableArray arrayWithCapacity:names.count];
    for (NSUInteger index = 0; index < names.count; index++) {
        CGFloat rowY = firstRowY + index * (rowHeight + rowGap);
        UIView *row = make_setting_row(CGRectMake(PVZRowInset, rowY, rowWidth, rowHeight),
                                       names[index], hints[index], YES);
        [scroll addSubview:row];
        [rows addObject:row];

        const CGFloat badgeHeight = 22;
        UILabel *value = make_ui_label(CGRectMake(rowWidth - PVZRowInset - 42, 9, 42, badgeHeight),
                                       nil, 13, UIFontWeightSemibold, accent);
        value.backgroundColor = [accent colorWithAlphaComponent:0.18];
        value.layer.cornerRadius = badgeHeight * 0.5;
        value.clipsToBounds = YES;
        value.textAlignment = NSTextAlignmentCenter;
        value.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
        [row addSubview:value];
        [self.valueLabels addObject:value];
    }

    SEL segmentAction = @selector(segmentChanged:);
    self.sunControl = make_segmented_control(@[@"原版", @"1", @"25", @"50"], rows[0], accent, self, segmentAction);
    self.hpControl = make_segmented_control(@[@"原版", @"0.1秒", @"1秒", @"3秒"], rows[1], accent, self, segmentAction);
    self.atkControl = make_segmented_control(@[@"原版", @"2倍", @"3倍", @"5倍"], rows[2], accent, self, segmentAction);
    self.dmgControl = make_segmented_control(@[@"原版", @"2倍", @"5倍", @"10倍", @"灰烬"], rows[3], accent, self, segmentAction);


    UIButton *apply = [UIButton buttonWithType:UIButtonTypeCustom];   // Custom: 不让系统按下时改透明度/重排图层
    apply.frame = CGRectMake(PVZRowInset, applyY, rowWidth, buttonHeight);
    apply.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [apply setTitle:@"立即应用到所有植物" forState:UIControlStateNormal];
    [apply setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    apply.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    apply.layer.cornerRadius = 14;
    apply.layer.cornerCurve = kCACornerCurveContinuous;
    apply.clipsToBounds = YES;
    self.applyGradient = [CAGradientLayer layer];
    self.applyGradient.startPoint = CGPointMake(0.5, 0.0);
    self.applyGradient.endPoint = CGPointMake(0.5, 1.0);
    self.applyGradient.colors = @[
        (__bridge id)[UIColor colorWithRed:0.42 green:0.82 blue:0.30 alpha:1.0].CGColor,
        (__bridge id)[UIColor colorWithRed:0.28 green:0.64 blue:0.20 alpha:1.0].CGColor
    ];
    // 渐变放在按钮后面的独立视图里, 不塞进按钮自己的图层, 避免按下时盖住文字
    UIView *applyBack = [[UIView alloc] initWithFrame:apply.frame];
    applyBack.autoresizingMask = apply.autoresizingMask;
    applyBack.userInteractionEnabled = NO;
    applyBack.layer.cornerRadius = 14;
    applyBack.layer.cornerCurve = kCACornerCurveContinuous;
    applyBack.clipsToBounds = YES;
    [applyBack.layer addSublayer:self.applyGradient];
    self.applyGradient.frame = applyBack.bounds;
    [scroll addSubview:applyBack];
    self.applyBack = applyBack;
    apply.backgroundColor = [UIColor clearColor];
    [apply setTitleColor:[UIColor colorWithWhite:1.0 alpha:0.75] forState:UIControlStateHighlighted];
    [apply addTarget:self action:@selector(primaryPressed:)
    forControlEvents:UIControlEventTouchDown | UIControlEventTouchDragEnter];
    [apply addTarget:self action:@selector(primaryReleased:)
    forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside |
                     UIControlEventTouchCancel | UIControlEventTouchDragExit];
    [apply addTarget:self action:@selector(applyTapped)
    forControlEvents:UIControlEventTouchUpInside];
    self.applyButton = apply;
    [scroll addSubview:apply];

    UIButton *reset = [UIButton buttonWithType:UIButtonTypeCustom];
    reset.frame = CGRectMake(PVZRowInset, resetY, rowWidth, buttonHeight);
    reset.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [reset setTitle:@"还原原版数值" forState:UIControlStateNormal];
    [reset setTitleColor:[UIColor colorWithWhite:1.0 alpha:0.78] forState:UIControlStateNormal];
    reset.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    reset.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
    reset.layer.cornerRadius = 14;
    reset.layer.cornerCurve = kCACornerCurveContinuous;
    [reset addTarget:self action:@selector(resetTapped)
    forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:reset];

    [self refreshControls];
}

- (void)panelTransparencyChanged:(NSNotification *)notification {
    update_glass_material(self.cardGlass, self.cardWash, [UIColor colorWithWhite:0.0 alpha:0.38]);
}

- (void)resizePanelIfNeeded {
    CGSize size = panel_size_for_window(gPanel, PVZHeaderHeight + self.scrollContentHeight);
    if (CGSizeEqualToSize(gPanel.bounds.size, size)) return;
    self.preferredContentSize = size;
    CGRect bounds = gPanel.bounds;
    bounds.size = size;
    gPanel.bounds = bounds;
    gPanel.center = constrained_center_for_window(gPanel, gPanel.center, screen_safe_rect_for_window(gPanel));
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self resizePanelIfNeeded];

    CGRect bounds = self.view.bounds;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.cardContainer.bounds = (CGRect){CGPointZero, bounds.size};
    self.cardContainer.center = CGPointMake(CGRectGetMidX(bounds), CGRectGetMidY(bounds));
    self.cardGlass.frame = self.cardContainer.bounds;
    layout_glass_layers(self.cardWash, self.cardRim, self.cardGlass.bounds, PVZPanelRadius);
    self.cardContainer.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.cardContainer.bounds
                                                                     cornerRadius:PVZPanelRadius].CGPath;
    self.applyGradient.frame = self.applyBack.bounds;
    [CATransaction commit];

    self.scroll.contentSize = CGSizeMake(CGRectGetWidth(bounds), self.scrollContentHeight);
}

- (UIButton *)originalButtonWithFrame:(CGRect)frame {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.frame = frame;
    [button setTitle:@"原版" forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    button.layer.cornerRadius = 10;
    button.layer.cornerCurve = kCACornerCurveContinuous;
    return button;
}

- (void)refreshOriginalButton:(UIButton *)button selected:(BOOL)selected {
    UIColor *accent = pvzGreen();
    button.backgroundColor = selected
        ? [accent colorWithAlphaComponent:0.24]
        : [UIColor colorWithWhite:1.0 alpha:0.10];
    [button setTitleColor:selected ? accent : [UIColor colorWithWhite:1.0 alpha:0.78]
                 forState:UIControlStateNormal];
}

- (void)refreshControls {
    int sun = gEnabled ? gSun : -1;
    int hp = gEnabled ? gHP : -1;
    int atk = gEnabled ? gAtk : -1;
    int cd = gEnabled ? gCd : -1;

    self.sunControl.selectedSegmentIndex = sun_segment_index(sun);
    self.hpControl.selectedSegmentIndex = hp_segment_index(hp);
    self.atkControl.selectedSegmentIndex = atk == 2 ? 1 : atk == 3 ? 2 : atk == 5 ? 3 : 0;
    int dmg = gEnabled ? gDmg : -1;
    self.dmgControl.selectedSegmentIndex = dmg == 2 ? 1 : dmg == 5 ? 2 : dmg == 10 ? 3 : dmg == 9999 ? 4 : 0;
    self.dmgControl.enabled = (gProj != NULL);
    (void)cd;

    self.valueLabels[0].text = sun_display_value(sun);
    self.valueLabels[1].text = hp_display_value(hp);
    self.valueLabels[2].text = atk == -1 ? @"原版" : [NSString stringWithFormat:@"%d 倍", atk];
    self.valueLabels[3].text = !gProj ? @"未找到" : dmg == -1 ? @"原版" : dmg == 9999 ? @"灰烬" : [NSString stringWithFormat:@"%d 倍", dmg];

    for (UILabel *badge in self.valueLabels) {
        CGRect frame = badge.frame;
        CGFloat textWidth = [badge sizeThatFits:CGSizeMake(CGFLOAT_MAX, frame.size.height)].width;
        CGFloat width = MAX(42.0, textWidth + 18.0);
        badge.frame = CGRectMake(CGRectGetMaxX(frame) - width, frame.origin.y, width, frame.size.height);
    }
}

- (void)onPanelPan:(UIPanGestureRecognizer *)pan {
    if (!gPanel || !self.panelPresented) return;
    if (pan.state == UIGestureRecognizerStateBegan) {
        begin_window_drag(gPanel);
        self.panelPanLast = screen_point(pan, gPanel);
    } else if (pan.state == UIGestureRecognizerStateChanged) {
        CGPoint now = screen_point(pan, gPanel);
        gPanel.center = CGPointMake(gPanel.center.x + now.x - self.panelPanLast.x,
                                    gPanel.center.y + now.y - self.panelPanLast.y);
        self.panelPanLast = now;
    } else if (pan.state == UIGestureRecognizerStateEnded || pan.state == UIGestureRecognizerStateCancelled) {
        settle_window_drag(gPanel, pan, nil);
    }
}

- (void)setPanelVisible:(BOOL)visible {
    if (!gPanel || self.panelPresented == visible) return;
    self.panelPresented = visible;
    UIView *container = self.cardContainer;
    if (visible) {
        if (gPanel.hidden) {
            [self resizePanelIfNeeded];
            gPanel.center = constrained_center_for_window(gPanel, gPanel.center, screen_safe_rect_for_window(gPanel));
            CGPoint origin = gBallWin ? displayed_center_for_window(gBallWin) : gPanel.center;
            CGAffineTransform translation = CGAffineTransformMakeTranslation(origin.x - gPanel.center.x,
                                                                             origin.y - gPanel.center.y);
            container.alpha = 0.0;
            container.transform = CGAffineTransformScale(translation, 0.85, 0.85);
            gPanel.hidden = NO;
            [self.view layoutIfNeeded];
        }
        [UIView animateWithDuration:0.42 delay:0 usingSpringWithDamping:0.82 initialSpringVelocity:0.6
                            options:interactive_animation_options() animations:^{
            container.transform = CGAffineTransformIdentity;
            container.alpha = 1.0;
        } completion:nil];
    } else {
        [UIView animateWithDuration:0.22 delay:0
                            options:interactive_animation_options() | UIViewAnimationOptionCurveEaseIn
                         animations:^{
            container.transform = CGAffineTransformMakeScale(0.9, 0.9);
            container.alpha = 0.0;
        } completion:^(BOOL finished) {
            if (!finished || self.panelPresented) return;
            gPanel.hidden = YES;
            container.transform = CGAffineTransformIdentity;
            container.alpha = 1.0;
        }];
    }
}

- (void)closeTapped {
    selection_feedback();
    [self setPanelVisible:NO];
}

- (void)primaryPressed:(UIButton *)button {
    [UIView animateWithDuration:0.10 delay:0 options:interactive_animation_options() animations:^{
        button.transform = CGAffineTransformMakeScale(0.97, 0.97);
        if (button == self.applyButton) self.applyBack.transform = button.transform;
    } completion:nil];
}

- (void)primaryReleased:(UIButton *)button {
    [UIView animateWithDuration:0.28 delay:0 usingSpringWithDamping:0.64 initialSpringVelocity:0.5
                        options:interactive_animation_options() animations:^{
        button.transform = CGAffineTransformIdentity;
        if (button == self.applyButton) self.applyBack.transform = CGAffineTransformIdentity;
    } completion:nil];
}

- (void)segmentChanged:(UISegmentedControl *)control {
    selection_feedback();
    if (!gEnabled) {
        gEnabled = YES;
        self.masterSwitch.on = YES;
    }

    if (control == self.sunControl) {
        switch (control.selectedSegmentIndex) {
            case 0: gSun = -1; break;
            case 1: gSun = 1; break;  // 0 会崩(疑似除零), 最低 1
            case 2: gSun = 25; break;
            case 3: gSun = 50; break;
            default: break;
        }
    } else if (control == self.hpControl) {
        switch (control.selectedSegmentIndex) {
            case 0: gHP = -1; break;
            case 1: gHP = 10; break;
            case 2: gHP = 100; break;
            case 3: gHP = 300; break;
            default: break;
        }
    } else if (control == self.atkControl) {
        const int m[4] = {-1, 2, 3, 5};
        NSInteger k = control.selectedSegmentIndex;
        if (k >= 0 && k < 4) gAtk = m[k];
    } else if (control == self.dmgControl) {
        const int m[5] = {-1, 2, 5, 10, 9999};
        NSInteger k = control.selectedSegmentIndex;
        if (k >= 0 && k < 5) gDmg = m[k];
    }
    apply_table();
    [self refreshControls];
}

- (void)stepperChanged:(UIStepper *)stepper {
    if (!gEnabled) {
        gEnabled = YES;
        self.masterSwitch.on = YES;
    }

    int value = MAX((int)stepper.value, 1);
    (void)value;
    if (stepper == self.cdControl) {
        if (gCdTierCount == 0) return;
        int idx = MIN(MAX((int)stepper.value, 0), gCdTierCount - 1);
        gCd = (int)gCdTiers[idx];
    }
    apply_table();
    [self refreshControls];
}

- (void)atkOriginalTapped {
    selection_feedback();
    gAtk = -1;
    apply_table();
    [self refreshControls];
}

- (void)cdOriginalTapped {
    selection_feedback();
    gCd = -1;
    apply_table();
    [self refreshControls];
}

- (void)masterChanged:(UISwitch *)sender {
    selection_feedback();
    gEnabled = sender.isOn;
    apply_table();
    [self refreshControls];
}

- (void)applyTapped {
    selection_feedback();
    gEnabled = YES;
    self.masterSwitch.on = YES;
    int n = apply_table();
    [self refreshControls];

    [self setPanelVisible:NO];
    plog(@"手动应用 %d 项", n);
}

- (void)resetTapped {
    selection_feedback();
    gSun = -1;
    gHP = -1;
    gAtk = -1;
    gCd = -1;
    gDmg = -1;
    gEnabled = YES;
    self.masterSwitch.on = YES;
    apply_table();
    [self refreshControls];
}
@end

// ═══════════ 悬浮球 ═══════════
@interface PVZToggle : NSObject
@property (nonatomic, strong) UIButton *ball;
@property (nonatomic, strong) UIVisualEffectView *ballGlass;
@property (nonatomic, strong) CAGradientLayer *ballWash;
@property (nonatomic) BOOL draggingBall;
+ (instancetype)shared;
- (void)attachBall:(UIButton *)ball glass:(UIVisualEffectView *)glass wash:(CAGradientLayer *)wash;
@end

static PVZToggle *gT = nil;

@implementation PVZToggle
+ (instancetype)shared {
    static dispatch_once_t once;
    dispatch_once(&once, ^{ gT = [PVZToggle new]; });
    return gT;
}

- (void)ballTransparencyChanged:(NSNotification *)notification {
    update_glass_material(self.ballGlass, self.ballWash, [pvzGreen() colorWithAlphaComponent:0.55]);
}

- (void)cancelBallIdle {
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(dimBall) object:nil];
}

- (void)scheduleBallIdle {
    [self cancelBallIdle];
    if (self.draggingBall) return;
    [self performSelector:@selector(dimBall) withObject:nil afterDelay:3.0 inModes:@[NSRunLoopCommonModes]];
}

// 注意: 不能改 ball.alpha —— 含 UIVisualEffectView 的父视图 alpha < 1 时模糊会失效, 变成一块不透明色。
// 这里只改着色层和图标的透明度来做“变淡”。
- (void)setBallDimmed:(BOOL)dim duration:(NSTimeInterval)d {
    BOOL reduced = UIAccessibilityIsReduceTransparencyEnabled();
    UIColor *tint = reduced ? [UIColor colorWithRed:0.08 green:0.09 blue:0.11 alpha:(dim ? 0.55 : 1.0)]
                            : [pvzGreen() colorWithAlphaComponent:(dim ? 0.22 : 0.55)];
    [UIView animateWithDuration:d delay:0 options:interactive_animation_options() animations:^{
        self.ballGlass.contentView.backgroundColor = tint;
        self.ball.tintColor = [UIColor colorWithWhite:1.0 alpha:(dim ? 0.55 : 1.0)];
    } completion:nil];
    self.ballWash.opacity = dim ? 0.5 : 1.0;
}

- (void)wakeBall {
    [self cancelBallIdle];
    [self setBallDimmed:NO duration:0.12];
}

- (void)dimBall {
    [self setBallDimmed:YES duration:0.25];
}

- (void)attachBall:(UIButton *)ball glass:(UIVisualEffectView *)glass wash:(CAGradientLayer *)wash {
    self.ball = ball;
    self.ballGlass = glass;
    self.ballWash = wash;
    [self ballTransparencyChanged:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(ballTransparencyChanged:)
                                                 name:UIAccessibilityReduceTransparencyStatusDidChangeNotification object:nil];

    [ball addTarget:self action:@selector(wakeBall) forControlEvents:UIControlEventTouchDown];
    [ball addTarget:self action:@selector(scheduleBallIdle)
   forControlEvents:UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    [ball addTarget:self action:@selector(onBallTap) forControlEvents:UIControlEventTouchUpInside];
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(onPan:)];
    [ball addGestureRecognizer:pan];
    [self scheduleBallIdle];
}

- (void)onBallTap {
    [self wakeBall];
    [self scheduleBallIdle];
    if (!gPanel) return;
    selection_feedback();
    [gVC setPanelVisible:!gVC.panelPresented];
}

- (void)onPan:(UIPanGestureRecognizer *)pan {
    if (!gBallWin) return;
    if (pan.state == UIGestureRecognizerStateBegan) {
        self.draggingBall = YES;
        [self wakeBall];
        begin_window_drag(gBallWin);
        gPanLast = screen_point(pan, gBallWin);
        [UIView animateWithDuration:0.15 delay:0 options:interactive_animation_options() animations:^{
            self.ball.transform = CGAffineTransformMakeScale(1.08, 1.08);
        } completion:nil];
    } else if (pan.state == UIGestureRecognizerStateChanged) {
        CGPoint now = screen_point(pan, gBallWin);
        CGPoint center = CGPointMake(gBallWin.center.x + now.x - gPanLast.x,
                                     gBallWin.center.y + now.y - gPanLast.y);
        gBallWin.center = constrained_center_for_window(gBallWin, center,
                                                        screen_safe_rect_for_window(gBallWin));
        gPanLast = now;
    } else if (pan.state == UIGestureRecognizerStateEnded || pan.state == UIGestureRecognizerStateCancelled) {
        self.draggingBall = NO;
        settle_window_drag(gBallWin, pan, self.ball);
        [self scheduleBallIdle];
    }
}
@end

// ═══════════ 存档修改 ═══════════
// 存档是明文 JSON 无校验: Documents/userdata/user1_json.dat
// 注意: 游戏运行中会把内存里的旧值回写, 所以改完需要重启 App
static NSString *save_path(void) {
    NSArray *dirs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory,
                                                        NSUserDomainMask, YES);
    if (!dirs.count) return nil;
    return [dirs[0] stringByAppendingPathComponent:@"userdata/user1_json.dat"];
}

static int save_edit(NSString *(^mutate)(NSMutableDictionary *d)) {
    NSString *p = save_path();
    if (!p) { plog(@"存档路径为空"); return 0; }
    NSData *raw = [NSData dataWithContentsOfFile:p];
    if (!raw) { plog(@"存档读不到: %@", p); return 0; }

    NSError *err = nil;
    NSMutableDictionary *d = [NSJSONSerialization JSONObjectWithData:raw
                            options:NSJSONReadingMutableContainers error:&err];
    if (!d) { plog(@"存档解析失败: %@", err); return 0; }

    NSString *bak = [p stringByAppendingString:@".hookbak"];
    if (![[NSFileManager defaultManager] fileExistsAtPath:bak]) {
        [raw writeToFile:bak atomically:YES];
    }

    NSString *note = mutate(d);
    NSData *out = [NSJSONSerialization dataWithJSONObject:d options:0 error:&err];
    if (!out) { plog(@"存档序列化失败: %@", err); return 0; }
    if (![out writeToFile:p atomically:YES]) { plog(@"存档写入失败"); return 0; }

    plog(@"存档已改: %@", note);
    return 1;
}

// ═══════════ 安装 ═══════════
static UIWindowScene *find_scene(void) {
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]]) return (UIWindowScene *)s;
    }
    return nil;
}

static void install_ui(void) {
    UIWindowScene *scene = find_scene();
    if (!scene) { plog(@"未找到 UIWindowScene, 稍后重试"); return; }

    gVC = [PVZPanelVC new];

    // ── 悬浮球窗口: 尺寸只包住球, 不覆盖全屏 ──
    const CGFloat ballSize = 48;
    const CGFloat ballRadius = ballSize * 0.5;
    gBallWin = [[PassthroughWindow alloc] initWithWindowScene:scene];
    gBallWin.windowLevel = 3001;
    gBallWin.backgroundColor = [UIColor clearColor];
    gBallWin.opaque = NO;
    gBallWin.clipsToBounds = NO;
    gBallWin.rootViewController = [UIViewController new];
    UIView *ballRoot = gBallWin.rootViewController.view;
    ballRoot.backgroundColor = [UIColor clearColor];
    ballRoot.clipsToBounds = NO;
    CGRect safe = screen_safe_rect_for_window(gBallWin);
    gBallWin.frame = CGRectMake(CGRectGetMinX(safe) + 12,
                                CGRectGetMinY(safe) + 120, ballSize, ballSize);
    gBallWin.center = constrained_center_for_window(gBallWin, gBallWin.center, safe);

    UIButton *ball = [UIButton buttonWithType:UIButtonTypeCustom];
    ball.frame = CGRectMake(0, 0, ballSize, ballSize);
    ball.layer.allowsGroupOpacity = NO;
    ball.layer.shadowColor = [UIColor blackColor].CGColor;
    ball.layer.shadowOpacity = 0.35;
    ball.layer.shadowRadius = 9;
    ball.layer.shadowOffset = CGSizeMake(0, 3);
    UIImageSymbolConfiguration *leafConfig =
        [UIImageSymbolConfiguration configurationWithPointSize:21 weight:UIImageSymbolWeightSemibold];
    UIImage *leaf = [UIImage systemImageNamed:@"leaf.fill" withConfiguration:leafConfig];
    // 图标用独立 UIImageView 放在玻璃上面; 用按钮自带 image 时, 按下会重排子视图, 图标被玻璃盖住成纯绿球
    ball.tintColor = [UIColor whiteColor];
    ball.accessibilityLabel = @"植物属性面板";

    UIVisualEffectView *glass = make_glass_view(ball.bounds, ballRadius);
    glass.userInteractionEnabled = NO;
    [ball insertSubview:glass atIndex:0];
    CAGradientLayer *wash = make_glass_wash();
    [glass.contentView.layer addSublayer:wash];
    CAGradientLayer *rim = make_glass_rim();
    [ball.layer addSublayer:rim];

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    layout_glass_layers(wash, rim, ball.bounds, ballRadius);
    ball.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:ball.bounds cornerRadius:ballRadius].CGPath;
    [CATransaction commit];
    UIImageView *leafView = [[UIImageView alloc] initWithImage:[leaf imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]];
    leafView.contentMode = UIViewContentModeCenter;
    leafView.frame = ball.bounds;
    leafView.userInteractionEnabled = NO;
    leafView.tintAdjustmentMode = UIViewTintAdjustmentModeNormal;
    [ball addSubview:leafView];   // 在 glass 之上
    [ballRoot addSubview:ball];
    [[PVZToggle shared] attachBall:ball glass:glass wash:wash];

    // ── 面板窗口: 卡片尺寸并居中屏幕 ──
    gPanel = [[PassthroughWindow alloc] initWithWindowScene:scene];
    gPanel.windowLevel = 3002;
    gPanel.backgroundColor = [UIColor clearColor];
    gPanel.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;   // 游戏是浅色模式, 面板强制深色
    gBallWin.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    gPanel.opaque = NO;
    gPanel.rootViewController = gVC;
    [gVC loadViewIfNeeded];
    const CGFloat panelWidth = gVC.preferredContentSize.width;
    const CGFloat panelHeight = gVC.preferredContentSize.height;
    CGRect panelSafe = screen_safe_rect_for_window(gPanel);
    gPanel.frame = CGRectMake(CGRectGetMidX(panelSafe) - panelWidth / 2,
                              CGRectGetMidY(panelSafe) - panelHeight / 2,
                              panelWidth, panelHeight);
    gPanel.hidden = YES;
    gBallWin.hidden = NO;

    plog(@"UI 已安装 ballWin=%.0fx%.0f panel=%.0fx%.0f", gBallWin.frame.size.width,
         gBallWin.frame.size.height, gPanel.frame.size.width, gPanel.frame.size.height);
}

// 到期时间必须落在 int32 内, 否则按 32 位读成负数 -> 显示 1970 年
static const int32_t EXPIRY_FAR = 2145916800;  // 2038-01-01

static void fix_save_times(void) {
    save_edit(^NSString *(NSMutableDictionary *d) {
        NSArray *keys = @[@"NoAdsPackExpiry", @"SpeedUpExpiry",
                          @"mHardNudgeFreeTryExpiry", @"mHardNudgePackExpiry"];
        for (NSString *k in keys) {
            if (d[k]) d[k] = @(EXPIRY_FAR);
        }
        d[@"NoAdsPackActive"] = @YES;
        d[@"mSpeedBoostActive"] = @YES;
        d[@"mSpeedBoostRewardExpiryUnlocked"] = @YES;
        d[@"SpeedBoostFreeTryDone"] = @YES;
        d[@"mSpeedupCampaignActive"] = @NO;
        return @"到期时间改为 2038-01-01 (int32 安全)";
    });
}

// ═══════════ 触摸隔离 ═══════════
// 游戏的 EAGLView 处理触摸时会读 event.allTouches, 落在悬浮球/面板上的手指也会被当成游戏触摸,
// 拖球时画面跟着动。这里替换 EAGLView/CCEAGLView 的四个 touches 方法: 只要本次事件里有手指在我们的窗口上, 就不交给游戏。
static BOOL event_touches_our_ui(UIEvent *event) {
    for (UITouch *t in event.allTouches) {
        UIWindow *w = t.window;
        if (w && (w == gBallWin || w == gPanel)) return YES;
    }
    return NO;
}

static void guard_touch_selector(Class cls, SEL sel) {
    Method m = class_getInstanceMethod(cls, sel);
    if (!m) return;
    // 只改类自己实现的方法, 避免误改 UIView/UIResponder
    Method sup = class_getInstanceMethod(class_getSuperclass(cls), sel);
    if (sup && method_getImplementation(sup) == method_getImplementation(m)) return;
    typedef void (*TouchIMP)(id, SEL, NSSet *, UIEvent *);
    __block TouchIMP orig = (TouchIMP)method_getImplementation(m);
    IMP repl = imp_implementationWithBlock(^(id self_, NSSet *touches, UIEvent *event) {
        if (event_touches_our_ui(event)) {
            // 结束/取消仍放行一次没有我们手指的触摸, 其余直接丢弃
            NSMutableSet *mine = [NSMutableSet set];
            for (UITouch *t in touches) if (t.window != gBallWin && t.window != gPanel) [mine addObject:t];
            if (mine.count == 0) return;
            orig(self_, sel, mine, event);
            return;
        }
        orig(self_, sel, touches, event);
    });
    method_setImplementation(m, repl);
}

static void install_touch_guard(void) {
    const char *names[] = {"EAGLView", "CCEAGLView"};
    SEL sels[] = {@selector(touchesBegan:withEvent:), @selector(touchesMoved:withEvent:),
                  @selector(touchesEnded:withEvent:), @selector(touchesCancelled:withEvent:)};
    for (int i = 0; i < 2; i++) {
        Class c = objc_getClass(names[i]);
        if (!c) continue;
        for (int k = 0; k < 4; k++) guard_touch_selector(c, sels[k]);
        plog(@"触摸隔离已装到 %s", names[i]);
    }
}

__attribute__((constructor))
static void pvz_init(void) {
    plog(@"PVZHook loaded pid=%d", getpid());

    // 先修存档时间, 再打内存补丁
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        fix_save_times();
        apply_table();
    });

    // UI 等场景就绪后再装
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(6.0 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        install_ui();
        install_touch_guard();
    });
}
