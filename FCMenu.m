// FCMenu: menu de perks para Frontline Commando 3.0.4 (arm64)
#import <UIKit/UIKit.h>
#import <mach-o/dyld.h>
#import <mach-o/loader.h>

static uintptr_t base;
#define FN(type, rva) ((type)(base + (rva)))

typedef void  (*SetBool)(void *, bool, const void *);
typedef void  (*SetFloat)(void *, float, const void *);
typedef void  (*SetInt)(void *, int, const void *);
typedef void *(*GetStatic)(void *, const void *);
typedef bool  (*GetBool)(void *, const void *);
typedef float (*GetFloat)(void *, const void *);
typedef void  (*Strike)(void *, void *, const void *);

static bool wantAmmo, wantGod, wantCrit;
static int  wantScore = 1;

// Comprueba que el ejecutable sea el analizado
static bool versionOK(void) {
    static const struct { uint32_t rva, word; } chk[] = {
        {0xA26D4, 0x3900E001},
        {0xA26E4, 0x3900E401},
        {0xA26F4, 0xBD003C00},
        {0x12EBC8, 0xA9BD57F6},
        {0x142BB8, 0xB9003801},
        {0x4A434, 0xA9BE4FF4},
        {0x4D460, 0xBD409000},
        {0x104AE8, 0x14000001},
        {0x9DA1C, 0xA9BE4FF4},
        {0x9D92C, 0xA9BE4FF4},
    };
    for (size_t i = 0; i < sizeof(chk) / sizeof(chk[0]); i++)
        if (*(uint32_t *)(base + chk[i].rva) != chk[i].word) return false;
    return true;
}

// Instancia estatica de una clase il2cpp; NULL si no esta viva
static uint8_t *instanceAt(uintptr_t slot) {
    uintptr_t klass = *(uintptr_t *)(base + slot);
    if (klass < 0x100000000ULL) return NULL;
    uintptr_t fields = *(uintptr_t *)(klass + 0xA0);
    if (!fields) return NULL;
    uint8_t *obj = *(uint8_t **)fields;
    if (!obj || !*(void **)(obj + 0x10)) return NULL;   // objeto de Unity destruido
    return obj;
}
static uint8_t *gameplay(void) { return instanceAt(0x1BB6888); }
static uint8_t *player(void) {
    uint8_t *p = instanceAt(0x1BB6880);
    return (p && !p[0x18]) ? p : NULL;                  // 0x18 = m_dead
}

static void setScore(int value) {
    void *session = FN(GetStatic, 0x12EBC8)(NULL, NULL);
    if (session) FN(SetInt, 0x142BB8)(session, value, NULL);
}

@interface FCMenu : NSObject
@property (nonatomic, strong) UIButton *bubble;
@property (nonatomic, strong) UIView *panel;
@end

@implementation FCMenu {
    uint8_t *_critOwner;
    float _critOld;
}

- (void)tick {
    uint8_t *gm = gameplay();
    if (!gm) return;
    if (wantAmmo) FN(SetBool, 0xA26D4)(gm, true, NULL);
    if (wantGod)  FN(SetBool, 0xA26E4)(gm, true, NULL);
    if (wantCrit) {
        if (_critOwner != gm) { _critOwner = gm; _critOld = *(float *)(gm + 0x3C); }
        FN(SetFloat, 0xA26F4)(gm, 1.0f, NULL);
    }
    if (wantScore > 1) setScore(wantScore);
}

- (void)ammo:(UISwitch *)s {
    wantAmmo = s.on;
    uint8_t *gm = gameplay();
    if (gm && !s.on) FN(SetBool, 0xA26D4)(gm, false, NULL);
}
- (void)god:(UISwitch *)s {
    wantGod = s.on;
    uint8_t *gm = gameplay();
    if (gm && !s.on) FN(SetBool, 0xA26E4)(gm, false, NULL);
}
- (void)crit:(UISwitch *)s {
    wantCrit = s.on;
    uint8_t *gm = gameplay();
    if (!s.on) {
        if (gm && gm == _critOwner) FN(SetFloat, 0xA26F4)(gm, _critOld, NULL);
        _critOwner = NULL;
    }
}
- (void)score:(UISegmentedControl *)c {
    int values[] = {1, 2, 5};
    wantScore = values[c.selectedSegmentIndex];
    if (gameplay()) setScore(wantScore);
}
- (void)medkit {
    uint8_t *p = player();
    if (!gameplay() || !p) return;
    void *cfg = FN(GetStatic, 0x4A434)(NULL, NULL);
    if (cfg) FN(SetFloat, 0x104AE8)(p, FN(GetFloat, 0x4D460)(cfg, NULL), NULL);
}
- (void)airstrike {
    if (!gameplay() || !player()) return;
    if (!FN(GetBool, 0x9DA1C)(NULL, NULL)) FN(Strike, 0x9D92C)(NULL, NULL, NULL);
}

