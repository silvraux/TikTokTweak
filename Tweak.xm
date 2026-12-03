#import <UIKit/UIKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <objc/runtime.h>
#import <QuartzCore/QuartzCore.h>
#import <string.h>
#import <stdlib.h>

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
    while (v) {
        if (v.presentedViewController) { v=v.presentedViewController; continue; }
        if ([v isKindOfClass:UINavigationController.class] && ((UINavigationController *)v).visibleViewController) { v=((UINavigationController *)v).visibleViewController; continue; }
        if ([v isKindOfClass:UITabBarController.class] && ((UITabBarController *)v).selectedViewController) { v=((UITabBarController *)v).selectedViewController; continue; }
        break;
    }
    return v;
}
static UIImage *PTImage(void) { NSData *d=[UD() dataForKey:K(@"inbox_image")]; return d ? [UIImage imageWithData:d] : nil; }

@interface PTMenuVC : UITableViewController <UIDocumentPickerDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate, UISearchResultsUpdating>
@property(nonatomic,strong) NSArray<NSString *> *items;
@property(nonatomic,strong) NSArray<NSString *> *filteredItems;
@property(nonatomic,strong) UISearchController *searchController;
- (void)close;
- (void)drawRows;
- (void)selectFeature:(NSInteger)feature;
- (void)note:(NSString *)message;
- (void)pickImage;
- (void)previewImage;
- (void)closeImagePreview;
- (void)chooseOpacity;
- (void)chooseRing;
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
@property(nonatomic,strong) UIButton *settingsShortcut;
+ (instancetype)shared;
- (void)openMenu;
- (void)refresh;
- (BOOL)isSettingsController:(UIViewController *)controller;
- (BOOL)containsSettingsLabel:(UIView *)view;
@end

