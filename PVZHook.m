// PVZHook.dylib — PvZ 3.19.0 运行时数值面板
// 关键约束(实测): 植物表 __DATA/__data, vm 0x103ace5c0, stride 0x30, 53 项
//   +0x10 冷却档  +0x14 冷却变体  +0x18 阳光  +0x1C 生命  +0x20 标记  +0x24 攻击间隔  +0x28 名称指针
// 冷却为 0 会 fdiv 除零 -> inf -> 转 int 越界 -> PAC 崩溃, 所以冷却下限 1

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#include <dlfcn.h>
#include <mach-o/dyld.h>
#include <libkern/OSCacheControl.h>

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

static int gSun = 0, gHP = 0x00FFFFFF, gAtk = 1, gCd = 1;
static BOOL gEnabled = YES;

static inline void flush_icache(void *p, size_t n) {
    sys_icache_invalidate((void *)p, n);
}

// 在 pvz 镜像里定位 __data 段里那张植物表
static void *find_table(void) {
    for (uint32_t i = 0; i < _dyld_image_count(); i++) {
        const char *name = _dyld_get_image_name(i);
        if (!name) continue;
        if (!strstr(name, "/pvz.app/pvz")) continue;
        intptr_t slide = _dyld_get_image_vmaddr_slide(i);
        return (void *)(slide + TABLE_OFF);
    }
    return NULL;
}

static int apply_table(void) {
    if (!gEnabled) return 0;
    uint8_t *t = (uint8_t *)find_table();
    if (!t) { plog(@"未找到植物表"); return 0; }

    long ps = sysconf(_SC_PAGESIZE);
    uintptr_t begin = (uintptr_t)t;
    uintptr_t end = begin + (uintptr_t)COUNT * STRIDE;
    uintptr_t pg = begin & ~(uintptr_t)(ps - 1);
    size_t len = (end - pg + ps - 1) & ~(size_t)(ps - 1);
    if (mprotect((void *)pg, len, PROT_READ | PROT_WRITE) != 0) {
        plog(@"mprotect 失败");
        return 0;
    }

    int n = 0;
    for (int i = 0; i < COUNT; i++) {
        uint8_t *row = t + (uint32_t)i * STRIDE;
        uint32_t seed = *(uint32_t *)row;
        if (seed >= (uint32_t)COUNT) continue;   // 空槽
        *(uint32_t *)(row + 0x18) = (uint32_t)gSun;  // 阳光
        *(uint32_t *)(row + 0x1C) = (uint32_t)gHP;   // 生命
        *(uint32_t *)(row + 0x24) = (uint32_t)gAtk;  // 攻击间隔
        *(uint32_t *)(row + 0x10) = (uint32_t)gCd;   // 冷却档
        n++;
    }
    flush_icache(t, (size_t)COUNT * STRIDE);
    mprotect((void *)pg, len, PROT_READ);
    plog(@"已应用 %d 项 阳光%d 生命%d 攻速%d 冷却%d", n, gSun, gHP, gAtk, gCd);
    return n;
}

// ═══════════ 窗口基类：命中测试透传 ═══════════
// 面板/悬浮球窗口默认全屏覆盖时会把所有触摸吃掉 -> 游戏中点击失效
// 这里只让子视图自己接收触摸，窗口本身永不拦截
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
@interface PVZPanelVC : UIViewController
@property (nonatomic, strong) NSMutableArray<UISlider *> *sliders;
@property (nonatomic, strong) NSMutableArray<UILabel *> *valueLabels;
@end

