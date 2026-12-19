// PVZHook.m — PvZ iOS 3.19.0 游戏内挂 dylib（运行时数值调节面板）
//
// 植物定义表: imageBase + 0x3ACE5C0, stride 0x30, 53 项
//   +0x00 seedType
//   +0x10 cooldown        必须 > 0（0 会在 pvz+0x6b3fe8 除零 → inf → 转 int 越界 → PAC 崩）
//   +0x14 cooldownAlt     同上
//   +0x18 sun cost
//   +0x1C hp
//   +0x24 attackInterval
//   +0x28 namePtr         勿动

#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <sys/mman.h>
#include <unistd.h>
#include <dlfcn.h>
#include <string.h>

static const uintptr_t TABLE_OFF = 0x3ACE5C0;
static const int STRIDE = 0x30;
static const int COUNT  = 53;

static int  gSun = 0;
static int  gHP  = 0x00FFFFFF;
static int  gAtk = 1;
static int  gCd  = 1;
static BOOL gEnabled = YES;

static void plog(NSString *fmt, ...) {
    va_list ap; va_start(ap, fmt);
    NSString *s = [[NSString alloc] initWithFormat:fmt arguments:ap];
    va_end(ap);
    fprintf(stderr, "[PVZHook] %s\n", s.UTF8String);
    fflush(stderr);
}

static uintptr_t pvz_base(void) {
    static uintptr_t cached = 0;
    if (cached) return cached;
    Dl_info info;
    if (dladdr((void *)&pvz_base, &info) && info.dli_fname &&
        strstr(info.dli_fname, "/pvz.app/")) {
        cached = (uintptr_t)info.dli_fbase;
    }
    return cached;
}

static int apply_table(void) {
    uintptr_t b = pvz_base();
    if (!b) { plog(@"pvz image 未找到"); return 0; }
    if (!gEnabled) { plog(@"已停用"); return 0; }

    uint8_t *t = (uint8_t *)(b + TABLE_OFF);
    long ps = sysconf(_SC_PAGESIZE);
    uintptr_t pg = (uintptr_t)t & ~(uintptr_t)(ps - 1);
    size_t len = (size_t)(COUNT * STRIDE) + (size_t)ps;
    if (mprotect((void *)pg, len, PROT_READ | PROT_WRITE) != 0) {
        plog(@"mprotect 失败 errno=%d", errno);
        return 0;
    }

    int n = 0;
    for (int i = 0; i < COUNT; i++) {
        uint8_t *r = t + (size_t)i * STRIDE;
        uint32_t seed = *(uint32_t *)(r + 0x00);
        if (seed >= COUNT) continue;
        *(uint32_t *)(r + 0x10) = (uint32_t)(gCd  > 0 ? gCd : 1);
        *(uint32_t *)(r + 0x14) = (uint32_t)(gCd  > 0 ? gCd : 1);
        *(uint32_t *)(r + 0x18) = (uint32_t)gSun;
        *(uint32_t *)(r + 0x1C) = (uint32_t)gHP;
        if (gAtk > 0) *(uint32_t *)(r + 0x24) = (uint32_t)gAtk;
        n++;
    }
    plog(@"已写入 %d 项 | 阳光=%d 生命=%d 攻速=%d 冷却=%d", n, gSun, gHP, gAtk, gCd);
    return n;
}

// ═══════════════════════ 面板 ═══════════════════════

@class PVZPanelVC;

static PVZPanelVC *gVC   = nil;
static UIWindow  *gPanel = nil;
static UIWindow  *gBall  = nil;

@interface PVZPanelVC : UIViewController
@property (nonatomic, strong) NSMutableArray<UISlider *> *sliders;
@property (nonatomic, strong) NSMutableArray<UILabel *>  *labels;
- (void)togglePanel;
@end

@interface PVZToggle : NSObject
+ (instancetype)shared;
- (void)onBallTap;
@end

@implementation PVZToggle
+ (instancetype)shared {
    static PVZToggle *o; static dispatch_once_t t;
    dispatch_once(&t, ^{ o = [PVZToggle new]; });
    return o;
}
- (void)onBallTap { [gVC togglePanel]; }
@end

@implementation PVZPanelVC