@implementation PTManager
+ (instancetype)shared { static PTManager *m; static dispatch_once_t once; dispatch_once(&once,^{m=[PTManager new];}); return m; }
- (void)openMenu {
    UIViewController *top=PTTop();
    if (!top || ![self isSettingsController:top]) return;
    PTMenuVC *v=[[PTMenuVC alloc] initWithStyle:UITableViewStyleInsetGrouped];
    v.navigationItem.largeTitleDisplayMode=UINavigationItemLargeTitleDisplayModeNever;
    if(top.navigationController) {
        [top.navigationController pushViewController:v animated:YES];
    } else {
        UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:v];
        nav.modalPresentationStyle=UIModalPresentationPageSheet;
        nav.navigationBar.tintColor=[UIColor colorWithRed:0.99 green:0.17 blue:0.33 alpha:1];
        [top presentViewController:nav animated:YES completion:nil];
    }
}
- (void)refresh {
    UIViewController *top=PTTop();
    UIView *page=top.viewIfLoaded;
    BOOL onSettings=(page && [self isSettingsController:top]);
    if (!onSettings) {
        [self.settingsShortcut removeFromSuperview];
        return;
    }
    if (!self.settingsShortcut) {
        self.settingsShortcut=[UIButton buttonWithType:UIButtonTypeSystem];
        self.settingsShortcut.backgroundColor=UIColor.secondarySystemGroupedBackgroundColor;
        self.settingsShortcut.accessibilityIdentifier=@"ParallelIPASettingsEntry";
        UIButtonConfiguration *row=[UIButtonConfiguration plainButtonConfiguration];
        row.title=@"Parallel IPA";
        row.image=[UIImage systemImageNamed:@"chevron.right"];
        row.imagePlacement=NSDirectionalRectEdgeTrailing;
        row.imagePadding=8;
        row.contentInsets=NSDirectionalEdgeInsetsMake(0,16,0,16);
        row.baseForegroundColor=UIColor.labelColor;
        self.settingsShortcut.configuration=row;
        self.settingsShortcut.tintColor=UIColor.secondaryLabelColor;
        [self.settingsShortcut addTarget:self action:@selector(openMenu) forControlEvents:UIControlEventTouchUpInside];
    }
    if (self.settingsShortcut.superview != page) {
        [self.settingsShortcut removeFromSuperview];
        [page addSubview:self.settingsShortcut];
    }
    UIView *list=nil;
    for(UIView *sub in page.subviews) if([sub isKindOfClass:UITableView.class] || [sub isKindOfClass:UIScrollView.class]) { list=sub; break; }
    CGFloat width=MAX(0,page.bounds.size.width-32), height=50;
    CGFloat y=list ? CGRectGetMinY(list.frame)+MAX(0,CGRectGetHeight(list.frame)-height-24) : MAX(12,page.bounds.size.height-page.safeAreaInsets.bottom-height-12);
    self.settingsShortcut.frame=CGRectMake(16,y,width,height);
    self.settingsShortcut.layer.cornerRadius=12;
    self.settingsShortcut.clipsToBounds=YES;
    self.settingsShortcut.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleTopMargin;
    self.settingsShortcut.hidden=NO;
    [page bringSubviewToFront:self.settingsShortcut];
}
- (BOOL)isSettingsController:(UIViewController *)controller {
    if (!controller) return NO;
    NSString *title=(controller.title ?: controller.navigationItem.title).lowercaseString;
    if ([title containsString:@"settings and privacy"]) return YES;
    if ([self containsSettingsLabel:controller.viewIfLoaded]) return YES;
    UINavigationBar *bar=controller.navigationController.navigationBar;
    return [self containsSettingsLabel:bar];
}
- (BOOL)containsSettingsLabel:(UIView *)view {
    if (!view || view.hidden || view.alpha<.05) return NO;
    if ([view isKindOfClass:UILabel.class]) {
        NSString *text=((UILabel *)view).text.lowercaseString;
        if ([text containsString:@"settings and privacy"]) return YES;
    }
    if (view.accessibilityLabel.length && [view.accessibilityLabel.lowercaseString containsString:@"settings and privacy"]) return YES;
    for (UIView *sub in view.subviews) if ([self containsSettingsLabel:sub]) return YES;
    return NO;
}
@end
@implementation PTMenuVC
- (void)viewDidLoad {
 [super viewDidLoad]; self.title=@"Parallel IPA"; self.tableView.backgroundColor=UIColor.systemGroupedBackgroundColor; self.tableView.rowHeight=UITableViewAutomaticDimension; self.tableView.estimatedRowHeight=56;
 self.navigationItem.leftBarButtonItem=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(close)];
 self.searchController=[[UISearchController alloc] initWithSearchResultsController:nil]; self.searchController.searchResultsUpdater=self; self.searchController.obscuresBackgroundDuringPresentation=NO; self.searchController.searchBar.placeholder=@"Search settings"; self.navigationItem.searchController=self.searchController; self.definesPresentationContext=YES;
 self.items=@[@"1 • Choose inbox background image (local only)",@"2 • Preview / crop inbox image",@"3 • Wallpaper opacity preference",@"4 • Inbox / chat wallpaper preference",@"5 • Reset inbox image",@"6 • Story-ring color preference (not injected)",@"7 • Toggle TikTok 47.6 profile-background UI gate (local)",@"8 • GIF profile-background support (unverified)",@"9 • Banner styling status (no local overlay)",@"10 • Verified badge status (no local overlay)",@"11 • Inbox count status (no local overlay)",@"12 • Menu gradient preset",@"13 • Menu transparency",@"14 • Reorder menu options",@"15 • Search features (type above)",@"16 • Reduced motion preference",@"17 • Haptic feedback",@"18 • Brightness shortcut",@"19 • Export / import settings",@"20 • Reset local settings",@"21 • Integration diagnostics",@"22 • TikTok 47.6 compatibility status",@"23 • FYP overlay safety status",@"24 • Local region label",@"25 • Rare username suggestions (manual availability check)"];
 NSArray *savedOrder=[UD() arrayForKey:K(@"item_order")];
 if (savedOrder.count==self.items.count) { NSMutableArray *ordered=[NSMutableArray array]; for(NSNumber *n in savedOrder){NSInteger i=n.integerValue-1; if(i>=0 && i<self.items.count)[ordered addObject:self.items[i]];} if(ordered.count==self.items.count) self.items=ordered; }
 self.filteredItems=self.items;
}
- (void)close { UINavigationController *nav=self.navigationController; if(nav && nav.viewControllers.firstObject!=self) [nav popViewControllerAnimated:YES]; else [nav dismissViewControllerAnimated:YES completion:nil]; }
- (void)updateSearchResultsForSearchController:(UISearchController *)searchController { NSString *q=searchController.searchBar.text.lowercaseString?:@""; if(!q.length) self.filteredItems=self.items; else self.filteredItems=[self.items filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(id item, NSDictionary *bindings){return [[(NSString *)item lowercaseString] containsString:q];}]]; [self.tableView reloadData]; }
- (void)drawRows { [self.tableView reloadData]; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.filteredItems.count; }
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath { UITableViewCell *cell=[tableView dequeueReusableCellWithIdentifier:@"PTNativeSettingsRow"]; if(!cell) cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"PTNativeSettingsRow"]; NSString *item=self.filteredItems[indexPath.row]; NSInteger n=[[[item componentsSeparatedByString:@" •"] firstObject] integerValue]; NSString *title=[[item componentsSeparatedByString:@" •"] lastObject]; cell.textLabel.text=(n==7)?[NSString stringWithFormat:@"Profile background editor  %@",B(@"profile_bg_gate",NO)?@"On":@"Off"]:title; cell.detailTextLabel.text=(n==7)?@"Local UI option; TikTok still controls eligibility and save acceptance":@""; cell.textLabel.textColor=UIColor.labelColor; cell.detailTextLabel.textColor=UIColor.secondaryLabelColor; cell.backgroundColor=UIColor.secondarySystemGroupedBackgroundColor; cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator; return cell; }
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath { [tableView deselectRowAtIndexPath:indexPath animated:YES]; NSString *item=self.filteredItems[indexPath.row]; NSInteger n=[[[item componentsSeparatedByString:@" •"] firstObject] integerValue]; [self selectFeature:n]; }
- (void)selectFeature:(NSInteger)n {
 NSUserDefaults *ud=UD(); PTManager *m=PTManager.shared; if (B(@"haptics",YES)) [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight] impactOccurred];
 switch(n) {
 case 1: [self pickImage]; break;
 case 2: [self previewImage]; break;
 case 3: [self chooseOpacity]; break;
 case 4: SB(@"separate_chat_preview",!B(@"separate_chat_preview",NO)); [self note:@"Preference saved locally. This build does not modify TikTok inbox or chat cells."]; break;
 case 5: [ud removeObjectForKey:K(@"inbox_image")]; SB(@"inbox_wallpaper_preview",NO); [m refresh]; [self note:@"Local wallpaper cleared."]; break;
 case 6: [self chooseRing]; break;
 case 7: { NSString *version=NSBundle.mainBundle.infoDictionary[@"CFBundleShortVersionString"]; NSString *build=NSBundle.mainBundle.infoDictionary[@"CFBundleVersion"]; if(![version isEqualToString:@"47.6.0"] || ![build isEqualToString:@"476038"]) { [self note:@"The local UI-gate toggle is restricted to TikTok 47.6.0 build 476038. No change was made."]; break; } BOOL enabled=!B(@"profile_bg_gate",NO); SB(@"profile_bg_gate",enabled); [self drawRows]; [self note:enabled?@"The version-matched local UI gate is enabled. This does not grant account eligibility or change TikTok's server settings. Open TikTok Profile → Edit profile and use TikTok's own background editor if it appears. Whether TikTok accepts a save or displays it to other accounts is unverified.":@"The local UI-gate override is disabled; TikTok's original gate behavior is restored. No route was dispatched and no upload was performed."]; break; }
 case 8: [self note:@"GIF acceptance by TikTok's native iOS 47.6 picker is unverified. The inspected native flow covers image/video editing, but this tweak does not claim GIF support and does not simulate a server upload."]; break;
 case 9: [self note:@"The local banner styling controls were removed because they only changed an on-device overlay. No banner is drawn over the FYP."]; break;
 case 10: [self note:@"A verified-style badge cannot be made account-authentic by a local tweak. The local badge overlay has been removed."]; break;
 case 11: [self note:@"The local +99 overlay has been removed. TikTok's inbox unread count is unchanged."]; break;
 case 12: [self chooseTheme]; break;
 case 13: [self chooseTransparency]; break;
 case 14: [self reorderFeatures]; break;
 case 15: [self.searchController.searchBar becomeFirstResponder]; break;
 case 16: SB(@"reduced_motion",!B(@"reduced_motion",NO)); [self note:B(@"reduced_motion",NO)?@"Reduced motion preference enabled.":@"Reduced motion preference disabled."]; break;
 case 17: SB(@"haptics",!B(@"haptics",YES)); [self note:@"Haptics preference saved."]; break;
 case 18: [self brightness]; break;
 case 19: [self importExportSettings]; break;
 case 20: [self resetSettings]; break;
 case 21: [self diagnostics]; break;
 case 22: [self note:[NSString stringWithFormat:@"TikTok app bundle: %@\niOS: %@\nInspected target: 47.6.0 (build 476038), arm64. Native profile-background editor/coordinator found by static inspection. This tweak's route invocation and on-device compatibility remain unverified.",NSBundle.mainBundle.bundleIdentifier,UIDevice.currentDevice.systemVersion]]; break;
 case 23: [self note:@"No floating FYP buttons, banner previews, inbox images, badges, or count labels are added. Parallel IPA opens only from the detected Settings and privacy page."]; break;
 case 24: [self regionPreview]; break;
 case 25: [self usernames]; break;
 default: break;
 }
}
- (void)note:(NSString *)s { UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Parallel IPA" message:s preferredStyle:UIAlertControllerStyleAlert]; [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }
- (void)pickImage {
 UIImagePickerController *p=[UIImagePickerController new];
 p.sourceType=UIImagePickerControllerSourceTypePhotoLibrary;
 p.allowsEditing=YES;
 p.delegate=self;
 [self presentViewController:p animated:YES completion:nil];
}
- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary<UIImagePickerControllerInfoKey,id> *)info { UIImage *img=info[UIImagePickerControllerEditedImage]?:info[UIImagePickerControllerOriginalImage]; NSData *data=img?UIImageJPEGRepresentation(img,.88):nil; [picker dismissViewControllerAnimated:YES completion:^{ if(data){[UD() setObject:data forKey:K(@"inbox_image")]; SB(@"inbox_wallpaper_preview",YES); [PTManager.shared refresh]; [self note:@"Cropped image saved to the local wallpaper preview."]; } }]; }
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker { [picker dismissViewControllerAnimated:YES completion:nil]; }

