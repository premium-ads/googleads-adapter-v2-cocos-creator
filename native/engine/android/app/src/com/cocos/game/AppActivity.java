/****************************************************************************
Copyright (c) 2015-2016 Chukong Technologies Inc.
Copyright (c) 2017-2018 Xiamen Yaji Software Co., Ltd.

http://www.cocos2d-x.org

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in
all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
THE SOFTWARE.
****************************************************************************/
package com.cocos.game;

import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.content.Intent;
import android.content.res.Configuration;
import android.util.Log;
import android.view.Gravity;
import android.widget.FrameLayout;

import com.cocos.service.SDKWrapper;
import com.cocos.lib.CocosActivity;

// --- PremiumAds demo hook (native test of the GMA SDK + adapter, all 6 formats) ---
import com.google.android.gms.ads.MobileAds;
import com.google.android.gms.ads.AdRequest;
import com.google.android.gms.ads.AdView;
import com.google.android.gms.ads.AdSize;
import com.google.android.gms.ads.AdListener;
import com.google.android.gms.ads.LoadAdError;
import com.google.android.gms.ads.AdLoader;
import com.google.android.gms.ads.interstitial.InterstitialAd;
import com.google.android.gms.ads.interstitial.InterstitialAdLoadCallback;
import com.google.android.gms.ads.rewarded.RewardedAd;
import com.google.android.gms.ads.rewarded.RewardedAdLoadCallback;
import com.google.android.gms.ads.rewardedinterstitial.RewardedInterstitialAd;
import com.google.android.gms.ads.rewardedinterstitial.RewardedInterstitialAdLoadCallback;
import com.google.android.gms.ads.appopen.AppOpenAd;
import com.google.android.gms.ads.nativead.NativeAd;
import net.premiumads.cocos2dx.PremiumAdsAdapterBridge;

public class AppActivity extends CocosActivity {

    private static final String PAC = "PACDemo";
    private static final String PFX = "ca-app-pub-2142338037257831/";
    private boolean pacDemoStarted = false;
    private InterstitialAd pacInterstitial;
    private RewardedAd pacRewarded;
    private RewardedInterstitialAd pacRwInter;
    private AppOpenAd pacAppOpen;
    private NativeAd pacNativeAd;
    private AdView pacBanner;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        // DO OTHER INITIALIZATION BELOW
        SDKWrapper.shared().init(this);