- (void)viewDidLoad {
    [super viewDidLoad];
    const CGFloat W = 330, ROW = 66;

    self.view.backgroundColor = [UIColor colorWithRed:0.06 green:0.06 blue:0.10 alpha:0.97];
    self.view.layer.cornerRadius = 14;
    self.view.layer.masksToBounds = YES;

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(14, 8, 230, 24)];
    title.text = @"PvZ 面板（实时生效）";
    title.font = [UIFont boldSystemFontOfSize:16];
    title.textColor = [UIColor whiteColor];
    [self.view addSubview:title];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(W - 66, 6, 56, 30);
    [close setTitle:@"收起" forState:UIControlStateNormal];
    [close addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:close];

    NSArray<NSString *> *names = @[@"阳光", @"生命", @"攻速", @"冷却"];
    const CGFloat maxv[4] = {2000, 100000, 400, 40};
    const int initv[4] = {gSun, gHP, gAtk, gCd};

    self.sliders = [NSMutableArray array];
    self.labels  = [NSMutableArray array];

    for (int i = 0; i < 4; i++) {
        CGFloat y = 40 + i * ROW;

        UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(14, y, W - 28, 18)];
        l.text = [NSString stringWithFormat:@"%@：%d", names[i], initv[i]];
        l.font = [UIFont systemFontOfSize:13];
        l.textColor = [UIColor colorWithWhite:0.85 alpha:1];
        [self.view addSubview:l];
        [self.labels addObject:l];

        UISlider *s = [[UISlider alloc] initWithFrame:CGRectMake(14, y + 20, W - 28, 30)];
        s.minimumValue = 0;
        s.maximumValue = maxv[i];
        s.value = initv[i];
        s.tag = i;
        [s addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];
        [self.view addSubview:s];
        [self.sliders addObject:s];
    }

    CGFloat by = 40 + 4 * ROW + 4;
    UIButton *apply = [UIButton buttonWithType:UIButtonTypeSystem];
    apply.frame = CGRectMake(14, by, (W - 42) / 2, 34);
    [apply setTitle:@"立即应用" forState:UIControlStateNormal];
    [apply addTarget:self action:@selector(applyTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:apply];

    UIButton *reset = [UIButton buttonWithType:UIButtonTypeSystem];
    reset.frame = CGRectMake(W / 2 + 7, by, (W - 42) / 2, 34);
    [reset setTitle:@"重置默认" forState:UIControlStateNormal];
    [reset addTarget:self action:@selector(resetTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:reset];
}

- (void)togglePanel {
    if (!gPanel) return;
    gPanel.hidden = !gPanel.hidden;
    if (!gPanel.hidden) [gPanel makeKeyAndVisible];
}

- (void)closeTapped { gPanel.hidden = YES; }

- (void)sliderChanged:(UISlider *)s {
    static NSString *keys[4] = {@"阳光", @"生命", @"攻速", @"冷却"};
    int v = (int)lroundf(s.value);
    if (s.tag >= 2 && v < 1) v = 1;   // 攻速/冷却下限 1，防除零

    UILabel *l = self.labels[s.tag];
    l.text = [NSString stringWithFormat:@"%@：%d", keys[s.tag], v];

    switch (s.tag) {
        case 0: gSun = v; break;
        case 1: gHP  = v; break;
        case 2: gAtk = v; break;
        case 3: gCd  = v; break;
    }
    apply_table();   // 拖动即生效
}

- (void)applyTapped {
    gEnabled = YES;
    int n = apply_table();
    UIAlertController *a = [UIAlertController
        alertControllerWithTitle:(n > 0 ? @"已应用" : @"写入失败")
        message:[NSString stringWithFormat:@"补丁 %d 项\n阳光 %d / 生命 %d / 攻速 %d / 冷却 %d",
                 n, gSun, gHP, gAtk, gCd]
        preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"好"
                                         style:UIAlertActionStyleDefault
                                       handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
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

// ═══════════════════════ 安装 ═══════════════════════

static UIWindowScene *find_scene(void) {
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]]) return (UIWindowScene *)s;
    }
    return nil;
}

static void install_ui(void) {
    UIWindowScene *scene = find_scene();
    if (!scene) { plog(@"未找到 UIWindowScene"); return; }

    gVC = [PVZPanelVC new];

    // 悬浮球
    UIWindow *bw = [[UIWindow alloc] initWithWindowScene:scene];
    bw.windowLevel = 3001;
    bw.backgroundColor = [UIColor clearColor];
    UIViewController *bvc = [UIViewController new];
    bvc.view.backgroundColor = [UIColor clearColor];
    bw.rootViewController = bvc;

    UIButton *ball = [UIButton buttonWithType:UIButtonTypeSystem];
    ball.frame = CGRectMake(8, 140, 48, 48);
    ball.backgroundColor = [UIColor colorWithRed:0.12 green:0.48 blue:0.95 alpha:0.85];
    ball.layer.cornerRadius = 24;
    ball.layer.masksToBounds = YES;
    [ball setTitle:@"挂" forState:UIControlStateNormal];
    [ball setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    ball.titleLabel.font = [UIFont boldSystemFontOfSize:20];
    [ball addTarget:[PVZToggle shared]
             action:@selector(onBallTap)
   forControlEvents:UIControlEventTouchUpInside];
    [bvc.view addSubview:ball];
    gBall = bw;

    // 面板窗口
    const CGFloat W = 330, H = 40 + 4 * 66 + 50;
    UIWindow *pw = [[UIWindow alloc] initWithWindowScene:scene];
    pw.windowLevel = 3002;
    pw.frame = CGRectMake(16, 64, W, H);
    pw.backgroundColor = [UIColor colorWithRed:0.06 green:0.06 blue:0.10 alpha:0.97];
    pw.layer.cornerRadius = 14;
    pw.layer.masksToBounds = YES;
    pw.rootViewController = gVC;
    gPanel = pw;
    pw.hidden = YES;

    [bw makeKeyAndVisible];
    [pw makeKeyAndVisible];
    pw.hidden = YES;

    plog(@"悬浮球 + 面板已安装");
}

__attribute__((constructor))
static void pvz_init(void) {
    plog(@"dylib loaded");
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(7 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        apply_table();
        install_ui();
    });
}