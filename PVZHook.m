// PVZHook.dylib — PvZ 3.19.0 运行时数值面板
// 关键约束(实测): 植物表 __DATA/__data, vm 0x103ace5c0, stride 0x30, 53 项
//   +0x10 冷却档  +0x14 冷却变体  +0x18 阳光  +0x1C 生命  +0x20 标记  +0x24 攻击间隔  +0x28 名称指针
// 冷却为 0 会 fdiv 除零 -> inf -> 转 int 越界 -> PAC 崩溃, 所以冷却下限 1

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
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
        write_u32(row, 0x10, requested_value(requestedCd, value_from_backup(i, 0x10)));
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
                        afterCd == requested_value(requestedCd, value_from_backup(0, 0x10));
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
static CGPoint screen_point(UIGestureRecognizer *g, UIWindow *w) {
    CGPoint p = [g locationInView:w];
    return [w convertPoint:p toCoordinateSpace:w.screen.coordinateSpace];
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

static CGRect screen_bounds_for_window(UIWindow *window) {
    UIWindowScene *scene = window.windowScene;
    if (scene) return scene.coordinateSpace.bounds;
    return UIScreen.mainScreen.bounds;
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
                                             CGRect bounds, BOOL snapToEdge) {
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
        if (snapToEdge) {
            center.x = center.x <= CGRectGetMidX(bounds) ? minX : maxX;
        }
    }

    if (minY > maxY) {
        center.y = CGRectGetMidY(bounds);
    } else {
        center.y = MIN(MAX(center.y, minY), maxY);
    }
    return center;
}

static UIColor *pvzGreen(void) {
    return [UIColor colorWithRed:0.36 green:0.75 blue:0.25 alpha:1.0];
}

static void style_segmented_control(UISegmentedControl *control, UIColor *accent) {
    control.selectedSegmentTintColor = accent;
    control.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
    [control setTitleTextAttributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:12 weight:UIFontWeightMedium],
        NSForegroundColorAttributeName: [UIColor colorWithWhite:1.0 alpha:0.72]
    } forState:UIControlStateNormal];
    [control setTitleTextAttributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold],
        NSForegroundColorAttributeName: [UIColor whiteColor]
    } forState:UIControlStateSelected];
}

@interface PVZPanelVC : UIViewController
@property (nonatomic, strong) NSMutableArray<UILabel *> *valueLabels;
@property (nonatomic, strong) UISegmentedControl *sunControl;
@property (nonatomic, strong) UISegmentedControl *hpControl;
@property (nonatomic, strong) UISegmentedControl *atkControl;
@property (nonatomic, strong) UISegmentedControl *dmgControl;
@property (nonatomic, strong) UIStepper *cdControl;
@property (nonatomic, strong) UISwitch *masterSwitch;
@property (nonatomic, strong) UIButton *atkOriginalButton;
@property (nonatomic, strong) UIButton *cdOriginalButton;
@end

static NSString *sun_display_value(int value) {
    return value == -1 ? @"原版" : [NSString stringWithFormat:@"%d", value];
}

static NSString *hp_display_value(int value) {
    if (value == -1) return @"原版";
    if (value == 0x00FFFFFF) return @"无敌";
    return [NSString stringWithFormat:@"%d", value];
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
    if (value == 1000) return 1;
    if (value == 10000) return 2;
    if (value == 100000) return 3;
    if (value == 0x00FFFFFF) return 4;
    return UISegmentedControlNoSegment;
}