        new Handler(Looper.getMainLooper()).postDelayed(this::pacRunDemo, 2500);
    }

    private void pacRunDemo() {
        if (pacDemoStarted) return;
        pacDemoStarted = true;
        PremiumAdsAdapterBridge.setDebug(true);
        Log.d(PAC, "PremiumAdsAdapter.setDebug(true) enabled");
        MobileAds.initialize(this, status -> {
            Log.d(PAC, "GMA initialized: " + status.getAdapterStatusMap().keySet());
            new Handler(Looper.getMainLooper()).post(this::pacLoadAllFormats);
        });
    }

    private void pacLoadAllFormats() {
        AdRequest req = new AdRequest.Builder().build();

        // 1) Banner — inline at top
        FrameLayout frame = new FrameLayout(this);
        FrameLayout.LayoutParams flp = new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.WRAP_CONTENT);
        flp.gravity = Gravity.TOP | Gravity.CENTER_HORIZONTAL;
        addContentView(frame, flp);
        pacBanner = new AdView(this);
        pacBanner.setAdUnitId(PFX + "5013815038");
        pacBanner.setAdSize(AdSize.BANNER);
        frame.addView(pacBanner);
        pacBanner.loadAd(req);
        Log.d(PAC, "Banner loadAd sent");

        // 2) Interstitial — presented (single full-screen present is the safe path)
        InterstitialAd.load(this, PFX + "1616542060", req, new InterstitialAdLoadCallback() {
            @Override public void onAdLoaded(InterstitialAd ad) {
                Log.d(PAC, "Interstitial loaded"); pacInterstitial = ad;
                runOnUiThread(() -> ad.show(AppActivity.this));
            }
            @Override public void onAdFailedToLoad(LoadAdError e) { Log.d(PAC, "Interstitial FAILED: " + e.getMessage()); }
        });

        // 3) Rewarded — load only (logs)
        RewardedAd.load(this, PFX + "6768646189", req, new RewardedAdLoadCallback() {
            @Override public void onAdLoaded(RewardedAd ad) { Log.d(PAC, "Rewarded loaded (not presented)"); pacRewarded = ad; }
            @Override public void onAdFailedToLoad(LoadAdError e) { Log.d(PAC, "Rewarded FAILED: " + e.getMessage()); }
        });

        // 4) Rewarded Interstitial — load only (logs)
        RewardedInterstitialAd.load(this, PFX + "9846792399", req, new RewardedInterstitialAdLoadCallback() {
            @Override public void onAdLoaded(RewardedInterstitialAd ad) { Log.d(PAC, "RewardedInterstitial loaded (not presented)"); pacRwInter = ad; }
            @Override public void onAdFailedToLoad(LoadAdError e) { Log.d(PAC, "RewardedInterstitial FAILED: " + e.getMessage()); }
        });

        // 5) App Open — load only (logs)
        AppOpenAd.load(this, PFX + "3283026116", req, new AppOpenAd.AppOpenAdLoadCallback() {
            @Override public void onAdLoaded(AppOpenAd ad) { Log.d(PAC, "AppOpen loaded (not presented)"); pacAppOpen = ad; }
            @Override public void onAdFailedToLoad(LoadAdError e) { Log.d(PAC, "AppOpen FAILED: " + e.getMessage()); }
        });

        // 6) Native — load only (logs)
        AdLoader nativeLoader = new AdLoader.Builder(this, PFX + "3433902069")
                .forNativeAd(nativeAd -> { Log.d(PAC, "Native loaded, headline: " + nativeAd.getHeadline()); pacNativeAd = nativeAd; })
                .withAdListener(new AdListener() {
                    @Override public void onAdFailedToLoad(LoadAdError e) { Log.d(PAC, "Native FAILED: " + e.getMessage()); }
                })
                .build();
        nativeLoader.loadAd(req);
        Log.d(PAC, "Native loadAd sent");
    }

    @Override
    protected void onResume() {
        super.onResume();
        SDKWrapper.shared().onResume();
    }

    @Override
    protected void onPause() {
        super.onPause();
        SDKWrapper.shared().onPause();
    }

    @Override
    protected void onDestroy() {
        super.onDestroy();
        // Workaround in https://stackoverflow.com/questions/16283079/re-launch-of-activity-on-home-button-but-only-the-first-time/16447508
        if (!isTaskRoot()) {
            return;
        }
        SDKWrapper.shared().onDestroy();
    }

    @Override
    protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        SDKWrapper.shared().onActivityResult(requestCode, resultCode, data);
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        SDKWrapper.shared().onNewIntent(intent);
    }

    @Override
    protected void onRestart() {
        super.onRestart();
        SDKWrapper.shared().onRestart();
    }

    @Override
    protected void onStop() {
        super.onStop();
        SDKWrapper.shared().onStop();
    }

    @Override
    public void onBackPressed() {
        SDKWrapper.shared().onBackPressed();
        super.onBackPressed();
    }

    @Override
    public void onConfigurationChanged(Configuration newConfig) {
        SDKWrapper.shared().onConfigurationChanged(newConfig);
        super.onConfigurationChanged(newConfig);
    }

    @Override
    protected void onRestoreInstanceState(Bundle savedInstanceState) {
        SDKWrapper.shared().onRestoreInstanceState(savedInstanceState);
        super.onRestoreInstanceState(savedInstanceState);
    }

    @Override
    protected void onSaveInstanceState(Bundle outState) {
        SDKWrapper.shared().onSaveInstanceState(outState);
        super.onSaveInstanceState(outState);
    }

    @Override
    protected void onStart() {
        SDKWrapper.shared().onStart();
        super.onStart();
    }

    @Override
    public void onLowMemory() {
        SDKWrapper.shared().onLowMemory();
        super.onLowMemory();
    }
}