// 全局在安装时赋值, 先声明以便 UI 类内部引用
static UIWindow *gPanel = nil;
static UIWindow *gBallWin = nil;
static PVZPanelVC *gVC = nil;@implementation PVZPanelVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];

    const CGFloat W = 340, PAD = 16, ROW = 74;

    // 玻璃卡片
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(0, 0, W, 0)];
    card.backgroundColor = [UIColor colorWithRed:0.08 green:0.09 blue:0.13 alpha:0.94];
    card.layer.cornerRadius = 22;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.layer.borderWidth = 1.0;
    card.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.09].CGColor;
    card.layer.shadowColor = [UIColor blackColor].CGColor;
    card.layer.shadowOpacity = 0.45;
    card.layer.shadowRadius = 24;
    card.layer.shadowOffset = CGSizeMake(0, 8);
    [self.view addSubview:card];

    // 标题栏
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(PAD, 18, 200, 24)];
    title.text = @"植物属性";
    title.font = [UIFont systemFontOfSize:20 weight:UIFontWeightSemibold];
    title.textColor = [UIColor whiteColor];
    [card addSubview:title];

    UILabel *sub = [[UILabel alloc] initWithFrame:CGRectMake(PAD, 42, 220, 16)];
    sub.text = @"实时修改 · 拖动即生效";
    sub.font = [UIFont systemFontOfSize:11];
    sub.textColor = [UIColor colorWithWhite:1.0 alpha:0.34];
    [card addSubview:sub];

    // 关闭按钮
    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(W - PAD - 28, 18, 28, 28);
    [close setImage:[UIImage systemImageNamed:@"xmark"]
           forState:UIControlStateNormal];
    close.tintColor = [UIColor colorWithWhite:1.0 alpha:0.45];
    close.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.07];
    close.layer.cornerRadius = 14;
    [close addTarget:self action:@selector(closeTapped)
    forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:close];

    // 分隔线
    UIView *line = [[UIView alloc] initWithFrame:CGRectMake(PAD, 68, W - PAD * 2, 1)];
    line.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.07];
    [card addSubview:line];

    NSArray *names = @[@"阳光价格", @"植物生命", @"攻击间隔", @"冷却档位"];
    NSArray *hints = @[@"0 = 免费种植", @"越大越耐打", @"越小出手越快", @"1 = 最快"];
    const CGFloat maxv[4] = {600, 1000000, 300, 60};
    const int initv[4] = {gSun, gHP, gAtk, gCd};

    self.sliders = [NSMutableArray array];
    self.valueLabels = [NSMutableArray array];

    for (int i = 0; i < 4; i++) {
        CGFloat y = 82 + i * ROW;

        UILabel *nm = [[UILabel alloc] initWithFrame:CGRectMake(PAD, y, 160, 20)];
        nm.text = names[i];
        nm.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
        nm.textColor = [UIColor colorWithWhite:1.0 alpha:0.92];
        [card addSubview:nm];

        UILabel *hint = [[UILabel alloc] initWithFrame:CGRectMake(PAD, y + 20, 200, 14)];
        hint.text = hints[i];
        hint.font = [UIFont systemFontOfSize:10];
        hint.textColor = [UIColor colorWithWhite:1.0 alpha:0.28];
        [card addSubview:hint];

        // 数值徽标
        UILabel *val = [[UILabel alloc] initWithFrame:CGRectMake(W - PAD - 76, y, 76, 20)];
        val.text = [NSString stringWithFormat:@"%d", initv[i]];
        val.font = [UIFont monospacedDigitSystemFontOfSize:14 weight:UIFontWeightSemibold];
        val.textColor = [UIColor colorWithRed:0.35 green:0.78 blue:1.0 alpha:1.0];
        val.textAlignment = NSTextAlignmentRight;
        [card addSubview:val];
        [self.valueLabels addObject:val];

        UISlider *s = [[UISlider alloc] initWithFrame:CGRectMake(PAD, y + 34, W - PAD * 2, 26)];
        s.minimumValue = 0;
        s.maximumValue = maxv[i];
        s.value = initv[i];
        s.tag = i;
        s.minimumTrackTintColor = [UIColor colorWithRed:0.35 green:0.78 blue:1.0 alpha:1.0];
        s.maximumTrackTintColor = [UIColor colorWithWhite:1.0 alpha:0.16];
        [s addTarget:self action:@selector(sliderChanged:)
    forControlEvents:UIControlEventValueChanged];
        [card addSubview:s];
        [self.sliders addObject:s];
    }

    CGFloat by = 82 + 4 * ROW - 4;

    UIButton *apply = [UIButton buttonWithType:UIButtonTypeSystem];
    apply.frame = CGRectMake(PAD, by, W - PAD * 2, 44);
    [apply setTitle:@"应用到所有植物" forState:UIControlStateNormal];
    [apply setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    apply.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    apply.backgroundColor = [UIColor colorWithRed:0.35 green:0.60 blue:1.0 alpha:1.0];
    apply.layer.cornerRadius = 12;
    [apply addTarget:self action:@selector(applyTapped)
    forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:apply];

    UIButton *reset = [UIButton buttonWithType:UIButtonTypeSystem];
    reset.frame = CGRectMake(PAD, by + 50, W - PAD * 2, 34);
    [reset setTitle:@"还原原版数值" forState:UIControlStateNormal];
    [reset setTitleColor:[UIColor colorWithWhite:1.0 alpha:0.42] forState:UIControlStateNormal];
    reset.titleLabel.font = [UIFont systemFontOfSize:12];
    [reset addTarget:self action:@selector(resetTapped)
    forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:reset];

    CGFloat total = by + 96;
    card.frame = CGRectMake(0, 0, W, total);
    self.view.frame = CGRectMake(0, 0, W, total);
    self.preferredContentSize = CGSizeMake(W, total);
}- (void)closeTapped {
    if (gPanel) gPanel.hidden = YES;
}