@implementation PVZPanelVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];

    const CGFloat W = 360;
    const CGFloat H = 708;   // 内容总高
    CGFloat VH = MIN(H, UIScreen.mainScreen.bounds.size.height - 24);  // 可见高度, 横屏会更矮
    const CGFloat PAD = 16;
    UIColor *accent = pvzGreen();

    self.view.frame = CGRectMake(0, 0, W, VH);
    self.preferredContentSize = CGSizeMake(W, VH);

    UIView *shadow = [[UIView alloc] initWithFrame:CGRectMake(0, 0, W, VH)];
    shadow.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.01];
    shadow.layer.cornerRadius = 20;
    shadow.layer.cornerCurve = kCACornerCurveContinuous;
    shadow.layer.shadowColor = [UIColor blackColor].CGColor;
    shadow.layer.shadowOpacity = 0.42;
    shadow.layer.shadowRadius = 24;
    shadow.layer.shadowOffset = CGSizeMake(0, 10);
    [self.view addSubview:shadow];

    UIVisualEffectView *card = [[UIVisualEffectView alloc]
        initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThinMaterialDark]];
    card.frame = CGRectMake(0, 0, W, VH);
    card.layer.cornerRadius = 20;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.layer.borderWidth = 1.0;
    card.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.12].CGColor;
    card.clipsToBounds = YES;
    card.contentView.backgroundColor = [UIColor colorWithRed:0.02 green:0.05 blue:0.03 alpha:0.36];
    [self.view addSubview:card];

    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, W, 78)];
    header.backgroundColor = [UIColor colorWithRed:0.36 green:0.75 blue:0.25 alpha:0.10];
    [card.contentView addSubview:header];

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(PAD, 13, 230, 24)];
    title.text = @"植物属性";
    title.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    title.textColor = [UIColor whiteColor];
    [header addSubview:title];

    UILabel *sub = [[UILabel alloc] initWithFrame:CGRectMake(PAD, 40, 250, 18)];
    sub.text = @"实时修改 · 改动后立即生效";
    sub.font = [UIFont systemFontOfSize:12];
    sub.textColor = [UIColor colorWithWhite:1.0 alpha:0.62];
    [header addSubview:sub];

    UIPanGestureRecognizer *panelPan = [[UIPanGestureRecognizer alloc]
        initWithTarget:self action:@selector(onPanelPan:)];
    panelPan.cancelsTouchesInView = NO;
    [header addGestureRecognizer:panelPan];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(W - PAD - 44, 10, 44, 44);
    UIView *closeBackground = [[UIView alloc] initWithFrame:CGRectMake(7, 7, 30, 30)];
    closeBackground.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
    closeBackground.layer.cornerRadius = 15;
    closeBackground.userInteractionEnabled = NO;
    [close addSubview:closeBackground];
    UIImageSymbolConfiguration *closeConfig =
        [UIImageSymbolConfiguration configurationWithPointSize:13 weight:UIImageSymbolWeightSemibold];
    [close setImage:[UIImage systemImageNamed:@"xmark" withConfiguration:closeConfig]
            forState:UIControlStateNormal];
    close.tintColor = [UIColor colorWithWhite:1.0 alpha:0.78];
    [close addTarget:self action:@selector(closeTapped)
    forControlEvents:UIControlEventTouchUpInside];
    [card.contentView addSubview:close];

    UIView *line = [[UIView alloc] initWithFrame:CGRectMake(PAD, 77, W - PAD * 2, 1)];
    line.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
    [card.contentView addSubview:line];

    // 标题栏以下放进滚动视图, 屏幕放不下时可滚动
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 78, W, VH - 78)];
    scroll.contentSize = CGSizeMake(W, H);
    scroll.contentInset = UIEdgeInsetsMake(-78, 0, 0, 0);
    scroll.contentOffset = CGPointMake(0, 78);
    scroll.showsVerticalScrollIndicator = YES;
    scroll.indicatorStyle = UIScrollViewIndicatorStyleWhite;
    scroll.alwaysBounceVertical = NO;
    scroll.delaysContentTouches = NO;
    [card.contentView addSubview:scroll];

    UILabel *masterTitle = [[UILabel alloc] initWithFrame:CGRectMake(PAD, 87, 220, 20)];
    masterTitle.text = @"启用修改";
    masterTitle.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    masterTitle.textColor = [UIColor whiteColor];
    [scroll addSubview:masterTitle];

    UILabel *masterHint = [[UILabel alloc] initWithFrame:CGRectMake(PAD, 108, 250, 17)];
    masterHint.text = @"关闭后全部恢复备份里的原值";
    masterHint.font = [UIFont systemFontOfSize:12];
    masterHint.textColor = [UIColor colorWithWhite:1.0 alpha:0.56];
    [scroll addSubview:masterHint];

    self.masterSwitch = [[UISwitch alloc] initWithFrame:CGRectMake(W - PAD - 51, 88, 51, 31)];
    self.masterSwitch.on = gEnabled;
    self.masterSwitch.onTintColor = accent;
    [self.masterSwitch addTarget:self action:@selector(masterChanged:)
                forControlEvents:UIControlEventValueChanged];
    [scroll addSubview:self.masterSwitch];

    self.valueLabels = [NSMutableArray arrayWithCapacity:4];
    NSArray *names = @[@"阳光价格", @"植物生命", @"攻击速度", @"冷却档位", @"子弹伤害"];
    NSArray *hints = @[@"种植所需阳光", @"植物承受伤害的上限", @"新种下的植物生效", @"暂不可用，正在定位真实冷却表", @"豌豆、西瓜等所有子弹"];
    const CGFloat rowStart = 132;
    const CGFloat rowHeight = 88;

    for (int i = 0; i < 5; i++) {
        CGFloat y = rowStart + i * rowHeight;

        UILabel *name = [[UILabel alloc] initWithFrame:CGRectMake(PAD, y, 190, 20)];
        name.text = names[i];
        name.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
        name.textColor = [UIColor colorWithWhite:1.0 alpha:0.94];
        [scroll addSubview:name];

        UILabel *hint = [[UILabel alloc] initWithFrame:CGRectMake(PAD, y + 20, 230, 17)];
        hint.text = hints[i];
        hint.font = [UIFont systemFontOfSize:12];
        hint.textColor = [UIColor colorWithWhite:1.0 alpha:0.56];
        [scroll addSubview:hint];

        UILabel *value = [[UILabel alloc] initWithFrame:CGRectMake(W - PAD - 132, y, 132, 20)];
        value.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
        value.textColor = accent;
        value.textAlignment = NSTextAlignmentRight;
        [scroll addSubview:value];
        [self.valueLabels addObject:value];
    }

    self.sunControl = [[UISegmentedControl alloc] initWithItems:@[@"原版", @"1", @"25", @"50"]];
    self.sunControl.frame = CGRectMake(PAD, rowStart + 38, W - PAD * 2, 36);
    style_segmented_control(self.sunControl, accent);
    [self.sunControl addTarget:self action:@selector(segmentChanged:)
              forControlEvents:UIControlEventValueChanged];
    [scroll addSubview:self.sunControl];

    self.hpControl = [[UISegmentedControl alloc] initWithItems:@[@"原版", @"1000", @"1万", @"10万", @"无敌"]];
    self.hpControl.frame = CGRectMake(PAD, rowStart + rowHeight + 38, W - PAD * 2, 36);
    style_segmented_control(self.hpControl, accent);
    [self.hpControl addTarget:self action:@selector(segmentChanged:)
             forControlEvents:UIControlEventValueChanged];
    [scroll addSubview:self.hpControl];

    self.atkControl = [[UISegmentedControl alloc] initWithItems:@[@"原版", @"2倍", @"3倍", @"5倍"]];
    self.atkControl.frame = CGRectMake(PAD, rowStart + rowHeight * 2 + 38, W - PAD * 2, 36);
    style_segmented_control(self.atkControl, accent);
    [self.atkControl addTarget:self action:@selector(segmentChanged:)
              forControlEvents:UIControlEventValueChanged];
    [scroll addSubview:self.atkControl];

    self.dmgControl = [[UISegmentedControl alloc] initWithItems:@[@"原版", @"2倍", @"5倍", @"10倍", @"秒杀"]];
    self.dmgControl.frame = CGRectMake(PAD, rowStart + rowHeight * 4 + 38, W - PAD * 2, 36);
    style_segmented_control(self.dmgControl, accent);
    [self.dmgControl addTarget:self action:@selector(segmentChanged:)
              forControlEvents:UIControlEventValueChanged];
    [scroll addSubview:self.dmgControl];

    self.cdControl = [[UIStepper alloc] initWithFrame:CGRectMake(PAD, rowStart + rowHeight * 3 + 38, 96, 44)];
    self.cdControl.minimumValue = 0;   // 作为档位下标
    self.cdControl.maximumValue = MAX(gCdTierCount - 1, 0);
    self.cdControl.stepValue = 1;
    self.cdControl.tintColor = accent;
    [self.cdControl addTarget:self action:@selector(stepperChanged:)
             forControlEvents:UIControlEventValueChanged];
    [scroll addSubview:self.cdControl];


    self.cdOriginalButton = [self originalButtonWithFrame:CGRectMake(W - PAD - 76, rowStart + rowHeight * 3 + 38, 76, 44)];
    [self.cdOriginalButton addTarget:self action:@selector(cdOriginalTapped)
                    forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:self.cdOriginalButton];

    UIButton *apply = [UIButton buttonWithType:UIButtonTypeSystem];
    apply.frame = CGRectMake(PAD, 582, W - PAD * 2, 46);
    [apply setTitle:@"立即应用到所有植物" forState:UIControlStateNormal];
    [apply setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    apply.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    apply.backgroundColor = accent;
    apply.layer.cornerRadius = 12;
    [apply addTarget:self action:@selector(applyTapped)
    forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:apply];

    UIButton *reset = [UIButton buttonWithType:UIButtonTypeSystem];
    reset.frame = CGRectMake(PAD, 636, W - PAD * 2, 44);
    [reset setTitle:@"还原原版数值" forState:UIControlStateNormal];
    [reset setTitleColor:[UIColor colorWithWhite:1.0 alpha:0.78] forState:UIControlStateNormal];
    reset.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    reset.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
    reset.layer.cornerRadius = 12;
    [reset addTarget:self action:@selector(resetTapped)
    forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:reset];

    [self refreshControls];
}

