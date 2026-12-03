#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <PhotosUI/PhotosUI.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <objc/runtime.h>
#import <QuartzCore/QuartzCore.h>
#import <ImageIO/ImageIO.h>
#import <math.h>

static NSString * const PTKey = @"pt_";
static NSString *K(NSString *s) { return [PTKey stringByAppendingString:s]; }
static NSUserDefaults *UD(void) { return NSUserDefaults.standardUserDefaults; }
static BOOL B(NSString *s, BOOL d) { id v=[UD() objectForKey:K(s)]; return v ? [v boolValue] : d; }
static void SB(NSString *s, BOOL v) { [UD() setBool:v forKey:K(s)]; }
static UIWindow *PTWindow(void) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) if (scene.activationState==UISceneActivationStateForegroundActive && [scene isKindOfClass:UIWindowScene.class]) for (UIWindow *w in ((UIWindowScene *)scene).windows) if (w.isKeyWindow) return w;
    return nil;
}
static UIViewController *PTTop(void) {
    UIViewController *v=PTWindow().rootViewController;
    while (v.presentedViewController) v=v.presentedViewController;
    return v;
}
static UIImage *PTImage(void) { NSData *d=[UD() dataForKey:K(@"inbox_image")]; return d ? [UIImage imageWithData:d] : nil; }

@interface PTMapVC : UIViewController <WKNavigationDelegate>
@property(nonatomic,strong) WKWebView *web;
- (void)close;
@end
@implementation PTMapVC
- (void)viewDidLoad { [super viewDidLoad]; self.view.backgroundColor=UIColor.blackColor; WKWebViewConfiguration *c=[WKWebViewConfiguration new]; self.web=[[WKWebView alloc] initWithFrame:self.view.bounds configuration:c]; self.web.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight; [self.view addSubview:self.web]; NSString *url=B(@"cycle_map",NO)?@"https://www.openstreetmap.org/#map=12/0/0&layers=C":@"https://www.openstreetmap.org"; [self.web loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:url]]]; UIButton *x=[UIButton buttonWithType:UIButtonTypeSystem]; x.frame=CGRectMake(16,54,76,42); x.backgroundColor=[UIColor colorWithWhite:0 alpha:.8]; x.layer.cornerRadius=12; [x setTitle:@"Close" forState:UIControlStateNormal]; [x setTitleColor:UIColor.whiteColor forState:UIControlStateNormal]; [x addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside]; [self.view addSubview:x]; }
- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }
@end

@interface PTMenuVC : UIViewController <PHPickerViewControllerDelegate, UIDocumentPickerDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property(nonatomic,strong) UIScrollView *scroll;
@property(nonatomic,strong) UITextField *search;
@property(nonatomic,strong) NSArray<NSString *> *items;
- (void)close;
- (void)filter;
- (void)drawRows;
- (void)select:(UIButton *)sender;
- (void)note:(NSString *)message;
- (void)pickImage:(BOOL)gif;
- (void)previewImage;
- (void)closeImagePreview;
- (void)chooseOpacity;
- (void)chooseRing;
- (void)bannerOptions;
- (void)bannerStyleOptions;
- (void)bannerSizeOptions;
- (void)chooseTheme;
- (void)applyTheme;
- (void)chooseTransparency;
- (void)brightness;
- (void)exportSettings;
- (void)importExportSettings;
- (void)reorderFeatures;
- (void)diagnostics;
- (void)regionPreview;
- (void)usernames;
- (void)resetSettings;
@end

@interface PTManager : NSObject
@property(nonatomic,strong) UIButton *gear;
@property(nonatomic,strong) UIButton *mapButton;
@property(nonatomic,strong) UIImageView *inboxWallpaper;
@property(nonatomic,strong) UILabel *localBadge;
@property(nonatomic,strong) UILabel *localBanner;
@property(nonatomic,strong) UILabel *localCount;
@property(nonatomic,strong) UIImageView *bannerGIFView;
- (UIColor *)color:(NSString *)s;
@property(nonatomic,strong) UIView *settingsShortcut;
@property(nonatomic,assign) BOOL busy;
+ (instancetype)shared;
- (void)openMenu;
- (void)refresh;
- (BOOL)containsSettingsLabel:(UIView *)view;
- (void)openMap;
- (UILabel *)label:(NSString *)text frame:(CGRect)frame bg:(UIColor *)background;
@end

