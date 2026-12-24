#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <sys/utsname.h>
#import <CommonCrypto/CommonDigest.h>
#include "unzip.h"

// Game files: the copy inside the app, or a newer one downloaded from the official release
static NSString *gRoot;
static NSString *Store(void) { return [NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSUserDomainMask, YES).firstObject stringByAppendingPathComponent:@"game"]; }
static NSString *Bundled(void) { return NSBundle.mainBundle.infoDictionary[@"CFBundleShortVersionString"]; }
static NSString *Downloaded(void) {
  NSString *v = [NSUserDefaults.standardUserDefaults stringForKey:@"game"];
  return v && [v compare:Bundled() options:NSNumericSearch] != NSOrderedAscending && [NSFileManager.defaultManager fileExistsAtPath:[NSString stringWithFormat:@"%@/%@/index.html", Store(), v]] ? v : nil;
}
static NSString *Root(void) { return Downloaded() ? [Store() stringByAppendingPathComponent:Downloaded()] : [NSBundle.mainBundle.bundlePath stringByAppendingPathComponent:@"web"]; }

// Log in File > Su iPhone > YGO Rogue > ygo-log.txt (oltre 2 MB il vecchio va in ygo-log.old.txt)
static void Log(NSString *s) {
  NSString *p = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject stringByAppendingPathComponent:@"ygo-log.txt"];
  NSFileManager *fm = NSFileManager.defaultManager;
  if ([[fm attributesOfItemAtPath:p error:nil] fileSize] > 2000000) {
    NSString *old = [p.stringByDeletingPathExtension stringByAppendingString:@".old.txt"];
    [fm removeItemAtPath:old error:nil];
    [fm moveItemAtPath:p toPath:old error:nil];
  }
  if (![fm fileExistsAtPath:p]) [fm createFileAtPath:p contents:nil attributes:nil];
  NSFileHandle *h = [NSFileHandle fileHandleForWritingAtPath:p];
  [h seekToEndOfFile];
  [h writeData:[[NSString stringWithFormat:@"%@ %@\n", NSDate.date, s] dataUsingEncoding:NSUTF8StringEncoding]];
  [h closeFile];
}

@interface VC : UIViewController <WKURLSchemeHandler, WKUIDelegate, WKNavigationDelegate, WKDownloadDelegate, WKScriptMessageHandler, UIGestureRecognizerDelegate>
@property (nonatomic, strong) WKWebView *web;
@end
@implementation VC
- (void)viewDidLoad {
  [super viewDidLoad];
  gRoot = Root();
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 8 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{ [self checkUpdate:NO]; });
  self.view.backgroundColor = UIColor.blackColor;
  WKWebViewConfiguration *c = [WKWebViewConfiguration new];
  [c setURLSchemeHandler:self forURLScheme:@"ygo"];
  c.allowsInlineMediaPlayback = YES;
  c.mediaTypesRequiringUserActionForPlayback = WKAudiovisualMediaTypeNone;
  // File già nell'app: chiude il popup "Download game data?"
  NSString *js = @"new MutationObserver(()=>document.querySelector('#web-offline-offer [data-later]')?.click()).observe(document,{childList:true,subtree:true})";
  [c.userContentController addUserScript:[[WKUserScript alloc] initWithSource:js injectionTime:WKUserScriptInjectionTimeAtDocumentStart forMainFrameOnly:YES]];
  NSString *logJs = [NSString stringWithContentsOfFile:[NSBundle.mainBundle pathForResource:@"diag" ofType:@"js"] encoding:NSUTF8StringEncoding error:nil] ?: @"";
  [c.userContentController addScriptMessageHandler:self name:@"log"];
  [c.userContentController addUserScript:[[WKUserScript alloc] initWithSource:logJs injectionTime:WKUserScriptInjectionTimeAtDocumentStart forMainFrameOnly:YES]];
  NSDictionary *info = NSBundle.mainBundle.infoDictionary;
  struct utsname u; uname(&u);
  NSDictionary *disk = [NSFileManager.defaultManager attributesOfFileSystemForPath:NSHomeDirectory() error:nil];
  NSProcessInfo *pi = NSProcessInfo.processInfo;
  Log([NSString stringWithFormat:@"--- avvio %@ (%@), iOS %@, %s, liberi %lld MB, risparmio %d, temperatura %ld", info[@"CFBundleShortVersionString"], info[@"CFBundleVersion"], UIDevice.currentDevice.systemVersion, u.machine, [disk[NSFileSystemFreeSize] longLongValue] / 1000000, pi.lowPowerModeEnabled, (long)pi.thermalState]);
  [NSNotificationCenter.defaultCenter addObserverForName:NSProcessInfoThermalStateDidChangeNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n) {
    Log([NSString stringWithFormat:@"temperatura %ld (0 ok, 3 critica)", (long)NSProcessInfo.processInfo.thermalState]);
  }];
  // tocco con tre dita: condividi il log
  UITapGestureRecognizer *three = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(menu)];
  three.numberOfTouchesRequired = 3; three.cancelsTouchesInView = NO; three.delegate = self;
  [self.view addGestureRecognizer:three];
  WKWebView *w = [[WKWebView alloc] initWithFrame:CGRectZero configuration:c];
  self.web = w;
  w.UIDelegate = self; w.navigationDelegate = self;
  w.opaque = NO; w.backgroundColor = UIColor.blackColor;
  w.translatesAutoresizingMaskIntoConstraints = NO;
  [self.view addSubview:w];
  UILayoutGuide *g = self.view.safeAreaLayoutGuide;
  [NSLayoutConstraint activateConstraints:@[
    [w.topAnchor constraintEqualToAnchor:g.topAnchor], [w.bottomAnchor constraintEqualToAnchor:g.bottomAnchor],
    [w.leadingAnchor constraintEqualToAnchor:g.leadingAnchor], [w.trailingAnchor constraintEqualToAnchor:g.trailingAnchor]]];
  [w loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:@"ygo://app/index.html"]]];
}

