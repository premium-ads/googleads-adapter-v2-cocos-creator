/****************************************************************************
 Copyright (c) 2010-2013 cocos2d-x.org
 Copyright (c) 2013-2016 Chukong Technologies Inc.
 Copyright (c) 2017-2022 Xiamen Yaji Software Co., Ltd.

 http://www.cocos.com

 Permission is hereby granted, free of charge, to any person obtaining a copy
 of this software and associated engine source code (the "Software"), a limited,
 worldwide, royalty-free, non-assignable, revocable and non-exclusive license
 to use Cocos Creator solely to develop games on your target platforms. You shall
 not use Cocos Creator software for developing other software or tools that's
 used for developing games. You are not granted to publish, distribute,
 sublicense, and/or sell copies of Cocos Creator.

 The software or tools in this License Agreement are licensed, not sold.
 Xiamen Yaji Software Co., Ltd. reserves all rights not expressly granted to you.

 THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
 THE SOFTWARE.
****************************************************************************/

#import "AppDelegate.h"
#import "ViewController.h"
#import "View.h"

#include "platform/ios/IOSPlatform.h"
#import "platform/ios/AppDelegateBridge.h"
#import "service/SDKWrapper.h"

// --- PremiumAds demo hook (native test of the linked GMA SDK + adapter) ---
#import <GoogleMobileAds/GoogleMobileAds.h>
#import <PremiumAdsGoogleAdapter/PremiumAdsGoogleAdapter-Swift.h>

static BOOL gPACDemoStarted = NO;
static NSString *const kPACPrefix = @"ca-app-pub-2142338037257831/";
static GADBannerView *gPACBanner = nil;
static GADInterstitialAd *gPACInterstitial = nil;
static GADRewardedAd *gPACRewarded = nil;
static GADRewardedInterstitialAd *gPACRwInter = nil;
static GADAppOpenAd *gPACAppOpen = nil;
static GADAdLoader *gPACNativeLoader = nil;
static GADNativeAd *gPACNativeAd = nil;

@interface AppDelegate () <GADNativeAdLoaderDelegate>
@end

@implementation AppDelegate
@synthesize window;
@synthesize appDelegateBridge;

// Present only the interstitial (single present is the proven-safe path; presenting a
// sequential full-screen queue over the Cocos Metal view controller crashes).
- (void)pacPresentInterstitial:(GADInterstitialAd *)ad {
    UIViewController *root = self.window.rootViewController;
    dispatch_async(dispatch_get_main_queue(), ^{ [ad presentFromRootViewController:root]; });
}

#pragma mark GADNativeAdLoaderDelegate
- (void)adLoader:(GADAdLoader *)adLoader didReceiveNativeAd:(GADNativeAd *)nativeAd {
    gPACNativeAd = nativeAd;
    NSLog(@"[PACDemo] Native received, headline: %@", nativeAd.headline);
}
- (void)adLoader:(GADAdLoader *)adLoader didFailToReceiveAdWithError:(NSError *)error {
    NSLog(@"[PACDemo] Native FAILED: %@", error.localizedDescription);
}

- (void)pacLoadAllFormats {
    UIViewController *root = self.window.rootViewController;

    // 1) Banner — inline, stays on screen
    gPACBanner = [[GADBannerView alloc] initWithAdSize:GADAdSizeBanner];
    gPACBanner.adUnitID = [kPACPrefix stringByAppendingString:@"9570123244"];
    gPACBanner.rootViewController = root;
    CGFloat w = root.view.bounds.size.width;
    gPACBanner.frame = CGRectMake((w - 320) / 2.0, 40, 320, 50);
    [root.view addSubview:gPACBanner];
    [gPACBanner loadRequest:[GADRequest request]];
    NSLog(@"[PACDemo] Banner loadRequest sent");

    // 2) Interstitial
    [GADInterstitialAd loadWithAdUnitID:[kPACPrefix stringByAppendingString:@"6023454425"] request:[GADRequest request]
                      completionHandler:^(GADInterstitialAd *ad, NSError *e) {
        if (e) { NSLog(@"[PACDemo] Interstitial FAILED: %@", e.localizedDescription); return; }
        NSLog(@"[PACDemo] Interstitial loaded"); gPACInterstitial = ad; [self pacPresentInterstitial:ad];
    }];

    // 3) Rewarded
    [GADRewardedAd loadWithAdUnitID:[kPACPrefix stringByAppendingString:@"6021446818"] request:[GADRequest request]
                  completionHandler:^(GADRewardedAd *ad, NSError *e) {
        if (e) { NSLog(@"[PACDemo] Rewarded FAILED: %@", e.localizedDescription); return; }
        NSLog(@"[PACDemo] Rewarded loaded (not presented)"); gPACRewarded = ad;
    }];

    // 4) Rewarded Interstitial
    [GADRewardedInterstitialAd loadWithAdUnitID:[kPACPrefix stringByAppendingString:@"9954603603"] request:[GADRequest request]
                              completionHandler:^(GADRewardedInterstitialAd *ad, NSError *e) {
        if (e) { NSLog(@"[PACDemo] RewardedInterstitial FAILED: %@", e.localizedDescription); return; }
        NSLog(@"[PACDemo] RewardedInterstitial loaded (not presented)"); gPACRwInter = ad;
    }];

    // 5) App Open
    [GADAppOpenAd loadWithAdUnitID:[kPACPrefix stringByAppendingString:@"8291341024"] request:[GADRequest request]
                 completionHandler:^(GADAppOpenAd *ad, NSError *e) {
        if (e) { NSLog(@"[PACDemo] AppOpen FAILED: %@", e.localizedDescription); return; }
        NSLog(@"[PACDemo] AppOpen loaded (not presented)"); gPACAppOpen = ad;
    }];

    // 6) Native
    gPACNativeLoader = [[GADAdLoader alloc] initWithAdUnitID:[kPACPrefix stringByAppendingString:@"7142455786"]
                                          rootViewController:root
                                                     adTypes:@[GADAdLoaderAdTypeNative]
                                                     options:nil];
    gPACNativeLoader.delegate = self;
    [gPACNativeLoader loadRequest:[GADRequest request]];
    NSLog(@"[PACDemo] Native loadRequest sent");
}