- (void)previewImage { UIImage *img=PTImage(); if (!img) { [self note:@"Choose an image first."]; return; } UIViewController *v=[UIViewController new]; v.view.backgroundColor=UIColor.blackColor; UIImageView *iv=[[UIImageView alloc] initWithFrame:CGRectInset(v.view.bounds,12,80)]; iv.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight; iv.image=img; iv.alpha=[UD() objectForKey:K(@"wallpaper_opacity")]?[[UD() objectForKey:K(@"wallpaper_opacity")] floatValue]:1.0; iv.contentMode=UIViewContentModeScaleAspectFit; [v.view addSubview:iv]; v.modalPresentationStyle=UIModalPresentationFullScreen; UIButton *c=[UIButton buttonWithType:UIButtonTypeSystem]; c.frame=CGRectMake(20,45,72,38); [c setTitle:@"Done" forState:UIControlStateNormal]; [c addTarget:self action:@selector(closeImagePreview) forControlEvents:UIControlEventTouchUpInside]; [v.view addSubview:c]; [self presentViewController:v animated:YES completion:nil]; }
- (void)closeImagePreview { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)chooseOpacity { UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Wallpaper opacity" message:@"Choose 25%, 50%, 75%, or 100%." preferredStyle:UIAlertControllerStyleActionSheet]; for(NSNumber *n in @[@.25,@.5,@.75,@1.0]) [a addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"%.0f%%",n.floatValue*100] style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[UD() setObject:n forKey:K(@"wallpaper_opacity")]; [PTManager.shared refresh];}]]; [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }
- (void)chooseRing { UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Story-ring color preference (not injected)" message:nil preferredStyle:UIAlertControllerStyleActionSheet]; NSArray *names=@[@"Mint",@"Rose",@"Gold",@"Violet"]; NSArray *hex=@[@"#25D7B4",@"#FF4D6D",@"#FFD84D",@"#A56EFF"]; for(NSInteger i=0;i<names.count;i++){NSString *h=hex[i]; [a addAction:[UIAlertAction actionWithTitle:names[i] style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[UD() setObject:h forKey:K(@"ring_color")]; SB(@"preview_story_ring",YES); [PTManager.shared refresh];}]];} [a addAction:[UIAlertAction actionWithTitle:@"Turn off" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x){SB(@"preview_story_ring",NO); [PTManager.shared refresh];}]]; [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }

- (void)chooseTheme { UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Menu theme" message:@"Choose a local preset." preferredStyle:UIAlertControllerStyleActionSheet]; NSArray *v=@[@"White Sea Blue",@"Midnight Purple",@"Sunset Rose",@"Emerald Mint",@"OLED Black"]; for(NSString *s in v) [a addAction:[UIAlertAction actionWithTitle:s style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[UD() setObject:s forKey:K(@"theme")]; [self applyTheme];}]]; [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }
- (void)applyTheme { NSString *t=[UD() stringForKey:K(@"theme")]?:@"White Sea Blue"; UIColor *bg=[t isEqual:@"OLED Black"]?UIColor.blackColor:([t isEqual:@"Midnight Purple"]?[UIColor colorWithRed:.2 green:.08 blue:.35 alpha:.98]:[UIColor colorWithRed:.93 green:.98 blue:1 alpha:.98]); for(UIView *v in self.view.subviews) if (v.layer.cornerRadius > 0) v.backgroundColor=bg; }
- (void)chooseTransparency { UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Overlay opacity" message:@"Opacity preference saved locally; menu card remains readable." preferredStyle:UIAlertControllerStyleActionSheet]; for(NSNumber *n in @[@.7,@.85,@1.0]) [a addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"%.0f%%",n.floatValue*100] style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[UD() setObject:n forKey:K(@"menu_alpha")]; self.view.backgroundColor=[[UIColor blackColor] colorWithAlphaComponent:1-n.floatValue];}]]; [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }
- (void)brightness { UIScreen *s=UIScreen.mainScreen; CGFloat old=[[UD() objectForKey:K(@"old_brightness")] floatValue]; if(old<=0){[UD() setObject:@(s.brightness) forKey:K(@"old_brightness")]; s.brightness=1; [self note:@"Brightness set to maximum. Tap again to restore saved level."];} else {s.brightness=old; [UD() removeObjectForKey:K(@"old_brightness")]; [self note:@"Saved brightness restored."];} }
- (void)exportSettings { NSMutableDictionary *d=[NSMutableDictionary new]; for(NSString *key in @[@"inbox_image",@"wallpaper_opacity",@"separate_chat_preview",@"ring_color",@"preview_story_ring",@"theme",@"reduced_motion",@"haptics",@"region_preview"]) {id x=[UD() objectForKey:K(key)]; if(x)d[key]=[x isKindOfClass:NSData.class]?[x base64EncodedStringWithOptions:0]:x;} NSError *e=nil; NSData *data=[NSJSONSerialization dataWithJSONObject:d options:NSJSONWritingPrettyPrinted error:&e]; if(e){[self note:e.localizedDescription];return;} NSURL *url=[NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:@"ParallelIPA-settings.json"]]; [data writeToURL:url atomically:YES]; UIActivityViewController *a=[[UIActivityViewController alloc] initWithActivityItems:@[url] applicationActivities:nil]; [self presentViewController:a animated:YES completion:nil]; }
- (void)importExportSettings { UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Settings backup" message:@"Export current local preferences or import a JSON backup." preferredStyle:UIAlertControllerStyleActionSheet]; [a addAction:[UIAlertAction actionWithTitle:@"Export JSON" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[self exportSettings];}]]; [a addAction:[UIAlertAction actionWithTitle:@"Import JSON" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){UIDocumentPickerViewController *p=[[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeJSON] asCopy:YES]; p.delegate=self; [self presentViewController:p animated:YES completion:nil];}]]; [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls { NSURL *url=urls.firstObject; BOOL access=[url startAccessingSecurityScopedResource]; NSData *data=[NSData dataWithContentsOfURL:url]; if(access)[url stopAccessingSecurityScopedResource]; NSError *e=nil; id obj=data?[NSJSONSerialization JSONObjectWithData:data options:0 error:&e]:nil; if(![obj isKindOfClass:NSDictionary.class]){[self note:e.localizedDescription?:@"Could not read settings JSON."];return;} NSSet *allowed=[NSSet setWithArray:@[@"inbox_image",@"wallpaper_opacity",@"separate_chat_preview",@"ring_color",@"preview_story_ring",@"theme",@"reduced_motion",@"haptics",@"region_preview",@"item_order"]]; for(NSString *key in obj) if([allowed containsObject:key]){id value=obj[key]; if([key isEqual:@"inbox_image"] && [value isKindOfClass:NSString.class]) value=[[NSData alloc] initWithBase64EncodedString:value options:0]; if(value)[UD() setObject:value forKey:K(key)];} [PTManager.shared refresh]; [self note:@"Settings imported. Images and local previews remain local to this app."]; }
- (void)reorderFeatures { UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Move feature to top" message:@"Choose a row to prioritize in this menu." preferredStyle:UIAlertControllerStyleActionSheet]; for(NSString *item in self.items){ NSInteger feature=[[[item componentsSeparatedByString:@" •"] firstObject] integerValue]; if(feature==14)continue; [a addAction:[UIAlertAction actionWithTitle:item style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){ NSMutableArray *order=[NSMutableArray array]; for(NSString *s in self.items)[order addObject:@([[[s componentsSeparatedByString:@" •"] firstObject] integerValue])]; NSNumber *wanted=@(feature); [order removeObject:wanted]; [order insertObject:wanted atIndex:0]; [UD() setObject:order forKey:K(@"item_order")]; NSMutableArray *next=[NSMutableArray array]; for(NSNumber *n in order){for(NSString *s in self.items)if([[[s componentsSeparatedByString:@" •"] firstObject] integerValue]==n.integerValue){[next addObject:s];break;}} self.items=next; [self drawRows]; }]]; } [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }
- (void)diagnostics { NSString *entry=PTManager.shared.settingsShortcut.superview?@"attached to detected Settings and privacy page":@"waiting for the Settings and privacy page"; NSString *m=[NSString stringWithFormat:@"Bundle: %@\niOS: %@\nInspected TikTok target: 47.6.0 (build 476038)\nSettings entry: %@\nMaps and FYP overlays: removed\nWallpaper image stored locally: %@\nNative profile-background save path: found statically, not dispatched or runtime-tested. Cross-account visibility and GIF acceptance are unverified.",NSBundle.mainBundle.bundleIdentifier,UIDevice.currentDevice.systemVersion,entry,PTImage()?@"chosen":@"none"]; [self note:m]; }
- (void)regionPreview { UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Local region preview" message:@"This is a label only. It does not change account country, device locale, or server-side region." preferredStyle:UIAlertControllerStyleAlert]; [a addTextFieldWithConfigurationHandler:^(UITextField *f){f.placeholder=@"Example: SG"; f.text=[UD() stringForKey:K(@"region_preview")]?:@"";}]; [a addAction:[UIAlertAction actionWithTitle:@"Save local label" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[UD() setObject:a.textFields.firstObject.text?:@"" forKey:K(@"region_preview")]; [self note:@"Local region label saved. No account/server setting changed."];}]]; [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }
- (void)usernames { NSArray *a=@[@"velvet",@"orbit",@"lumen",@"morrow",@"solace",@"pixel",@"drift",@"sundae",@"echo",@"wilder",@"petal",@"nova",@"fable",@"hush",@"mosaic",@"dusk",@"tulip",@"ripple",@"cinder",@"plum"]; NSMutableArray *out=[NSMutableArray new]; for(int i=0;i<8;i++){NSString *stem=a[arc4random_uniform((uint32_t)a.count)]; NSString *suffix=@[@"",@".jpg",@"xo",@".tv",@"444",@".irl",@"_",@"hq"][arc4random_uniform(8)]; NSString *num=arc4random_uniform(3)==0?[NSString stringWithFormat:@"%02u",arc4random_uniform(99)]:@""; [out addObject:[NSString stringWithFormat:@"%@%@%@",stem,suffix,num]];} NSString *text=[out componentsJoinedByString:@"\n"]; UIAlertController *c=[UIAlertController alertControllerWithTitle:@"Rare handle ideas" message:[text stringByAppendingString:@"\n\nSuggestions only. Availability is not checked; verify manually in TikTok's username flow."] preferredStyle:UIAlertControllerStyleAlert]; [c addAction:[UIAlertAction actionWithTitle:@"Copy list" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){UIPasteboard.generalPasteboard.string=text;}]]; [c addAction:[UIAlertAction actionWithTitle:@"Generate again" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[self usernames];}]]; [c addAction:[UIAlertAction actionWithTitle:@"Done" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:c animated:YES completion:nil]; }
- (void)resetSettings { UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Reset local settings?" message:@"This removes Parallel IPA preferences and the saved inbox image from this app's defaults." preferredStyle:UIAlertControllerStyleAlert]; [a addAction:[UIAlertAction actionWithTitle:@"Reset" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x){for(NSString *k in [UD().dictionaryRepresentation.allKeys copy]) if([k hasPrefix:PTKey])[UD() removeObjectForKey:k]; [PTManager.shared refresh]; [self note:@"Local settings reset."];}]]; [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:a animated:YES completion:nil]; }
@end

static NSInteger (*PTOriginalProfileBgAllowList)(id,SEL)=NULL;
static BOOL (*PTOriginalProfileEnableBg)(id,SEL)=NULL;
static NSInteger PTProfileBgAllowListHook(id self, SEL _cmd) { return B(@"profile_bg_gate",NO)?1:(PTOriginalProfileBgAllowList?PTOriginalProfileBgAllowList(self,_cmd):0); }
static BOOL PTProfileEnableBgHook(id self, SEL _cmd) { return B(@"profile_bg_gate",NO)?YES:(PTOriginalProfileEnableBg?PTOriginalProfileEnableBg(self,_cmd):NO); }
static BOOL PTIsTargetTikTokBuild(void) {
 NSDictionary *info=NSBundle.mainBundle.infoDictionary;
 return [NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.zhiliaoapp.musically"] && [info[@"CFBundleShortVersionString"] isEqualToString:@"47.6.0"] && [info[@"CFBundleVersion"] isEqualToString:@"476038"];
}
static void PTInstallProfileBackgroundGateHooks(void) {
 if(!PTIsTargetTikTokBuild()) return;
 Class cls=objc_getClass("ABTestCodeGen");
 if(!cls) return;
 unsigned int methodCount=0;
 Method *methods=class_copyMethodList(cls,&methodCount);
 Method allowMethod=NULL, enableMethod=NULL;
 SEL allowSel=sel_registerName("profileBgInAllowList");
 SEL enableSel=sel_registerName("profileEnableBg");
 for(unsigned int i=0;i<methodCount;i++) {
  SEL selector=method_getName(methods[i]);
  if(selector==allowSel) allowMethod=methods[i];
  else if(selector==enableSel) enableMethod=methods[i];
 }
 free(methods);
 const char *allowTypes=allowMethod?method_getTypeEncoding(allowMethod):NULL;
 if(allowMethod && allowTypes && strcmp(allowTypes,"q@:")==0 && !PTOriginalProfileBgAllowList)
  PTOriginalProfileBgAllowList=(NSInteger(*)(id,SEL))method_setImplementation(allowMethod,(IMP)PTProfileBgAllowListHook);
 const char *enableTypes=enableMethod?method_getTypeEncoding(enableMethod):NULL;
 if(enableMethod && enableTypes && strcmp(enableTypes,"B@:")==0 && !PTOriginalProfileEnableBg)
  PTOriginalProfileEnableBg=(BOOL(*)(id,SEL))method_setImplementation(enableMethod,(IMP)PTProfileEnableBgHook);
}
static void PTRefresh(void) { dispatch_async(dispatch_get_main_queue(),^{[PTManager.shared refresh];}); }
static IMP PTOriginalViewDidAppear = NULL;
static void PTViewDidAppearHook(UIViewController *self, SEL _cmd, BOOL animated) {
    if (PTOriginalViewDidAppear) ((void(*)(id,SEL,BOOL))PTOriginalViewDidAppear)(self,_cmd,animated);
    PTRefresh();
}
static void PTInstallViewDidAppearHook(void) {
    Method method=class_getInstanceMethod(UIViewController.class,@selector(viewDidAppear:));
    if (method && !PTOriginalViewDidAppear) PTOriginalViewDidAppear=method_setImplementation(method,(IMP)PTViewDidAppearHook);
}
%ctor {
 @autoreleasepool {
  PTInstallProfileBackgroundGateHooks();
  PTInstallViewDidAppearHook();
  [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n){ PTRefresh(); }];
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(1*NSEC_PER_SEC)),dispatch_get_main_queue(),^{PTRefresh();});
 }
}