// Serve i file dal bundle, con Range per audio/video
- (void)webView:(WKWebView *)w startURLSchemeTask:(id<WKURLSchemeTask>)t {
  NSString *path = t.request.URL.path.length > 1 ? t.request.URL.path : @"/index.html";
  NSString *root = gRoot;
  // carte con tutti gli attributi chiedono un'icona inesistente: usa l'ultimo
  if ([path containsString:@"/attribute-"] && [path containsString:@" / "])
    path = [@"/assets/icons/pixel/attribute-" stringByAppendingString:[path componentsSeparatedByString:@" / "].lastObject];
  NSData *d = [NSData dataWithContentsOfFile:[root stringByAppendingPathComponent:path] options:NSDataReadingMappedIfSafe error:nil];
  if (!d) Log([@"404 " stringByAppendingString:path]);
  NSDictionary *types = @{@"html":@"text/html", @"js":@"text/javascript", @"mjs":@"text/javascript", @"css":@"text/css", @"json":@"application/json", @"wasm":@"application/wasm", @"png":@"image/png", @"jpg":@"image/jpeg", @"webp":@"image/webp", @"gif":@"image/gif", @"svg":@"image/svg+xml", @"mp4":@"video/mp4", @"m4a":@"audio/mp4", @"mp3":@"audio/mpeg", @"ogg":@"audio/ogg", @"woff2":@"font/woff2", @"ttf":@"font/ttf"};
  NSInteger status = d ? 200 : 404;
  NSMutableDictionary *h = [@{@"Content-Type": types[path.pathExtension.lowercaseString] ?: @"application/octet-stream", @"Accept-Ranges": @"bytes"} mutableCopy];
  NSString *range = [t.request valueForHTTPHeaderField:@"Range"];
  if (d.length && [range hasPrefix:@"bytes="]) {
    NSArray<NSString *> *p = [[range substringFromIndex:6] componentsSeparatedByString:@"-"];
    NSUInteger a = p[0].integerValue, b = p.count > 1 && p[1].length ? MIN((NSUInteger)p[1].integerValue, d.length - 1) : d.length - 1;
    if (a <= b) {
      h[@"Content-Range"] = [NSString stringWithFormat:@"bytes %lu-%lu/%lu", (unsigned long)a, (unsigned long)b, (unsigned long)d.length];
      d = [d subdataWithRange:NSMakeRange(a, b - a + 1)];
      status = 206;
    }
  }
  d = d ?: NSData.data;
  h[@"Content-Length"] = @(d.length).stringValue;
  [t didReceiveResponse:[[NSHTTPURLResponse alloc] initWithURL:t.request.URL statusCode:status HTTPVersion:@"HTTP/1.1" headerFields:h]];
  [t didReceiveData:d];
  [t didFinish];
}
- (void)webView:(WKWebView *)w stopURLSchemeTask:(id<WKURLSchemeTask>)t {}
// iOS uccide la webview per memoria: ricarica invece di schermo bianco
- (void)webViewWebContentProcessDidTerminate:(WKWebView *)w { Log(@"iOS ha chiuso la pagina (probabile memoria): ricarico"); [w reload]; }
- (void)userContentController:(WKUserContentController *)u didReceiveScriptMessage:(WKScriptMessage *)m { Log([m.body description]); }
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)a shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)b { return YES; }
- (void)show:(NSString *)m { [self ask:m field:nil cancel:NO done:^(BOOL ok, NSString *x) {}]; }
- (void)menu {
  if (self.presentedViewController) return;
  UIAlertController *m = [UIAlertController alertControllerWithTitle:[@"Game " stringByAppendingString:Downloaded() ?: Bundled()] message:nil preferredStyle:UIAlertControllerStyleActionSheet];
  [m addAction:[UIAlertAction actionWithTitle:@"Check for game update" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) { [self checkUpdate:YES]; }]];
  if (Downloaded()) [m addAction:[UIAlertAction actionWithTitle:@"Use the version inside the app" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x) {
    [NSUserDefaults.standardUserDefaults removeObjectForKey:@"game"]; gRoot = Root(); [self.web reloadFromOrigin]; }]];
  [m addAction:[UIAlertAction actionWithTitle:@"Share log" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) { [self shareLog]; }]];
  [m addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
  m.popoverPresentationController.sourceView = self.view;
  [self presentViewController:m animated:YES completion:nil];
}
- (void)checkUpdate:(BOOL)manual {
  NSURL *u = [NSURL URLWithString:@"https://api.github.com/repos/Thronior/ygo-rogue-duelist/releases/latest"];
  [[NSURLSession.sharedSession dataTaskWithURL:u completionHandler:^(NSData *d, NSURLResponse *r, NSError *e) {
    NSDictionary *j = d ? [NSJSONSerialization JSONObjectWithData:d options:0 error:nil] : nil;
    NSString *tag = [j isKindOfClass:NSDictionary.class] ? j[@"tag_name"] : nil;
    NSString *v = [tag hasPrefix:@"v"] ? [tag substringFromIndex:1] : nil, *url = nil, *sha = nil;
    if (v) for (NSDictionary *a in j[@"assets"]) if ([a[@"name"] isEqual:[NSString stringWithFormat:@"web-%@.zip", v]]) {
      url = a[@"browser_download_url"]; sha = [a[@"digest"] isKindOfClass:NSString.class] ? a[@"digest"] : nil; }
    dispatch_async(dispatch_get_main_queue(), ^{
      NSString *cur = Downloaded() ?: Bundled();
      BOOL newer = url && sha && [v compare:cur options:NSNumericSearch] == NSOrderedDescending;
      Log([NSString stringWithFormat:@"aggiornamento: in uso %@, ufficiale %@", cur, v ?: @"non raggiungibile"]);
      if (!newer && !manual) return;
      if (!url || !sha) { [self show:@"Could not check for updates. Try again later."]; return; }
      NSString *m = newer ? [NSString stringWithFormat:@"Game %@ is available (you have %@). About 260 MB, saves are kept.", v, cur] : [NSString stringWithFormat:@"Up to date (%@). Download the game files again (about 260 MB)?", cur];
      [self ask:m field:nil cancel:YES done:^(BOOL ok, NSString *x) { if (ok) [self install:v url:url sha:sha]; }];
    });
  }] resume];
}
- (void)install:(NSString *)v url:(NSString *)url sha:(NSString *)sha {
  UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Updating" message:@"Downloading… keep the app open" preferredStyle:UIAlertControllerStyleAlert];
  __block NSTimer *timer;
  UIApplication.sharedApplication.idleTimerDisabled = YES;
  NSURLSessionDownloadTask *t = [NSURLSession.sharedSession downloadTaskWithURL:[NSURL URLWithString:url] completionHandler:^(NSURL *file, NSURLResponse *r, NSError *e) {
    NSString *err = file ? [self unpack:file.path version:v sha:sha] : e.localizedDescription;
    dispatch_async(dispatch_get_main_queue(), ^{
      [timer invalidate]; UIApplication.sharedApplication.idleTimerDisabled = NO;
      Log([NSString stringWithFormat:@"aggiornamento %@: %@", v, err ?: @"installato"]);
      void (^next)(void) = ^{
        if (err) { if (e.code != NSURLErrorCancelled) [self show:err]; return; }
        [NSUserDefaults.standardUserDefaults setObject:v forKey:@"game"]; gRoot = Root(); [self.web reloadFromOrigin];
      };
      if (a.presentingViewController) [a dismissViewControllerAnimated:YES completion:next]; else next();
    });
  }];
  [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:^(UIAlertAction *x) { [t cancel]; }]];
  [self presentViewController:a animated:YES completion:nil];
  timer = [NSTimer scheduledTimerWithTimeInterval:1 repeats:YES block:^(NSTimer *x) {
    double p = t.progress.fractionCompleted;
    a.message = p < 1 ? [NSString stringWithFormat:@"Downloading… %d%%\nKeep the app open", (int)(p * 100)] : @"Installing…";
  }];
  [t resume];
}
// verify, extract, patch, swap. Returns an error message or nil
- (NSString *)unpack:(NSString *)zip version:(NSString *)v sha:(NSString *)sha {
  NSData *d = [NSData dataWithContentsOfFile:zip options:NSDataReadingMappedIfSafe error:nil];
  unsigned char h[CC_SHA256_DIGEST_LENGTH]; CC_SHA256(d.bytes, (CC_LONG)d.length, h);
  NSMutableString *hex = [NSMutableString stringWithString:@"sha256:"];
  for (int i = 0; i < CC_SHA256_DIGEST_LENGTH; i++) [hex appendFormat:@"%02x", h[i]];
  if (![hex isEqualToString:sha]) return @"Download damaged (checksum mismatch). Try again.";
  NSFileManager *fm = NSFileManager.defaultManager;
  NSString *tmp = [Store() stringByAppendingPathComponent:@"new"], *dst = [Store() stringByAppendingPathComponent:v];
  [fm removeItemAtPath:tmp error:nil];
  [fm createDirectoryAtPath:tmp withIntermediateDirectories:YES attributes:nil error:nil];
  [[NSURL fileURLWithPath:Store()] setResourceValue:@YES forKey:NSURLIsExcludedFromBackupKey error:nil];
  if (unzip_to(zip.fileSystemRepresentation, tmp.fileSystemRepresentation) < 1 || ![fm fileExistsAtPath:[tmp stringByAppendingPathComponent:@"index.html"]]) {
    [fm removeItemAtPath:tmp error:nil]; return @"Could not unpack the game. Check free space (about 1 GB)."; }
  for (NSString *f in [fm contentsOfDirectoryAtPath:tmp error:nil]) if ([f.pathExtension isEqualToString:@"js"]) {
    NSString *p = [tmp stringByAppendingPathComponent:f];
    NSString *old = [NSString stringWithContentsOfFile:p encoding:NSUTF8StringEncoding error:nil];
    NSString *fixed = [old stringByReplacingOccurrencesOfString:@"await request(path,{cache:" withString:@"await request(path.replace(/#(?=\\d+\\.)/g,'%23'),{cache:"];
    if (fixed && ![fixed isEqualToString:old]) [fixed writeToFile:p atomically:YES encoding:NSUTF8StringEncoding error:nil];
  }
  [fm removeItemAtPath:dst error:nil];
  if (![fm moveItemAtPath:tmp toPath:dst error:nil]) return @"Could not install the update.";
  for (NSString *f in [fm contentsOfDirectoryAtPath:Store() error:nil]) if (![f isEqualToString:v]) [fm removeItemAtPath:[Store() stringByAppendingPathComponent:f] error:nil];
  return nil;
}
- (void)shareLog {
  if (self.presentedViewController) return;
  NSURL *f = [[NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject URLByAppendingPathComponent:@"ygo-log.txt"];
  UIActivityViewController *a = [[UIActivityViewController alloc] initWithActivityItems:@[f] applicationActivities:nil];
  a.popoverPresentationController.sourceView = self.view;
  [self presentViewController:a animated:YES completion:nil];
}
- (void)didReceiveMemoryWarning { [super didReceiveMemoryWarning]; Log(@"avviso memoria iOS"); }

// alert/confirm/prompt: senza questi confirm() torna sempre false
- (void)ask:(NSString *)m field:(NSString *)def cancel:(BOOL)cancel done:(void (^)(BOOL, NSString *))done {
  UIAlertController *a = [UIAlertController alertControllerWithTitle:nil message:m preferredStyle:UIAlertControllerStyleAlert];
  if (def) [a addTextFieldWithConfigurationHandler:^(UITextField *f) { f.text = def; }];
  if (cancel) [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:^(UIAlertAction *x) { done(NO, nil); }]];
  __weak UIAlertController *wa = a;
  [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) { done(YES, wa.textFields.firstObject.text); }]];
  [self presentViewController:a animated:YES completion:nil];
}
- (void)webView:(WKWebView *)w runJavaScriptAlertPanelWithMessage:(NSString *)m initiatedByFrame:(WKFrameInfo *)f completionHandler:(void (^)(void))h {
  [self ask:m field:nil cancel:NO done:^(BOOL ok, NSString *s) { h(); }];
}
- (void)webView:(WKWebView *)w runJavaScriptConfirmPanelWithMessage:(NSString *)m initiatedByFrame:(WKFrameInfo *)f completionHandler:(void (^)(BOOL))h {
  [self ask:m field:nil cancel:YES done:^(BOOL ok, NSString *s) { h(ok); }];
}
- (void)webView:(WKWebView *)w runJavaScriptTextInputPanelWithPrompt:(NSString *)m defaultText:(NSString *)d initiatedByFrame:(WKFrameInfo *)f completionHandler:(void (^)(NSString *))h {
  [self ask:m field:d ?: @"" cancel:YES done:^(BOOL ok, NSString *s) { h(ok ? s : nil); }];
}