- (void)toggle { self.panel.hidden = !self.panel.hidden; }
- (void)drag:(UIPanGestureRecognizer *)g {
    CGPoint t = [g translationInView:g.view.superview];
    g.view.center = CGPointMake(g.view.center.x + t.x, g.view.center.y + t.y);
    [g setTranslation:CGPointZero inView:g.view.superview];
}

- (void)addSwitch:(NSString *)title y:(CGFloat)y action:(SEL)action {
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(12, y, 150, 31)];
    l.text = title; l.textColor = UIColor.whiteColor;
    UISwitch *s = [[UISwitch alloc] initWithFrame:CGRectMake(178, y, 51, 31)];
    [s addTarget:self action:action forControlEvents:UIControlEventValueChanged];
    [self.panel addSubview:l]; [self.panel addSubview:s];
}
- (void)addButton:(NSString *)title x:(CGFloat)x action:(SEL)action {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.frame = CGRectMake(x, 172, 110, 36);
    b.backgroundColor = UIColor.darkGrayColor; b.layer.cornerRadius = 8;
    [b setTitle:title forState:UIControlStateNormal];
    [b setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    [b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [self.panel addSubview:b];
}

- (void)buildIn:(UIWindow *)w {
    self.bubble = [UIButton buttonWithType:UIButtonTypeCustom];
    self.bubble.frame = CGRectMake(70, 20, 44, 44);
    self.bubble.backgroundColor = [UIColor colorWithWhite:0 alpha:0.6];
    self.bubble.layer.cornerRadius = 22;
    [self.bubble setTitle:@"FC" forState:UIControlStateNormal];
    [self.bubble addTarget:self action:@selector(toggle) forControlEvents:UIControlEventTouchUpInside];
    [self.bubble addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(drag:)]];

    self.panel = [[UIView alloc] initWithFrame:CGRectMake(120, 20, 244, 220)];
    self.panel.backgroundColor = [UIColor colorWithWhite:0 alpha:0.85];
    self.panel.layer.cornerRadius = 12;
    self.panel.hidden = YES;
    [self addSwitch:@"Municion infinita" y:10 action:@selector(ammo:)];
    [self addSwitch:@"Invencibilidad" y:48 action:@selector(god:)];
    [self addSwitch:@"Criticos" y:86 action:@selector(crit:)];
    UISegmentedControl *c = [[UISegmentedControl alloc] initWithItems:@[@"Puntos 1X", @"2X", @"5X"]];
    c.frame = CGRectMake(12, 128, 220, 32);
    c.selectedSegmentIndex = 0;
    c.backgroundColor = UIColor.lightGrayColor;
    [c addTarget:self action:@selector(score:) forControlEvents:UIControlEventValueChanged];
    [self.panel addSubview:c];
    [self addButton:@"Botiquin" x:12 action:@selector(medkit)];
    [self addButton:@"Ataque aereo" x:122 action:@selector(airstrike)];

    [w addSubview:self.panel];
    [w addSubview:self.bubble];
    [NSTimer scheduledTimerWithTimeInterval:0.25 target:self selector:@selector(tick) userInfo:nil repeats:YES];
}
@end

static FCMenu *menu;

static void install(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        UIWindow *w = UIApplication.sharedApplication.keyWindow;
        if (!w || !w.rootViewController) { install(); return; }
        if (!versionOK()) { NSLog(@"[FCMenu] version no compatible"); return; }
        menu = [FCMenu new];
        [menu buildIn:w];
    });
}

__attribute__((constructor)) static void start(void) {
    for (uint32_t i = 0; i < _dyld_image_count(); i++) {
        const struct mach_header *h = _dyld_get_image_header(i);
        if (h->filetype == MH_EXECUTE) { base = (uintptr_t)h; break; }
    }
    if (base) install();
}
