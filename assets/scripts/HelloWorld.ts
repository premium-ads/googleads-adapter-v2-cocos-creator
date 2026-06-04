import { _decorator, Component, Label } from 'cc';
import { PremiumAdsAdapter } from '../PremiumAdsAdapter/PremiumAdsAdapter';
const { ccclass, property } = _decorator;

// IMPORTANT: install `Google AdMob for Cocos Creator` extension via Cocos Store.
// Extension exposes ad-format classes under a global `admob` namespace.
// See docs/INTEGRATION.md for setup. The exact API surface varies by extension
// version; the calls below use optional chaining so missing methods log a warning
// rather than crash. Adjust to match your installed extension's API.
declare const admob: any;

@ccclass('HelloWorld')
export class HelloWorld extends Component {
    @property(Label) statusLabel: Label = null!;

    // TODO: replace with your own AdMob ad unit IDs before shipping.
    private static readonly UNITS = {
        android: {
            banner:    'ca-app-pub-2142338037257831/5013815038',
            inter:     'ca-app-pub-2142338037257831/1616542060',
            rewarded:  'ca-app-pub-2142338037257831/6768646189',
            rwInter:   'ca-app-pub-2142338037257831/9846792399',
            appOpen:   'ca-app-pub-2142338037257831/3283026116',
            native:    'ca-app-pub-2142338037257831/3433902069',
        },
        ios: {
            banner:    'ca-app-pub-2142338037257831/9570123244',
            inter:     'ca-app-pub-2142338037257831/6023454425',
            rewarded:  'ca-app-pub-2142338037257831/6021446818',
            rwInter:   'ca-app-pub-2142338037257831/9954603603',
            appOpen:   'ca-app-pub-2142338037257831/8291341024',
            native:    'ca-app-pub-2142338037257831/7142455786',
        },
    };

    onLoad() {
        PremiumAdsAdapter.setDebug(true);
        this.setStatus('idle');
    }

    private isAndroid(): boolean {
        return (globalThis as any).cc?.sys?.platform === ((globalThis as any).cc?.sys?.Platform?.ANDROID);
    }

    private unitId(format: keyof typeof HelloWorld.UNITS.android): string {
        return this.isAndroid() ? HelloWorld.UNITS.android[format] : HelloWorld.UNITS.ios[format];
    }

    private setStatus(s: string) {
        if (this.statusLabel) this.statusLabel.string = `status: ${s}`;
        console.log(`[HelloWorld] ${s}`);
    }

    onTapBanner()         { admob?.Banner?.show?.(this.unitId('banner')); this.setStatus('Banner.show'); }
    onTapInterstitial()   { admob?.Interstitial?.load?.(this.unitId('inter'),    () => admob?.Interstitial?.show?.()); this.setStatus('Interstitial.load+show'); }
    onTapRewarded()       { admob?.Rewarded?.load?.(this.unitId('rewarded'),     () => admob?.Rewarded?.show?.()); this.setStatus('Rewarded.load+show'); }
    onTapRwInterstitial() { admob?.RewardedInterstitial?.load?.(this.unitId('rwInter'), () => admob?.RewardedInterstitial?.show?.()); this.setStatus('RwInterstitial.load+show'); }
    onTapAppOpen()        { admob?.AppOpen?.load?.(this.unitId('appOpen'),       () => admob?.AppOpen?.show?.()); this.setStatus('AppOpen.load+show'); }
    onTapNative()         { admob?.NativeAd?.load?.(this.unitId('native'),       (ad: any) => admob?.NativeAd?.bind?.(ad)); this.setStatus('NativeAd.load+bind'); }
}