- (void)sliderChanged:(UISlider *)s {
    int v = (int)lroundf(s.value);
    if (s.tag >= 2 && v < 1) v = 1;   // 攻速/冷却下限 1, 防除零

    UILabel *lab = self.valueLabels[s.tag];
    lab.text = [NSString stringWithFormat:@"%d", v];

    switch (s.tag) {
        case 0: gSun = v; break;
        case 1: gHP  = v; break;
        case 2: gAtk = v; break;
        case 3: gCd  = v; break;
    }
    apply_table();
}

- (void)applyTapped {
    gEnabled = YES;
    int n = apply_table();

    UIImpactFeedbackGenerator *h = [[UIImpactFeedbackGenerator alloc]
        initWithStyle:UIImpactFeedbackStyleLight];
    [h impactOccurred];

    if (gPanel) {
        gPanel.hidden = YES;
    }
    plog(@"手动应用 %d 项", n);
}

- (void)resetTapped {
    gSun = 0; gHP = 0x00FFFFFF; gAtk = 1; gCd = 1; gEnabled = YES;
    const CGFloat vals[4] = {(CGFloat)gSun, (CGFloat)gHP, (CGFloat)gAtk, (CGFloat)gCd};
    for (int i = 0; i < 4; i++) {
        UISlider *s = self.sliders[i];
        s.value = vals[i];
        [self sliderChanged:s];
    }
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
    UIView *ball = g.view;
    CGPoint p = [g translationInView:ball.superview];
    ball.center = CGPointMake(ball.center.x + p.x, ball.center.y + p.y);
    [g setTranslation:CGPointZero inView:ball.superview];
}
@end// ═══════════ 存档修改 ═══════════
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
    const CGFloat BS = 56;
    gBallWin = [[PassthroughWindow alloc] initWithWindowScene:scene];
    gBallWin.frame = CGRectMake(10, 150, BS, BS);
    gBallWin.windowLevel = 3001;
    gBallWin.backgroundColor = [UIColor clearColor];
    gBallWin.rootViewController = [UIViewController new];
    gBallWin.rootViewController.view.backgroundColor = [UIColor clearColor];

    UIButton *ball = [UIButton buttonWithType:UIButtonTypeCustom];
    ball.frame = CGRectMake(0, 0, BS, BS);
    ball.backgroundColor = [UIColor colorWithRed:0.35 green:0.60 blue:1.0 alpha:0.92];
    ball.layer.cornerRadius = BS / 2;
    ball.layer.shadowColor = [UIColor blackColor].CGColor;
    ball.layer.shadowOpacity = 0.4;
    ball.layer.shadowRadius = 10;
    ball.layer.shadowOffset = CGSizeMake(0, 3);
    ball.titleLabel.font = [UIFont systemFontOfSize:18 weight:UIFontWeightBold];
    [ball setTitle:@"P" forState:UIControlStateNormal];
    [ball setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [ball addTarget:[PVZToggle shared]
             action:@selector(onBallTap)
   forControlEvents:UIControlEventTouchUpInside];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc]
        initWithTarget:[PVZToggle shared] action:@selector(onPan:)];
    [ball addGestureRecognizer:pan];

    [gBallWin.rootViewController.view addSubview:ball];

    // ── 面板窗口: 尺寸只包住卡片 ──
    gPanel = [[PassthroughWindow alloc] initWithWindowScene:scene];
    gPanel.windowLevel = 3002;
    gPanel.backgroundColor = [UIColor clearColor];
    gPanel.rootViewController = gVC;
    gPanel.hidden = YES;

    [gBallWin setHidden:NO];
    [gPanel setHidden:NO];
    gPanel.hidden = YES;

    plog(@"UI 已安装 ballWin=%.0fx%.0f", gBallWin.frame.size.width,
         gBallWin.frame.size.height);
}// 到期时间必须落在 int32 内, 否则按 32 位读成负数 -> 显示 1970 年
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