- (void)pacRunDemo {
    if (gPACDemoStarted) return;
    gPACDemoStarted = YES;
    [PremiumAdsAdapter setDebug:YES];
    NSLog(@"[PACDemo] PremiumAdsAdapter.setDebug(YES) enabled");
    [[GADMobileAds sharedInstance] startWithCompletionHandler:^(GADInitializationStatus *status) {
        NSLog(@"[PACDemo] GMA initialized: %@", status.adapterStatusesByClassName.allKeys);
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [self pacLoadAllFormats];
        });
    }];
}

#pragma mark -
#pragma mark Application lifecycle

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    [[SDKWrapper shared] application:application didFinishLaunchingWithOptions:launchOptions];
    appDelegateBridge = [[AppDelegateBridge alloc] init];
    
    // Add the view controller's view to the window and display.
    CGRect bounds = [[UIScreen mainScreen] bounds];
    self.window   = [[UIWindow alloc] initWithFrame:bounds];

    // Should create view controller first, cc::Application will use it.
    _viewController                           = [[ViewController alloc] init];
    _viewController.view                      = [[View alloc] initWithFrame:bounds];
    _viewController.view.contentScaleFactor   = UIScreen.mainScreen.scale;
    _viewController.view.multipleTouchEnabled = true;
    [self.window setRootViewController:_viewController];

    [self.window makeKeyAndVisible];
    [appDelegateBridge application:application didFinishLaunchingWithOptions:launchOptions];
    return YES;
}

- (void)applicationWillResignActive:(UIApplication *)application {
    /*
     Sent when the application is about to move from active to inactive state. This can occur for certain types of temporary interruptions (such as an incoming phone call or SMS message) or when the user quits the application and it begins the transition to the background state.
     Use this method to pause ongoing tasks, disable timers, and throttle down OpenGL ES frame rates. Games should use this method to pause the game.
     */
    [[SDKWrapper shared] applicationWillResignActive:application];
    [appDelegateBridge applicationWillResignActive:application];
}

- (void)applicationDidBecomeActive:(UIApplication *)application {
    /*
     Restart any tasks that were paused (or not yet started) while the application was inactive. If the application was previously in the background, optionally refresh the user interface.
     */
    [[SDKWrapper shared] applicationDidBecomeActive:application];
    [appDelegateBridge applicationDidBecomeActive:application];
    [self pacRunDemo];
}

- (void)applicationDidEnterBackground:(UIApplication *)application {
    /*
     Use this method to release shared resources, save user data, invalidate timers, and store enough application state information to restore your application to its current state in case it is terminated later.
     If your application supports background execution, called instead of applicationWillTerminate: when the user quits.
     */
    [[SDKWrapper shared] applicationDidEnterBackground:application];
}

- (void)applicationWillEnterForeground:(UIApplication *)application {
    /*
     Called as part of  transition from the background to the inactive state: here you can undo many of the changes made on entering the background.
     */
    [[SDKWrapper shared] applicationWillEnterForeground:application];
}

- (void)applicationWillTerminate:(UIApplication *)application {
    [[SDKWrapper shared] applicationWillTerminate:application];
    [appDelegateBridge applicationWillTerminate:application];
}

#pragma mark -
#pragma mark Memory management

- (void)applicationDidReceiveMemoryWarning:(UIApplication *)application {
    [[SDKWrapper shared] applicationDidReceiveMemoryWarning:application];
}

@end
