# PremiumAds AdMob Adapter v2 — Native Integration Notes (iOS + Android)

Verified working with **Cocos Creator 3.8.8** on:
- iOS Simulator (arm64)
- **Real iPhone** (iPhone 16 Pro Max, code-signed)
- Android emulator (arm64-v8a, Android 13)

All six formats load through the PremiumAds mediation adapter on every target
(Banner / Interstitial / Rewarded / RewardedInterstitial / AppOpen / Native),
confirmed via `PremiumAdsAdapter.setDebug(true)` (see "Debug logging" below).

---

## iOS

### Podfile (the parts that matter)
```ruby
platform :ios, '13.0'          # GMA 13.x + the adapter REQUIRE iOS 13+
target '<YourTarget>' do
  pod 'Google-Mobile-Ads-SDK', '~> 13.0'
  pod 'PremiumAdsGoogleAdapter', '~> 1.0.8'   # on CocoaPods trunk
end

# GMA 13.x ships Swift code. Pure C++/Obj-C app targets (Cocos, and many
# game engines) don't auto-link the Swift runtime, so link the compat shims:
post_install do |installer|
  swift_compat = [
    '-L$(DT_TOOLCHAIN_DIR)/usr/lib/swift/$(PLATFORM_NAME)',
    '-lswiftCompatibility51', '-lswiftCompatibility56',
    '-lswiftCompatibilityConcurrency', '-lswiftCompatibilityPacks',
  ]
  installer.aggregate_targets.each do |agg|
    agg.user_project.targets.each do |t|
      t.build_configurations.each do |c|
        c.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '13.0'
        ldflags = Array(c.build_settings['OTHER_LDFLAGS'] || ['$(inherited)'])
        swift_compat.each { |f| ldflags << f unless ldflags.include?(f) }
        c.build_settings['OTHER_LDFLAGS'] = ldflags
      end
    end
    agg.user_project.save
  end
end
```

Also required: `GADApplicationIdentifier` in Info.plist, or GMA throws at launch.

---

## ⚠️ Troubleshooting: `ld: framework 'PremiumAdsGoogleAdapter' not found`

If `pod install` succeeds (you see `PremiumAdsGoogleAdapter (1.0.8)` in
`Podfile.lock`) but the **link/archive** step fails with:

```
ld: warning: ignoring duplicate libraries: '-lIronSourceAdQuality', '-lbz2', ...
ld: framework 'PremiumAdsGoogleAdapter' not found
clang++: error: linker command failed with exit code 1
```

…the pod is fine; the **linker is given `-framework PremiumAdsGoogleAdapter`
but no FRAMEWORK_SEARCH_PATH that contains it**. `PremiumAdsGoogleAdapter` is a
**static `.xcframework`**. Checklist, in order of likelihood:

1. **Build the `.xcworkspace`, NOT the `.xcodeproj`.** CocoaPods only wires the
   framework search paths through the workspace. Archiving the bare project ⇒
   "framework not found".

2. **Keep `$(inherited)` in the target build settings.** This is the usual cause
   when `pod install` clearly worked. If the app target overrides
   `FRAMEWORK_SEARCH_PATHS` or `OTHER_LDFLAGS` *without* `$(inherited)`, it keeps
   the `-framework PremiumAdsGoogleAdapter` flag but drops the Pods search path:
   - Target → Build Settings → **Framework Search Paths** → must include
     `$(inherited)` (which expands to `$(PODS_CONFIGURATION_BUILD_DIR)/...`).
   - Same for **Other Linker Flags** (`OTHER_LDFLAGS`).
   The `ignoring duplicate libraries` warnings are a tell-tale that LDFLAGS are
   being hand-managed — re-add `$(inherited)` and remove the manual duplicates.

3. **Check it per build configuration.** The error above is from an **Archive**
   (Release). Make sure the *Release* config (not just Debug) inherits the Pods
   xcconfig — a custom `xxx.xcconfig` that doesn't `#include` the
   `Pods-<Target>.release.xcconfig` will break only release/archive.

4. **If it still won't resolve**, add to the Podfile (matches the official iOS
   sample at `adapter-gen2/samples/ios`):
   ```ruby
   use_frameworks! :linkage => :static
   ```
   This makes CocoaPods produce/locate the static framework deterministically.

5. After any of the above: `pod deintegrate && pod install`, then clean build
   folder (⇧⌘K) and rebuild the **workspace**.

---

## Android

`native/engine/android/build.gradle` is applied at the **root** Gradle project
(`apply from: NATIVE_DIR + "/build.gradle"` in the generated `proj/build.gradle`),
so it must be **root-safe** — expose the JFrog repo via `allprojects`, and put the
actual dependencies in the **app module** (`app/build.gradle`):

```gradle
// native/engine/android/build.gradle  (root-safe)
allprojects {
    repositories {
        google(); mavenCentral()
        maven { url 'https://repo.premiumads.net/artifactory/mobile-ads-sdk/' }
    }
}
```
```gradle
// native/engine/android/app/build.gradle  (dependencies block)
implementation 'com.google.android.gms:play-services-ads:23.6.0'
implementation 'net.premiumads.sdk:admob-adapter-v2:1.0.9'
```
And the AdMob app id meta-data in `app/AndroidManifest.xml` (or GMA crashes):
```xml
<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID"
           android:value="ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY"/>
```

A bare `android { } / dependencies { }` block in this root file will fail the
Gradle config (the root project has no Android plugin) — keep deps in the module.

---

## Debug logging — `PremiumAdsAdapter.setDebug(true)`

Matches the docs (https://docs.premiumads.net/docs/google-admob). Enable it and
you get per-format lines confirming the adapter is actually serving:
```
D/PremiumAdsAdapter: [Banner] Loading ad with unit: <id>
D/PremiumAdsAdapter: [Banner] Ad loaded successfully
D/PremiumAdsAdapter: [Banner] Impression recorded
```
- Android: Logcat tag `PremiumAdsAdapter`
- iOS: Xcode console, prefix `[PremiumAdsAdapter]`

---

## Note on the native demo hooks

`native/engine/ios/AppDelegate.mm` and
`native/engine/android/app/src/com/cocos/game/AppActivity.java` contain a
**native verification hook** (`pacRunDemo`) that, on launch, enables `setDebug`,
initializes GMA, loads all six formats and presents the interstitial. This is a
test harness used to validate the adapter end-to-end on real devices/emulators.
Remove those `pac*` methods (and the call in `applicationDidBecomeActive` /
`onCreate`) for a production build — real ad requests should go through the
`Google AdMob for Cocos Creator` extension API from your game scripts.