@implementation PTManager
+ (instancetype)shared { static PTManager *m; static dispatch_once_t once; dispatch_once(&once,^{m=[PTManager new];}); return m; }
- (void)openMenu { if (self.busy) return; UIViewController *top=PTTop(); if (!top) return; PTMenuVC *v=[PTMenuVC new]; v.modalPresentationStyle=UIModalPresentationOverFullScreen; v.modalTransitionStyle=UIModalTransitionStyleCrossDissolve; [top presentViewController:v animated:YES completion:nil]; }
- (UILabel *)label:(NSString *)text frame:(CGRect)r bg:(UIColor *)bg { UILabel *l=[[UILabel alloc] initWithFrame:r]; l.text=text; l.textAlignment=NSTextAlignmentCenter; l.textColor=UIColor.whiteColor; l.font=[UIFont boldSystemFontOfSize:13]; l.backgroundColor=bg; l.layer.cornerRadius=12; l.clipsToBounds=YES; l.userInteractionEnabled=NO; return l; }
- (void)refresh {
    UIWindow *w=PTWindow(); if (!w) return;
    if (!self.gear) { self.gear=[UIButton buttonWithType:UIButtonTypeSystem]; self.gear.frame=CGRectMake(w.bounds.size.width-54,105,42,42); self.gear.autoresizingMask=UIViewAutoresizingFlexibleLeftMargin; self.gear.layer.cornerRadius=21; self.gear.backgroundColor=[UIColor colorWithRed:.04 green:.36 blue:.56 alpha:.92]; self.gear.layer.borderWidth=1; self.gear.layer.borderColor=UIColor.whiteColor.CGColor; [self.gear setTitle:@"⚙" forState:UIControlStateNormal]; [self.gear setTitleColor:UIColor.whiteColor forState:UIControlStateNormal]; [self.gear addTarget:self action:@selector(openMenu) forControlEvents:UIControlEventTouchUpInside]; }
    if (!self.gear.superview) [w addSubview:self.gear]; self.gear.hidden=B(@"hide_launcher",NO)||B(@"safe_mode",NO); [w bringSubviewToFront:self.gear];
    if (!self.mapButton) { self.mapButton=[UIButton buttonWithType:UIButtonTypeSystem]; self.mapButton.frame=CGRectMake(w.bounds.size.width-54,155,42,42); self.mapButton.autoresizingMask=UIViewAutoresizingFlexibleLeftMargin; self.mapButton.layer.cornerRadius=21; self.mapButton.backgroundColor=[UIColor colorWithRed:.12 green:.48 blue:.32 alpha:.94]; [self.mapButton setTitle:@"⌖" forState:UIControlStateNormal]; [self.mapButton setTitleColor:UIColor.whiteColor forState:UIControlStateNormal]; [self.mapButton addTarget:self action:@selector(openMap) forControlEvents:UIControlEventTouchUpInside]; }
    if (!self.mapButton.superview) [w addSubview:self.mapButton]; self.mapButton.hidden=B(@"hide_map_shortcut",NO)||B(@"safe_mode",NO); [w bringSubviewToFront:self.mapButton];
    if (!self.settingsShortcut) { UIButton *entry=[UIButton buttonWithType:UIButtonTypeSystem]; entry.frame=CGRectMake((w.bounds.size.width-166)/2,w.bounds.size.height-104,166,42); entry.autoresizingMask=UIViewAutoresizingFlexibleTopMargin|UIViewAutoresizingFlexibleLeftMargin|UIViewAutoresizingFlexibleRightMargin; entry.backgroundColor=[UIColor colorWithRed:.03 green:.3 blue:.43 alpha:.94]; entry.layer.cornerRadius=14; [entry setTitle:@"Parallel IPA Settings" forState:UIControlStateNormal]; [entry setTitleColor:UIColor.whiteColor forState:UIControlStateNormal]; [entry addTarget:self action:@selector(openMenu) forControlEvents:UIControlEventTouchUpInside]; self.settingsShortcut=entry; }
    if (!self.settingsShortcut.superview) [w addSubview:self.settingsShortcut]; self.settingsShortcut.hidden=! [self containsSettingsLabel:w.rootViewController.view] || B(@"safe_mode",NO); [w bringSubviewToFront:self.settingsShortcut];
    if (B(@"preview_story_ring",NO)) { UIView *root=w.rootViewController.view; root.layer.borderWidth=3; NSString *c=[UD() stringForKey:K(@"ring_color")]?:@"#25D7B4"; root.layer.borderColor=[self color:c].CGColor; } else { w.rootViewController.view.layer.borderWidth=0; }
    if (!self.localBadge) self.localBadge=[self label:@"✓ LOCAL PREVIEW" frame:CGRectMake(14,165,132,26) bg:[UIColor colorWithRed:.1 green:.42 blue:.88 alpha:.95]];
    if (!self.localBanner) self.localBanner=[self label:@"LOCAL PROFILE BANNER" frame:CGRectMake(14,200,w.bounds.size.width-28,54) bg:[UIColor colorWithRed:.08 green:.24 blue:.48 alpha:.94]];
    if (!self.localCount) self.localCount=[self label:@"Inbox  +99  (LOCAL PREVIEW)" frame:CGRectMake(14,260,220,32) bg:[UIColor colorWithRed:.76 green:.16 blue:.23 alpha:.95]];
    for (UIView *v in @[self.localBadge,self.localBanner,self.localCount]) if (!v.superview) [w addSubview:v];
    self.localBadge.hidden=!B(@"local_badge",NO)||B(@"safe_mode",NO); self.localBanner.hidden=!B(@"local_banner",NO)||B(@"safe_mode",NO); self.localCount.hidden=!B(@"local_count",NO)||B(@"safe_mode",NO);
    self.localBanner.text=[UD() stringForKey:K(@"banner_text")]?:@"LOCAL PROFILE BANNER";
    CGFloat bannerHeight=[UD() objectForKey:K(@"banner_height")]?[[UD() objectForKey:K(@"banner_height")] floatValue]:54.0;
    self.localBanner.frame=CGRectMake(14,200,w.bounds.size.width-28,bannerHeight);
    NSString *bannerColor=[UD() stringForKey:K(@"banner_color")];
    if([bannerColor isEqual:@"Rose"]) self.localBanner.backgroundColor=[UIColor colorWithRed:.68 green:.12 blue:.28 alpha:.95];
    else if([bannerColor isEqual:@"Violet"]) self.localBanner.backgroundColor=[UIColor colorWithRed:.34 green:.16 blue:.62 alpha:.95];
    else if([bannerColor isEqual:@"Gold"]) self.localBanner.backgroundColor=[UIColor colorWithRed:.56 green:.38 blue:.04 alpha:.95];
    else self.localBanner.backgroundColor=[UIColor colorWithRed:.08 green:.24 blue:.48 alpha:.94];
    self.localBanner.alpha=1.0;
    if(B(@"reduced_motion",NO)) [self.localBanner.layer removeAnimationForKey:@"pt_banner_pulse"];
    else if(![self.localBanner.layer animationForKey:@"pt_banner_pulse"]) { CABasicAnimation *pulse=[CABasicAnimation animationWithKeyPath:@"opacity"]; pulse.fromValue=@0.72; pulse.toValue=@1.0; pulse.duration=[UD() objectForKey:K(@"banner_speed")]?[[UD() objectForKey:K(@"banner_speed")] doubleValue]:1.4; pulse.autoreverses=YES; pulse.repeatCount=HUGE_VALF; [self.localBanner.layer addAnimation:pulse forKey:@"pt_banner_pulse"]; }
    NSData *gifData=[UD() dataForKey:K(@"banner_gif_data")];
    if (gifData && B(@"local_banner",NO)) {
        if (!self.bannerGIFView) { self.bannerGIFView=[[UIImageView alloc] initWithFrame:self.localBanner.frame]; self.bannerGIFView.contentMode=UIViewContentModeScaleAspectFill; self.bannerGIFView.clipsToBounds=YES; self.bannerGIFView.layer.cornerRadius=12; }
        CGImageSourceRef source=CGImageSourceCreateWithData((__bridge CFDataRef)gifData,NULL);
        if (source) { size_t count=CGImageSourceGetCount(source); NSMutableArray *frames=[NSMutableArray array]; NSTimeInterval duration=0; for(size_t i=0;i<count && i<80;i++){ CGImageRef cg=CGImageSourceCreateImageAtIndex(source,i,NULL); if(cg){[frames addObject:[UIImage imageWithCGImage:cg]]; CGImageRelease(cg); duration+=0.08;} } if(frames.count>1) self.bannerGIFView.animationImages=frames; self.bannerGIFView.animationDuration=MAX(0.2,duration); if(frames.count>1 && !B(@"reduced_motion",NO)) [self.bannerGIFView startAnimating]; else [self.bannerGIFView stopAnimating]; CFRelease(source); }
        if (!self.bannerGIFView.superview) [w addSubview:self.bannerGIFView]; self.bannerGIFView.hidden=NO; self.localBanner.hidden=YES;
    } else { self.bannerGIFView.hidden=YES; self.localBanner.hidden=!B(@"local_banner",NO)||B(@"safe_mode",NO); }
    UIImage *img=PTImage(); if (img && B(@"inbox_wallpaper_preview",NO)) { if (!self.inboxWallpaper) { self.inboxWallpaper=[[UIImageView alloc] initWithFrame:CGRectMake(10,300,w.bounds.size.width-20,180)]; self.inboxWallpaper.contentMode=UIViewContentModeScaleAspectFill; self.inboxWallpaper.clipsToBounds=YES; self.inboxWallpaper.layer.cornerRadius=16; self.inboxWallpaper.userInteractionEnabled=NO; } self.inboxWallpaper.image=img; self.inboxWallpaper.alpha=[UD() objectForKey:K(@"wallpaper_opacity")]?[[UD() objectForKey:K(@"wallpaper_opacity")] floatValue]:.75; self.inboxWallpaper.hidden=NO; if (!self.inboxWallpaper.superview) [w addSubview:self.inboxWallpaper]; } else self.inboxWallpaper.hidden=YES;
    for (UIView *v in @[self.localBadge,self.localBanner,self.localCount,self.inboxWallpaper?:[UIView new]]) [w bringSubviewToFront:v];
}
- (BOOL)containsSettingsLabel:(UIView *)view { if(!view||view.hidden||view.alpha<.05)return NO; if([view isKindOfClass:UILabel.class]){NSString *text=((UILabel *)view).text.lowercaseString; if([text containsString:@"settings and privacy"])return YES;} if(view.accessibilityLabel.length && [view.accessibilityLabel.lowercaseString containsString:@"settings and privacy"])return YES; for(UIView *sub in view.subviews) if([self containsSettingsLabel:sub])return YES; return NO; }
- (UIColor *)color:(NSString *)s { if ([s isEqual:@"#FF4D6D"]) return [UIColor colorWithRed:1 green:.3 blue:.43 alpha:1]; if ([s isEqual:@"#FFD84D"]) return [UIColor colorWithRed:1 green:.85 blue:.3 alpha:1]; if ([s isEqual:@"#A56EFF"]) return [UIColor colorWithRed:.65 green:.43 blue:1 alpha:1]; return [UIColor colorWithRed:.1 green:.84 blue:.7 alpha:1]; }
- (void)openMap { PTMapVC *v=[PTMapVC new]; v.modalPresentationStyle=UIModalPresentationFullScreen; [PTTop() presentViewController:v animated:YES completion:nil]; }
@end