- (UIButton *)originalButtonWithFrame:(CGRect)frame {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.frame = frame;
    [button setTitle:@"原版" forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    button.layer.cornerRadius = 10;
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
    self.cdControl.maximumValue = MAX(gCdTierCount - 1, 0);
    self.cdControl.value = cd_tier_index(cd == -1 ? first_original_value(0x10) : (uint32_t)cd);
    self.cdControl.enabled = NO;   // 档位只是下标, 真实冷却时间在别处, 暂时停用
    [self refreshOriginalButton:self.cdOriginalButton selected:cd == -1];

    self.valueLabels[0].text = sun_display_value(sun);
    self.valueLabels[1].text = hp_display_value(hp);
    self.valueLabels[2].text = atk == -1 ? @"原版" : [NSString stringWithFormat:@"%d 倍", atk];
    self.valueLabels[3].text = integer_display_value(cd);
    self.valueLabels[4].text = !gProj ? @"未找到" : dmg == -1 ? @"原版" : dmg == 9999 ? @"秒杀" : [NSString stringWithFormat:@"%d 倍", dmg];
}

- (void)onPanelPan:(UIPanGestureRecognizer *)pan {
    if (!gPanel) return;
    CGPoint now = screen_point(pan, gPanel);
    if (pan.state == UIGestureRecognizerStateBegan) gPanLast = now;
    if (pan.state == UIGestureRecognizerStateChanged) {
        gPanel.center = CGPointMake(gPanel.center.x + now.x - gPanLast.x,
                                    gPanel.center.y + now.y - gPanLast.y);
        gPanLast = now;
    }
    if (pan.state == UIGestureRecognizerStateEnded ||
        pan.state == UIGestureRecognizerStateCancelled) {
        CGPoint target = constrained_center_for_window(gPanel, gPanel.center,
                                                        screen_bounds_for_window(gPanel), NO);
        [UIView animateWithDuration:0.20 animations:^{
            gPanel.center = target;
        }];
    }
}

- (void)closeTapped {
    if (gPanel) gPanel.hidden = YES;
}

- (void)segmentChanged:(UISegmentedControl *)control {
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
            case 1: gHP = 1000; break;
            case 2: gHP = 10000; break;
            case 3: gHP = 100000; break;
            case 4: gHP = 0x00FFFFFF; break;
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
    gAtk = -1;
    apply_table();
    [self refreshControls];
}

- (void)cdOriginalTapped {
    gCd = -1;
    apply_table();
    [self refreshControls];
}

- (void)masterChanged:(UISwitch *)sender {
    gEnabled = sender.isOn;
    apply_table();
    [self refreshControls];
}

- (void)applyTapped {
    gEnabled = YES;
    self.masterSwitch.on = YES;
    int n = apply_table();
    [self refreshControls];

    UIImpactFeedbackGenerator *h = [[UIImpactFeedbackGenerator alloc]
        initWithStyle:UIImpactFeedbackStyleLight];
    [h impactOccurred];

    if (gPanel) gPanel.hidden = YES;
    plog(@"手动应用 %d 项", n);
}

- (void)resetTapped {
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
+ (instancetype)shared;
- (void)onBallTap;
- (void)onPan:(UIPanGestureRecognizer *)g;
@end

static PVZToggle *gT = nil;

@implementation PVZToggle
+ (instancetype)shared {
    static dispatch_once_t once;
    dispatch_once(&once, ^{ gT = [PVZToggle new]; });
    return gT;
}

- (void)onBallTap {
    if (!gPanel) return;
    BOOL willShow = gPanel.hidden;
    gPanel.hidden = !willShow;
    if (willShow) {
        [UIView animateWithDuration:0.22
                              delay:0
                            options:UIViewAnimationOptionCurveEaseOut
                         animations:^{
            gPanel.alpha = 1.0;
            gPanel.transform = CGAffineTransformIdentity;
        } completion:nil];
    }
}

- (void)onPan:(UIPanGestureRecognizer *)g {
    if (!gBallWin) return;
    CGPoint now = screen_point(g, gBallWin);
    if (g.state == UIGestureRecognizerStateBegan) gPanLast = now;
    if (g.state == UIGestureRecognizerStateChanged) {
        CGPoint center = CGPointMake(gBallWin.center.x + now.x - gPanLast.x,
                                     gBallWin.center.y + now.y - gPanLast.y);
        gBallWin.center = constrained_center_for_window(gBallWin, center,
                                                        screen_safe_rect_for_window(gBallWin), NO);
        gPanLast = now;
    }
    if (g.state == UIGestureRecognizerStateEnded ||
        g.state == UIGestureRecognizerStateCancelled) {
        CGPoint target = constrained_center_for_window(gBallWin, gBallWin.center,
                                                        screen_safe_rect_for_window(gBallWin), NO);
        [UIView animateWithDuration:0.22
                              delay:0
                            options:UIViewAnimationOptionCurveEaseOut
                         animations:^{
            gBallWin.center = target;
        } completion:nil];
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
    const CGFloat BS = 48;
    gBallWin = [[PassthroughWindow alloc] initWithWindowScene:scene];
    gBallWin.windowLevel = 3001;
    gBallWin.backgroundColor = [UIColor clearColor];
    gBallWin.rootViewController = [UIViewController new];
    gBallWin.rootViewController.view.backgroundColor = [UIColor clearColor];
    CGRect safe = screen_safe_rect_for_window(gBallWin);
    gBallWin.frame = CGRectMake(CGRectGetMinX(safe) + 12,
                                CGRectGetMinY(safe) + 120, BS, BS);

    UIButton *ball = [UIButton buttonWithType:UIButtonTypeCustom];
    ball.frame = CGRectMake(0, 0, BS, BS);
    ball.backgroundColor = pvzGreen();
    ball.layer.cornerRadius = BS / 2;
    ball.layer.cornerCurve = kCACornerCurveContinuous;
    ball.layer.shadowColor = [UIColor blackColor].CGColor;
    ball.layer.shadowOpacity = 0.35;
    ball.layer.shadowRadius = 9;
    ball.layer.shadowOffset = CGSizeMake(0, 3);
    UIImageSymbolConfiguration *leafConfig =
        [UIImageSymbolConfiguration configurationWithPointSize:21 weight:UIImageSymbolWeightSemibold];
    [ball setImage:[UIImage systemImageNamed:@"leaf.fill" withConfiguration:leafConfig]
           forState:UIControlStateNormal];
    ball.tintColor = [UIColor whiteColor];
    [ball addTarget:[PVZToggle shared]
             action:@selector(onBallTap)
   forControlEvents:UIControlEventTouchUpInside];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc]
        initWithTarget:[PVZToggle shared] action:@selector(onPan:)];
    [ball addGestureRecognizer:pan];

    [gBallWin.rootViewController.view addSubview:ball];

    // ── 面板窗口: 卡片尺寸并居中屏幕 ──
    gPanel = [[PassthroughWindow alloc] initWithWindowScene:scene];
    gPanel.windowLevel = 3002;
    gPanel.backgroundColor = [UIColor clearColor];
    gPanel.rootViewController = gVC;
    [gVC loadViewIfNeeded];
    const CGFloat panelWidth = gVC.preferredContentSize.width;
    const CGFloat panelHeight = gVC.preferredContentSize.height;
    CGRect bounds = screen_bounds_for_window(gPanel);
    gPanel.frame = CGRectMake(CGRectGetMidX(bounds) - panelWidth / 2,
                              CGRectGetMidY(bounds) - panelHeight / 2,
                              panelWidth, panelHeight);
    gPanel.hidden = YES;

    [gBallWin setHidden:NO];
    [gPanel setHidden:NO];
    gPanel.hidden = YES;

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
    });
}