// "Export save backup" finisce nell'app File
- (void)webView:(WKWebView *)w decidePolicyForNavigationAction:(WKNavigationAction *)a decisionHandler:(void (^)(WKNavigationActionPolicy))h {
  if (a.shouldPerformDownload) h(WKNavigationActionPolicyDownload);
  else if ([a.request.URL.scheme hasPrefix:@"http"] && (!a.targetFrame || a.targetFrame.isMainFrame)) {
    [UIApplication.sharedApplication openURL:a.request.URL options:@{} completionHandler:nil];
    h(WKNavigationActionPolicyCancel);
  } else h(WKNavigationActionPolicyAllow);
}
- (void)webView:(WKWebView *)w navigationAction:(WKNavigationAction *)a didBecomeDownload:(WKDownload *)d { d.delegate = self; }
- (void)download:(WKDownload *)d decideDestinationUsingResponse:(NSURLResponse *)r suggestedFilename:(NSString *)n completionHandler:(void (^)(NSURL *))h {
  NSURL *u = [[NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject URLByAppendingPathComponent:n];
  [NSFileManager.defaultManager removeItemAtURL:u error:nil];
  h(u);
}
- (void)downloadDidFinish:(WKDownload *)d {
  [self ask:@"Backup saved in Files › On My iPhone › YGO Rogue" field:nil cancel:NO done:^(BOOL ok, NSString *s) {}];
}
@end

@interface Scene : UIResponder <UIWindowSceneDelegate>
@property (strong, nonatomic) UIWindow *window;
@end
@implementation Scene
- (void)scene:(UIScene *)s willConnectToSession:(UISceneSession *)ss options:(UISceneConnectionOptions *)o {
  self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)s];
  self.window.rootViewController = [VC new];
  [self.window makeKeyAndVisible];
}
@end
@interface App : UIResponder <UIApplicationDelegate>
@end
@implementation App
@end
int main(int argc, char *argv[]) {
  @autoreleasepool { return UIApplicationMain(argc, argv, nil, @"App"); }
}