@implementation PTMenuVC
- (void)viewDidLoad {
 [super viewDidLoad]; self.view.backgroundColor=[[UIColor blackColor] colorWithAlphaComponent:.48]; CGFloat width=MIN(self.view.bounds.size.width-24,520), height=self.view.bounds.size.height*.84; UIView *card=[[UIView alloc] initWithFrame:CGRectMake((self.view.bounds.size.width-width)/2,(self.view.bounds.size.height-height)/2,width,height)]; card.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleTopMargin|UIViewAutoresizingFlexibleBottomMargin; card.backgroundColor=[UIColor colorWithRed:.93 green:.98 blue:1 alpha:.98]; card.layer.cornerRadius=24; card.clipsToBounds=YES; [self.view addSubview:card];
 UILabel *title=[[UILabel alloc] initWithFrame:CGRectMake(18,10,width-70,32)]; title.text=@"Parallel IPA • Local Tools"; title.font=[UIFont systemFontOfSize:20 weight:UIFontWeightBold]; title.textColor=[UIColor colorWithRed:.03 green:.24 blue:.36 alpha:1]; [card addSubview:title]; UIButton *close=[UIButton buttonWithType:UIButtonTypeSystem]; close.frame=CGRectMake(width-52,8,42,36); [close setTitle:@"✕" forState:UIControlStateNormal]; [close addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside]; [card addSubview:close];
 self.search=[[UITextField alloc] initWithFrame:CGRectMake(14,48,width-28,38)]; self.search.borderStyle=UITextBorderStyleRoundedRect; self.search.placeholder=@"Search features"; self.search.clearButtonMode=UITextFieldViewModeWhileEditing; [self.search addTarget:self action:@selector(filter) forControlEvents:UIControlEventEditingChanged]; [card addSubview:self.search];
 self.scroll=[[UIScrollView alloc] initWithFrame:CGRectMake(12,94,width-24,height-106)]; self.scroll.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight; [card addSubview:self.scroll];
 self.items=@[@"1 • Choose inbox background image",@"2 • Preview / crop inbox image",@"3 • Wallpaper opacity and tint",@"4 • Separate inbox / chat wallpaper preview",@"5 • Reset inbox wallpaper",@"6 • OpenStreetMap FYP shortcut",@"7 • Location permission information",@"8 • Toggle map style preview",@"9 • Custom story-ring color preview",@"10 • Local animated profile banner preview",@"11 • Choose GIF for local banner preview",@"12 • Banner color / size / speed",@"13 • Local verified-style badge preview",@"14 • Local +99 inbox-count preview",@"15 • Menu gradient preset",@"16 • Menu transparency / corner radius",@"17 • Reorder menu options",@"18 • Hide / show launcher",@"19 • Search features (type above)",@"20 • Reduced motion",@"21 • Haptic feedback",@"22 • Brightness shortcut",@"23 • Export / import settings",@"24 • Reset all local settings",@"25 • Integration diagnostics",@"26 • TikTok compatibility check",@"27 • Safe mode",@"28 • Local region display preview",@"29 • Rare username suggestions (manual availability check)"];
 NSArray *savedOrder=[UD() arrayForKey:K(@"item_order")];
 if (savedOrder.count==self.items.count) { NSMutableArray *ordered=[NSMutableArray array]; for(NSNumber *n in savedOrder){NSInteger i=n.integerValue-1; if(i>=0 && i<self.items.count)[ordered addObject:self.items[i]];} if(ordered.count==self.items.count) self.items=ordered; }
 [self drawRows];
}
- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)filter { [self drawRows]; }
- (void)drawRows { for (UIView *v in self.scroll.subviews) [v removeFromSuperview]; NSString *q=self.search.text.lowercaseString?:@""; CGFloat y=0,w=self.scroll.bounds.size.width; NSInteger visible=0; for (NSInteger i=0;i<self.items.count;i++) { NSString *s=self.items[i]; if (q.length && [s.lowercaseString rangeOfString:q].location==NSNotFound) continue; UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem]; b.frame=CGRectMake(0,y,w,46); b.tag=[[[s componentsSeparatedByString:@" •"] firstObject] integerValue]; b.contentHorizontalAlignment=UIControlContentHorizontalAlignmentLeft; b.titleLabel.numberOfLines=2; b.titleLabel.font=[UIFont systemFontOfSize:13 weight:UIFontWeightSemibold]; b.backgroundColor=[UIColor colorWithRed:.02 green:.28 blue:.4 alpha:.88]; b.layer.cornerRadius=11; [b setTitle:[NSString stringWithFormat:@"  %@",s] forState:UIControlStateNormal]; [b setTitleColor:UIColor.whiteColor forState:UIControlStateNormal]; [b addTarget:self action:@selector(select:) forControlEvents:UIControlEventTouchUpInside]; [self.scroll addSubview:b]; y+=52; visible++; } self.scroll.contentSize=CGSizeMake(w,MAX(y,self.scroll.bounds.size.height+1)); if (!visible) { UILabel *l=[[UILabel alloc] initWithFrame:CGRectMake(4,8,w-8,40)]; l.text=@"No matching feature"; [self.scroll addSubview:l]; } }
- (void)select:(UIButton *)sender {
 NSInteger n=sender.tag; NSUserDefaults *ud=UD(); PTManager *m=PTManager.shared; if (B(@"haptics",YES)) [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight] impactOccurred];
 switch(n) {
 case 1: [self pickImage:NO]; break;
 case 2: [self previewImage]; break;
 case 3: [self chooseOpacity]; break;
 case 4: SB(@"separate_chat_preview",!B(@"separate_chat_preview",NO)); [self note:B(@"separate_chat_preview",NO)?@"Separate chat wallpaper preview enabled.":@"Separate chat wallpaper preview disabled."]; break;
 case 5: [ud removeObjectForKey:K(@"inbox_image")]; SB(@"inbox_wallpaper_preview",NO); [m refresh]; [self note:@"Local wallpaper cleared."]; break;
 case 6: [m openMap]; break;
 case 7: [self note:@"This build does not request location. The map opens OpenStreetMap without reading device location. iOS location requires permission text in TikTok's own app bundle."]; break;
 case 8: SB(@"cycle_map",!B(@"cycle_map",NO)); [self note:@"Map layer preference saved; OSM cycling layer is a preview and may depend on tile availability."]; break;
 case 9: [self chooseRing]; break;
 case 10: SB(@"local_banner",!B(@"local_banner",NO)); [m refresh]; [self note:@"This banner preview appears only on this device."]; break;
 case 11: [self pickImage:YES]; break;
 case 12: [self bannerOptions]; break;
 case 13: SB(@"local_badge",!B(@"local_badge",NO)); [m refresh]; [self note:@"Local badge preview only; it does not verify an account or appear to others."]; break;
 case 14: SB(@"local_count",!B(@"local_count",NO)); [m refresh]; [self note:@"Local count preview only; TikTok unread-message state is unchanged."]; break;
 case 15: [self chooseTheme]; break;
 case 16: [self chooseTransparency]; break;
 case 17: [self reorderFeatures]; break;
 case 18: { BOOL hide=!B(@"hide_launcher",NO); SB(@"hide_launcher",hide); SB(@"hide_map_shortcut",hide); [m refresh]; [self note:@"The gear and map shortcuts were updated. Use the 3-finger tap gesture to reopen the menu."]; break; }
 case 19: [self.search becomeFirstResponder]; break;
 case 20: SB(@"reduced_motion",!B(@"reduced_motion",NO)); [m refresh]; [self note:B(@"reduced_motion",NO)?@"Reduced motion enabled.":@"Reduced motion disabled."]; break;
 case 21: SB(@"haptics",!B(@"haptics",YES)); [self note:@"Haptics preference saved."]; break;
 case 22: [self brightness]; break;
 case 23: [self importExportSettings]; break;
 case 24: [self resetSettings]; break;
 case 25: [self diagnostics]; break;
 case 26: [self note:[NSString stringWithFormat:@"Runtime: %@\niOS: %@\nSafe local overlay mode; no TikTok private selectors are hooked.",NSBundle.mainBundle.bundleIdentifier,UIDevice.currentDevice.systemVersion]]; break;
 case 27: SB(@"safe_mode",!B(@"safe_mode",NO)); [m refresh]; [self note:B(@"safe_mode",NO)?@"Safe mode enabled: overlays are hidden.":@"Safe mode disabled."]; break;
 case 28: [self regionPreview]; break;
 case 29: [self usernames]; break;
 default: break;
 }
}
- (void)note:(NSString *)s { UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Parallel IPA" message:s preferredStyle:UIAlertControllerStyleAlert]; [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }
- (void)pickImage:(BOOL)gif { if(!gif){ UIImagePickerController *p=[UIImagePickerController new]; p.sourceType=UIImagePickerControllerSourceTypePhotoLibrary; p.allowsEditing=YES; p.delegate=self; [self presentViewController:p animated:YES completion:nil]; return; } PHPickerConfiguration *c=[[PHPickerConfiguration alloc] init]; c.selectionLimit=1; c.filter=PHPickerFilter.imagesFilter; PHPickerViewController *p=[[PHPickerViewController alloc] initWithConfiguration:c]; p.delegate=self; objc_setAssociatedObject(p,@selector(picker:didFinishPicking:),@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC); [self presentViewController:p animated:YES completion:nil]; }
- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary<UIImagePickerControllerInfoKey,id> *)info { UIImage *img=info[UIImagePickerControllerEditedImage]?:info[UIImagePickerControllerOriginalImage]; NSData *data=img?UIImageJPEGRepresentation(img,.88):nil; [picker dismissViewControllerAnimated:YES completion:^{ if(data){[UD() setObject:data forKey:K(@"inbox_image")]; SB(@"inbox_wallpaper_preview",YES); [PTManager.shared refresh]; [self note:@"Cropped image saved to the local wallpaper preview."]; } }]; }
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker { [picker dismissViewControllerAnimated:YES completion:nil]; }
- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results { BOOL gif=[objc_getAssociatedObject(picker,@selector(picker:didFinishPicking:)) boolValue]; [picker dismissViewControllerAnimated:YES completion:nil]; NSItemProvider *provider=results.firstObject.itemProvider; if (!provider) return; if (gif && [provider hasItemConformingToTypeIdentifier:UTTypeGIF.identifier]) { [provider loadDataRepresentationForTypeIdentifier:UTTypeGIF.identifier completionHandler:^(NSData *data,NSError *err){ if(data) dispatch_async(dispatch_get_main_queue(),^{ [UD() setObject:data forKey:K(@"banner_gif_data")]; SB(@"local_banner",YES); [PTManager.shared refresh]; [self note:@"GIF saved for a local preview. It is not uploaded or shared."]; }); }]; } else if ([provider canLoadObjectOfClass:UIImage.class]) { [provider loadObjectOfClass:UIImage.class completionHandler:^(id<NSItemProviderReading> object,NSError *error){ UIImage *img=(UIImage *)object; NSData *data=UIImageJPEGRepresentation(img,.88); if(data) dispatch_async(dispatch_get_main_queue(),^{ [UD() setObject:data forKey:K(@"inbox_image")]; SB(@"inbox_wallpaper_preview",YES); [PTManager.shared refresh]; [self note:@"Image saved to the local wallpaper preview."]; }); }]; } }
- (void)previewImage { UIImage *img=PTImage(); if (!img) { [self note:@"Choose an image first."]; return; } UIViewController *v=[UIViewController new]; v.view.backgroundColor=UIColor.blackColor; UIImageView *iv=[[UIImageView alloc] initWithFrame:CGRectInset(v.view.bounds,12,80)]; iv.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight; iv.image=img; iv.contentMode=UIViewContentModeScaleAspectFit; [v.view addSubview:iv]; v.modalPresentationStyle=UIModalPresentationFullScreen; UIButton *c=[UIButton buttonWithType:UIButtonTypeSystem]; c.frame=CGRectMake(20,45,72,38); [c setTitle:@"Done" forState:UIControlStateNormal]; [c addTarget:self action:@selector(closeImagePreview) forControlEvents:UIControlEventTouchUpInside]; [v.view addSubview:c]; [self presentViewController:v animated:YES completion:nil]; }
- (void)closeImagePreview { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)chooseOpacity { UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Wallpaper opacity" message:@"Choose 25%, 50%, 75%, or 100%." preferredStyle:UIAlertControllerStyleActionSheet]; for(NSNumber *n in @[@.25,@.5,@.75,@1.0]) [a addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"%.0f%%",n.floatValue*100] style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[UD() setObject:n forKey:K(@"wallpaper_opacity")]; [PTManager.shared refresh];}]]; [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }
- (void)chooseRing { UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Local story ring preview" message:nil preferredStyle:UIAlertControllerStyleActionSheet]; NSArray *names=@[@"Mint",@"Rose",@"Gold",@"Violet"]; NSArray *hex=@[@"#25D7B4",@"#FF4D6D",@"#FFD84D",@"#A56EFF"]; for(NSInteger i=0;i<names.count;i++){NSString *h=hex[i]; [a addAction:[UIAlertAction actionWithTitle:names[i] style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[UD() setObject:h forKey:K(@"ring_color")]; SB(@"preview_story_ring",YES); [PTManager.shared refresh];}]];} [a addAction:[UIAlertAction actionWithTitle:@"Turn off" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x){SB(@"preview_story_ring",NO); [PTManager.shared refresh];}]]; [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }
- (void)bannerOptions { UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Local banner preview" message:@"Choose preview text, color, size, and pulse speed. Nothing is uploaded." preferredStyle:UIAlertControllerStyleAlert]; [a addTextFieldWithConfigurationHandler:^(UITextField *f){f.text=[UD() stringForKey:K(@"banner_text")]?:@"LOCAL PROFILE BANNER"; f.placeholder=@"Banner text";}]; [a addAction:[UIAlertAction actionWithTitle:@"Save text / show" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){NSString *s=a.textFields.firstObject.text; [UD() setObject:(s.length?s:@"LOCAL PROFILE BANNER") forKey:K(@"banner_text")]; SB(@"local_banner",YES); [self bannerStyleOptions]; [PTManager.shared refresh];}]]; [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }
- (void)bannerStyleOptions { UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Banner styling" message:nil preferredStyle:UIAlertControllerStyleActionSheet]; for(NSString *color in @[@"Blue",@"Rose",@"Violet",@"Gold"]) [a addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"Color: %@",color] style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[UD() setObject:color forKey:K(@"banner_color")]; [PTManager.shared refresh]; [self bannerSizeOptions];}]]; [a addAction:[UIAlertAction actionWithTitle:@"Choose size / speed" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[self bannerSizeOptions];}]]; [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }
- (void)bannerSizeOptions { UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Banner size and pulse" message:nil preferredStyle:UIAlertControllerStyleActionSheet]; NSDictionary *options=@{@"Compact • slow":@[@42,@2.2],@"Regular • normal":@[@54,@1.4],@"Large • fast":@[@72,@.8]}; for(NSString *label in options) [a addAction:[UIAlertAction actionWithTitle:label style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[UD() setObject:options[label][0] forKey:K(@"banner_height")]; [UD() setObject:options[label][1] forKey:K(@"banner_speed")]; [PTManager.shared.localBanner.layer removeAnimationForKey:@"pt_banner_pulse"]; [PTManager.shared refresh];}]]; [a addAction:[UIAlertAction actionWithTitle:@"Done" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }
- (void)chooseTheme { UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Menu theme" message:@"Choose a local preset." preferredStyle:UIAlertControllerStyleActionSheet]; NSArray *v=@[@"White Sea Blue",@"Midnight Purple",@"Sunset Rose",@"Emerald Mint",@"OLED Black"]; for(NSString *s in v) [a addAction:[UIAlertAction actionWithTitle:s style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[UD() setObject:s forKey:K(@"theme")]; [self applyTheme];}]]; [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }
- (void)applyTheme { NSString *t=[UD() stringForKey:K(@"theme")]?:@"White Sea Blue"; UIColor *bg=[t isEqual:@"OLED Black"]?UIColor.blackColor:([t isEqual:@"Midnight Purple"]?[UIColor colorWithRed:.2 green:.08 blue:.35 alpha:.98]:[UIColor colorWithRed:.93 green:.98 blue:1 alpha:.98]); for(UIView *v in self.view.subviews) if (v.layer.cornerRadius > 0) v.backgroundColor=bg; }
- (void)chooseTransparency { UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Overlay opacity" message:@"Opacity preference saved locally; menu card remains readable." preferredStyle:UIAlertControllerStyleActionSheet]; for(NSNumber *n in @[@.7,@.85,@1.0]) [a addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"%.0f%%",n.floatValue*100] style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[UD() setObject:n forKey:K(@"menu_alpha")]; self.view.backgroundColor=[[UIColor blackColor] colorWithAlphaComponent:1-n.floatValue];}]]; [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }
- (void)brightness { UIScreen *s=UIScreen.mainScreen; CGFloat old=[[UD() objectForKey:K(@"old_brightness")] floatValue]; if(old<=0){[UD() setObject:@(s.brightness) forKey:K(@"old_brightness")]; s.brightness=1; [self note:@"Brightness set to maximum. Tap again to restore saved level."];} else {s.brightness=old; [UD() removeObjectForKey:K(@"old_brightness")]; [self note:@"Saved brightness restored."];} }
- (void)exportSettings { NSMutableDictionary *d=[NSMutableDictionary new]; for(NSString *key in @[@"inbox_image",@"wallpaper_opacity",@"separate_chat_preview",@"cycle_map",@"ring_color",@"preview_story_ring",@"local_banner",@"banner_text",@"local_badge",@"local_count",@"theme",@"hide_launcher",@"reduced_motion",@"haptics",@"safe_mode",@"region_preview"]) {id x=[UD() objectForKey:K(key)]; if(x)d[key]=[x isKindOfClass:NSData.class]?[x base64EncodedStringWithOptions:0]:x;} NSError *e=nil; NSData *data=[NSJSONSerialization dataWithJSONObject:d options:NSJSONWritingPrettyPrinted error:&e]; if(e){[self note:e.localizedDescription];return;} NSURL *url=[NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:@"ParallelIPA-settings.json"]]; [data writeToURL:url atomically:YES]; UIActivityViewController *a=[[UIActivityViewController alloc] initWithActivityItems:@[url] applicationActivities:nil]; [self presentViewController:a animated:YES completion:nil]; }
- (void)importExportSettings { UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Settings backup" message:@"Export current local preferences or import a JSON backup." preferredStyle:UIAlertControllerStyleActionSheet]; [a addAction:[UIAlertAction actionWithTitle:@"Export JSON" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[self exportSettings];}]]; [a addAction:[UIAlertAction actionWithTitle:@"Import JSON" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){UIDocumentPickerViewController *p=[[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeJSON] asCopy:YES]; p.delegate=self; [self presentViewController:p animated:YES completion:nil];}]]; [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls { NSURL *url=urls.firstObject; BOOL access=[url startAccessingSecurityScopedResource]; NSData *data=[NSData dataWithContentsOfURL:url]; if(access)[url stopAccessingSecurityScopedResource]; NSError *e=nil; id obj=data?[NSJSONSerialization JSONObjectWithData:data options:0 error:&e]:nil; if(![obj isKindOfClass:NSDictionary.class]){[self note:e.localizedDescription?:@"Could not read settings JSON."];return;} NSSet *allowed=[NSSet setWithArray:@[@"inbox_image",@"wallpaper_opacity",@"separate_chat_preview",@"cycle_map",@"ring_color",@"preview_story_ring",@"local_banner",@"banner_text",@"local_badge",@"local_count",@"theme",@"hide_launcher",@"reduced_motion",@"haptics",@"safe_mode",@"region_preview",@"item_order",@"banner_color",@"banner_height",@"banner_speed"]]; for(NSString *key in obj) if([allowed containsObject:key]){id value=obj[key]; if([key isEqual:@"inbox_image"] && [value isKindOfClass:NSString.class]) value=[[NSData alloc] initWithBase64EncodedString:value options:0]; if(value)[UD() setObject:value forKey:K(key)];} [PTManager.shared refresh]; [self note:@"Settings imported. Images and local previews remain local to this app."]; }
- (void)reorderFeatures { UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Move feature to top" message:@"Choose a row to prioritize in this menu." preferredStyle:UIAlertControllerStyleActionSheet]; for(NSString *item in self.items){ NSInteger feature=[[[item componentsSeparatedByString:@" •"] firstObject] integerValue]; if(feature==17)continue; [a addAction:[UIAlertAction actionWithTitle:item style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){ NSMutableArray *order=[NSMutableArray array]; for(NSString *s in self.items)[order addObject:@([[[s componentsSeparatedByString:@" •"] firstObject] integerValue])]; NSNumber *wanted=@(feature); [order removeObject:wanted]; [order insertObject:wanted atIndex:0]; [UD() setObject:order forKey:K(@"item_order")]; NSMutableArray *next=[NSMutableArray array]; for(NSNumber *n in order){for(NSString *s in self.items)if([[[s componentsSeparatedByString:@" •"] firstObject] integerValue]==n.integerValue){[next addObject:s];break;}} self.items=next; [self drawRows]; }]]; } [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }
- (void)diagnostics { NSString *m=[NSString stringWithFormat:@"Bundle: %@\niOS: %@\nLauncher: %@\nMap button: %@\nWallpaper image: %@\nNo guessed app selectors or Logos hooks are used. Visual elements in this prototype are local overlays, not injected into TikTok's private inbox/profile cells.",NSBundle.mainBundle.bundleIdentifier,UIDevice.currentDevice.systemVersion,PTManager.shared.gear?@"created":@"pending",PTManager.shared.mapButton?@"created":@"pending",PTImage()?@"chosen":@"none"]; [self note:m]; }
- (void)regionPreview { UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Local region preview" message:@"This is a label only. It does not change account country, device locale, or server-side region." preferredStyle:UIAlertControllerStyleAlert]; [a addTextFieldWithConfigurationHandler:^(UITextField *f){f.placeholder=@"Example: SG"; f.text=[UD() stringForKey:K(@"region_preview")]?:@"";}]; [a addAction:[UIAlertAction actionWithTitle:@"Save local label" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[UD() setObject:a.textFields.firstObject.text?:@"" forKey:K(@"region_preview")]; [self note:@"Local region label saved. No account/server setting changed."];}]]; [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }
- (void)usernames { NSArray *a=@[@"velvet",@"orbit",@"lumen",@"morrow",@"solace",@"pixel",@"drift",@"sundae",@"echo",@"wilder",@"petal",@"nova",@"fable",@"hush",@"mosaic",@"dusk",@"tulip",@"ripple",@"cinder",@"plum"]; NSMutableArray *out=[NSMutableArray new]; for(int i=0;i<8;i++){NSString *stem=a[arc4random_uniform((uint32_t)a.count)]; NSString *suffix=@[@"",@".jpg",@"xo",@".tv",@"444",@".irl",@"_",@"hq"][arc4random_uniform(8)]; NSString *num=arc4random_uniform(3)==0?[NSString stringWithFormat:@"%02u",arc4random_uniform(99)]:@""; [out addObject:[NSString stringWithFormat:@"%@%@%@",stem,suffix,num]];} NSString *text=[out componentsJoinedByString:@"\n"]; UIAlertController *c=[UIAlertController alertControllerWithTitle:@"Rare handle ideas" message:[text stringByAppendingString:@"\n\nSuggestions only. Availability is not checked; verify manually in TikTok's username flow."] preferredStyle:UIAlertControllerStyleAlert]; [c addAction:[UIAlertAction actionWithTitle:@"Copy list" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){UIPasteboard.generalPasteboard.string=text;}]]; [c addAction:[UIAlertAction actionWithTitle:@"Generate again" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[self usernames];}]]; [c addAction:[UIAlertAction actionWithTitle:@"Done" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:c animated:YES completion:nil]; }
- (void)resetSettings { UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Reset local settings?" message:@"This removes Parallel IPA preferences and the saved inbox image from this app's defaults." preferredStyle:UIAlertControllerStyleAlert]; [a addAction:[UIAlertAction actionWithTitle:@"Reset" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x){for(NSString *k in [UD().dictionaryRepresentation.allKeys copy]) if([k hasPrefix:PTKey])[UD() removeObjectForKey:k]; [PTManager.shared refresh]; [self note:@"Local settings reset."];}]]; [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }
@end

static void PTRefresh(void) { dispatch_async(dispatch_get_main_queue(),^{[PTManager.shared refresh];}); }
%ctor {
 @autoreleasepool {
  [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n){ PTRefresh(); UIWindow *w=PTWindow(); if(w && !objc_getAssociatedObject(w,@selector(openMenu))) { UITapGestureRecognizer *tap=[[UITapGestureRecognizer alloc] initWithTarget:PTManager.shared action:@selector(openMenu)]; tap.numberOfTouchesRequired=3; [w addGestureRecognizer:tap]; objc_setAssociatedObject(w,@selector(openMenu),@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC); } }];
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(1*NSEC_PER_SEC)),dispatch_get_main_queue(),^{PTRefresh(); [NSTimer scheduledTimerWithTimeInterval:3.0 repeats:YES block:^(NSTimer *timer){PTRefresh();}];});
 }
}
