#import <UIKit/UIKit.h>
#import <sys/mman.h>
#import <libkern/OSCacheControl.h>
#import <errno.h>

static NSString *RunJIT(BOOL rwx) {
    size_t size = 4096;
    int prot = PROT_READ | PROT_WRITE | (rwx ? PROT_EXEC : 0);
    uint32_t *mem = mmap(NULL, size, prot, MAP_PRIVATE | MAP_ANON, -1, 0);
    if (mem == MAP_FAILED) return [NSString stringWithFormat:@"mmap: ошибка %d", errno];
    mem[0] = 0xE3A0002A; // mov r0, #42
    mem[1] = 0xE12FFF1E; // bx lr
    if (!rwx && mprotect(mem, size, PROT_READ | PROT_EXEC) != 0) {
        int e = errno;
        munmap(mem, size);
        return [NSString stringWithFormat:@"mprotect: ошибка %d", e];
    }
    sys_icache_invalidate(mem, 8);
    int result = ((int (*)(void))mem)();
    munmap(mem, size);
    return result == 42 ? @"РАБОТАЕТ" : [NSString stringWithFormat:@"неверный результат %d", result];
}

@interface VC : UIViewController
@property (nonatomic, strong) UILabel *label;
@end

@implementation VC
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor whiteColor];
    self.label = [[UILabel alloc] initWithFrame:CGRectMake(20, 60, 500, 120)];
    self.label.numberOfLines = 0;
    NSString *last = [[NSUserDefaults standardUserDefaults] stringForKey:@"running"];
    self.label.text = last ? [NSString stringWithFormat:@"В прошлый раз упало на тесте %@", last] : @"Нажми тест";
    [self.view addSubview:self.label];
    [self addButton:@"Тест 1 (RWX)" y:200 tag:1];
    [self addButton:@"Тест 2 (RW -> RX)" y:280 tag:0];
}
- (void)addButton:(NSString *)title y:(CGFloat)y tag:(NSInteger)tag {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeRoundedRect];
    b.frame = CGRectMake(20, y, 300, 60);
    b.tag = tag;
    [b setTitle:title forState:UIControlStateNormal];
    [b addTarget:self action:@selector(test:) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:b];
}
- (void)test:(UIButton *)b {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    NSString *name = b.tag ? @"1" : @"2";
    [d setObject:name forKey:@"running"];
    [d synchronize];
    NSString *result = RunJIT(b.tag == 1);
    [d removeObjectForKey:@"running"];
    [d synchronize];
    self.label.text = [NSString stringWithFormat:@"Тест %@: %@", name, result];
}
@end

@interface AppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation AppDelegate
- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    self.window.rootViewController = [VC new];
    [self.window makeKeyAndVisible];
    return YES;
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([AppDelegate class]));
    }
}
