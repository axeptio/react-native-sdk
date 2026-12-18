<img src="https://github.com/user-attachments/assets/09c669ea-3187-4fc2-8763-c209d8f4cde4" width="600" height="300"/>

> **Status: LTS.** 2.4.0 is the long-term-support version of the React Native SDK: it works, but known bugs are not always fixed and it gets no new features. Versions older than 2.4.0 are deprecated: upgrade at least to 2.4.0.
> The supported way to collect consent in a React Native app is the headless API: see the [React Native guide](https://github.com/axeptio/headless-cmp-client/blob/master/docs/guides/react-native.md) and the [React Native example](https://github.com/axeptio/headless-cmp-client/tree/master/examples/react-native).

# Axeptio React Native SDK Integration

![License](https://img.shields.io/badge/license-Apache%202.0-blue.svg) ![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg) ![React Native Compatibility](https://img.shields.io/badge/React%20Native-%3E%3D%20065-blue) ![Android SDK](https://img.shields.io/badge/Android%20SDK-%3E%3D%2026-blue) ![iOS Version](https://img.shields.io/badge/iOS%20Versions-%3E%3D%2015-blue)

This repository demonstrates how to implement the **Axeptio React Native SDK** into your mobile applications to handle user consent for GDPR compliance and other privacy regulations.

The SDK is customizable for both brands and publishers, depending on your use case and requirements.

## 📑 Table of Contents

1. [GitHub Access Token Setup](#github-access-token-setup)
2. [Setup](#setup)
   - [Installation](#installation)
   - [Android Setup](#android-setup)
   - [iOS Setup](#ios-setup)
3. [Initialize the SDK on App Startup](#initialize-the-sdk-on-app-startup)
4. [ATT (App Tracking Transparency) Integration Note](#att-app-tracking-transparency-integration-note)
5. [Responsibilities: Mobile App vs SDK](#responsibilities-mobile-app-vs-sdk)
6. [Get Stored Consents](#get-stored-consents)
7. [Show Consent Popup on Demand](#show-consent-popup-on-demand)
8. [Sharing Consents with Other Web Views](#sharing-consents-with-other-web-views)
9. [iOS WebView Consent Synchronization](#ios-webview-consent-synchronization)
   - [Understanding the iOS Cookie Isolation Issue](#understanding-the-ios-cookie-isolation-issue)
   - [Token-based Synchronization](#token-based-synchronization)
   - [Optimized WebView Configuration](#optimized-webview-configuration)
   - [Troubleshooting and Diagnostics](#troubleshooting-and-diagnostics)
10. [Clear Users Consent Choices](#clear-users-consent-choices)
11. [Events](#events)
    - [Event Source Identification](#event-source-identification)

<br><br>

## GitHub Access Token Setup

When setting up your project or accessing certain GitHub services, you may be prompted to create a GitHub Access Token. Please note that generating this token requires:

- A valid **GitHub account**.
- **Two-factor authentication (2FA)** enabled.

To avoid authentication issues during setup, we recommend reviewing the [official GitHub Access Token Documentation](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens) or detailed instructions on how to create your token and ensure 2FA is properly configured.
Following these steps will help you generate a token smoothly and reduce onboarding friction.

<br><br><br>

## Setup

#### Installation

To install the **Axeptio React Native SDK**, run one of the following commands:

###### Using npm:

```bash
npm install --save @axeptio/react-native-sdk@2.4.0
```

###### Using yarn:

```bash
yarn add @axeptio/react-native-sdk@2.4.0
```

This installs 2.4.0, the LTS version.

#### Android Setup

- **Minimum SDK version**: 26.
- Add the **Maven GitHub repository** and **credentials** to your **app's** `android/build.gradle` (located at the root level of your `.gradle` file).
  The snippet below is added to your `android/build.gradle` file, in the repositories block. It configures Gradle to pull the Axeptio Android SDK from a private GitHub repository.
- Your [GITHUB_TOKEN] scopes need [read:packages, repo]

```gradle
allprojects {
    repositories {
        google()
        mavenCentral()
        maven {
            url = uri("https://maven.pkg.github.com/axeptio/axeptio-android-sdk")
            credentials {
                username = "[GITHUB_USERNAME]"
                password = "[GITHUB_TOKEN]"
            }
        }
    }
}
```

#### iOS Setup

- We support **iOS versions >= 15**.
- The iOS SDK the React Native SDK embeds depends on your React Native version:

| React Native | Axeptio iOS SDK | Comes from |
| --- | --- | --- |
| >= 0.75 | 2.5.2 | Swift Package Manager (React Native's `spm_dependency`) |
| < 0.75 | 2.4.0 (deprecated) | CocoaPods trunk (`AxeptioIOSSDK` pod) |

Upgrade React Native to 0.75 or later to get the iOS SDK 2.5.2.

##### React Native >= 0.75: embed AxeptioSDK in your app

The iOS SDK 2.5.2 is a dynamic framework from Swift Package Manager. With static pods (the React Native and Expo default) CocoaPods links it but does not embed it in your app. **Without the step below the app builds, then crashes at launch** with `dyld: Library not loaded: @rpath/AxeptioSDK.framework/AxeptioSDK`.

Add two lines to `ios/Podfile`. The first loads the helper that ships with the SDK; the second adds `AxeptioSDK` to your app target, so Xcode links and embeds it:

```ruby
# At the top of ios/Podfile
require Pod::Executable.execute_command('node', ['-p', 'require.resolve("@axeptio/react-native-sdk/ios/axeptio_ios_sdk.rb", {paths: [process.argv[1]]})', __dir__]).strip

# In the existing post_install block
post_install do |installer|
  axeptio_embed_ios_sdk(installer)
  react_native_post_install(
    # ... keep your existing arguments
  )
end
```

Then run `pod install`. The step changes only app targets, is safe to run again, and does nothing on React Native < 0.75, where CocoaPods embeds the 2.4.0 pod itself. Instead of the Podfile step you can add the `AxeptioSDK` package product to your app target in Xcode (target > General > Frameworks, Libraries, and Embedded Content), but `pod install` does not keep that change if you regenerate the project.

**Expo:** `expo prebuild` regenerates `ios/Podfile`, so apply the step with a config plugin. Copy [`example-expo/plugins/withAxeptioIosSdk.js`](example-expo/plugins/withAxeptioIosSdk.js) and [`axeptioIosSdkPodfile.js`](example-expo/plugins/axeptioIosSdkPodfile.js) into your app and add `"./plugins/withAxeptioIosSdk"` to `plugins` in `app.json`.

##### Install the pods

Run the following command to install the dependencies:

```bash
npx pod-install
```

You can find a basic usage of the Axeptio SDK in the [example folder](https://github.com/axeptio/react-native-sdk/tree/master/example). Please check the folder for more detailed implementation examples.
<br><br><br>

## 🚀Initialize the SDK on App Startup

To initialize the **Axeptio React Native SDK** in your app, you need to set it up when your application starts. The SDK can be configured for different use cases, such as brands or publishers, using the `AxeptioService` enum. This allows you to customize the SDK according to your specific needs (e.g., handling GDPR consent for brands or publishers).

Here’s a step-by-step guide on how to initialize the SDK:

```javascript
import AxeptioSDK, { AxeptioService } from '@axeptio/react-native-sdk';

async function init() {
  try {
    // Initialize the SDK with the desired service (brands or publishers)
    await AxeptioSDK.initialize(
      AxeptioService.brands, // Choose between AxeptioService.brands or AxeptioService.tcfPublishers
      [your_client_id], // Replace with your client ID (as provided by Axeptio)
      [your_cookies_version], // Replace with your current cookies version (as defined by your platform)
      [optional_consent_token] // Optional: If available, provide an existing consent token to restore previous consent choices
    );

    // Setup the user interface for consent management
    await AxeptioSDK.setupUI();

    console.log('Axeptio SDK initialized successfully!');
  } catch (error) {
    console.error('Error initializing Axeptio SDK:', error);
  }
}
```

##### Parameters:

- `AxeptioService`: This enum defines the type of service you’re using:
  - `AxeptioService.brands`: Use this for brands and advertisers. This setup is typically used for compliance with GDPR and other privacy regulations for tracking user consent.
  - `AxeptioService.tcfPublishers`: Use this for publishers. It helps with managing user consent under the **Transparency and Consent Framework (TCF)** , which is common for handling GDPR consent in the context of digital publishing.
- `your_client_id`: Replace this with your unique **client ID** provided by Axeptio when you set up your account. This ID identifies your organization or application in the system.
- `your_cookies_version`: This is a version identifier for your cookies. It helps manage different cookie policies and consent flows over time. This value should be incremented when your cookie policy changes.
- `optional_consent_token`: This token (if available) allows you to pass a previously stored consent token to restore the user's previous consent choices. This is optional, and you can skip it if it's not required.

<br><br><br>

## ATT (App Tracking Transparency) Integration Note:

The Axeptio SDK does not handle the user permission for tracking in the **App Tracking Transparency (ATT)** framework. It is the responsibility of your app to manage this permission and decide how the **Axeptio Consent Management Platform (CMP)** and the **ATT permission** should coexist.

###### Apple Guidelines

Your app must comply with [Apple's guidelines](https://developer.apple.com/app-store/review/guidelines/#5.1.2) for disclosing the data collected by your app and requesting the user's permission for tracking.

To manage ATT, you can use the [react-native-tracking-transparency](https://www.npmjs.com/package/react-native-tracking-transparency) widget.

- **ATT Flow**: Ensure that the ATT prompt is displayed to the user before you ask for consent in the Axeptio CMP. This ensures that you comply with Apple's privacy requirements.
- **Apple's ATT Guidelines**: Make sure that you follow [Apple's ATT guidelines](https://developer.apple.com/documentation/apptrackingtransparency) for proper implementation.

##### Steps to Integrate ATT:

1. **Install the library**:
   You need to install the `react-native-tracking-transparency` library to handle ATT requests.

Using npm:

```bash
   npm install --save react-native-tracking-transparency
```

Or using yarn:

```yarn
yarn add react-native-tracking-transparency
```

2. **Update `Info.plist`**:
   Add the following key to your `Info.plist` file to explain why your app requires user tracking:

```xml
<key>NSUserTrackingUsageDescription</key>
<string>Explain why you need user tracking</string>
```

3. **Manage the ATT Popup**:
   Before displaying the Axeptio CMP UI, you need to request ATT permission and handle the user's response. Here's how you can manage the ATT popup:

```javascript
import {
  getTrackingStatus,
  requestTrackingPermission,
} from 'react-native-tracking-transparency';

async function handleATT() {
  // Check the current tracking status
  let trackingStatus = await getTrackingStatus();

  // If status is not determined, request permission
  if (trackingStatus === 'not-determined') {
    trackingStatus = await requestTrackingPermission();
  }

  // If tracking is denied, update the Axeptio SDK with the user's decision
  if (trackingStatus === 'denied') {
    await AxeptioSDK.setUserDeniedTracking();
  } else {
    // If tracking is allowed, initialize the Axeptio SDK UI
    await AxeptioSDK.setupUI();
  }
}
```

<br><br><br>

## 🧑‍💻Responsibilities: Mobile App vs SDK

The **Axeptio SDK** and your mobile application have distinct responsibilities when it comes to managing user consent and tracking:

##### Mobile Application Responsibilities:

- Implementing and managing the **App Tracking Transparency (ATT)** permission flow.
- Deciding when to show the **ATT** prompt in relation to the **Axeptio CMP**.
- Properly declaring data collection practices in **App Store privacy labels**.
- Handling SDK events and updating app behavior based on user consent.

##### Axeptio SDK Responsibilities:

- Displaying the consent management platform (**CMP**) interface.
- Managing and storing user consent choices.
- Sending consent status through APIs.

> **Important**: The SDK does **not** automatically handle **ATT permissions**. These must be explicitly managed by the host application, as shown in the implementation examples above.

<br><br><br>

## Get Stored Consents

You can retrieve the consents that are stored by the **Axeptio SDK** in **UserDefaults** (iOS) or **SharedPreferences** (Android). This allows your app to access the consent status even after the app has been closed and reopened.

#### iOS (UserDefaults)

For iOS, consents are stored in the **UserDefaults** system. You can use the standard `UserDefaults` API to access and retrieve the consent data.

```swift
// Example for retrieving consents in iOS
let consentStatus = UserDefaults.standard.string(forKey: "axeptioConsentStatus")
```

#### Android (SharedPreferences)

For Android, consents are stored in **SharedPreferences**. You can access them using the standard `SharedPreferences` API to retrieve the stored consent status.

```java
// Example for retrieving consents in Android
SharedPreferences prefs = context.getSharedPreferences("axeptio", Context.MODE_PRIVATE);
String consentStatus = prefs.getString("axeptioConsentStatus", "default_value");
```

#### Accessing Consent Status in SDK

```javascript
// Get the stored consent status
const consentStatus = await AxeptioSDK.getConsentStatus();
console.log('Consent status:', consentStatus);

// Returns null if no consent has been set yet
if (consentStatus === null) {
  console.log('No consent data available');
}
```

The `getConsentStatus()` method retrieves the consent status string stored by the Axeptio SDK. This is available on both iOS and Android platforms without requiring additional dependencies.

For advanced debugging or to access additional consent-related data:

- iOS: Use platform-specific TCF APIs like `getVendorConsents()`, `getConsentedVendors()`, etc.
- Android: Use `getConsentDebugInfo()` to retrieve all SharedPreferences data

For manual access to platform-specific storage (advanced usage only), you can still read from `UserDefaults` on iOS or `SharedPreferences` on Android using a library like [react-native-default-preference](https://github.com/kevinresol/react-native-default-preference).
<br><br><br>

## Show Consent Popup on Demand

You can trigger the consent popup to open at any time during the app's lifecycle.
To show the consent popup, use the following method:

```java
AxeptioSdk.showConsentScreen();
```

<br><br><br>

## Sharing Consents with Other Web Views

The SDK can share the user's consent with your website, in both directions. It works for both services, **brands** (`AxeptioService.brands`) and **publishers** (`AxeptioService.tcfPublishers`): the SDK appends the token and sends the consent proof for either service.

The consent travels as a token in the `axeptio_token` URL parameter. The Axeptio widget on your website reads it and restores the consent saved in the app, so the banner does not show again.

### Conditions for a restore

A consent is restored only when all of these hold:

- **Same project:** the app's client ID is your website's project ID.
- **Same configuration:** the app's cookies version names the cookie configuration your website loads. Two different configurations never match, even with the same token.
- **Production:** your website loads the production Axeptio widget. The SDK always uses the production widget.
- **Not opt-out:** your website's consent mode is not `opt_out`. In that mode the widget does not restore from a token.

### App to Web

The SDK provides a helper function to append the `axeptio_token` query parameter to any URL. You can either use the current user token stored in the SDK or pass a custom token. Check that `getAxeptioToken()` returned a token before you append it: the SDK has none until it gets one from the widget. On iOS, the helper also adds the `clientId` and `cookiesVersion` parameters.

```javascript
const token = await AxeptioSDK.getAxeptioToken();
if (token) {
  const url = await AxeptioSDK.appendAxeptioTokenURL(
    'https://myurl.com',
    token
  );
  // The resulting URL will be:
  // Android: https://myurl.com?axeptio_token=[token]
  // iOS:     https://myurl.com?clientId=[client_id]&cookiesVersion=[cookies_version]&axeptio_token=[token]
}
```

### Web to App

Pass the token of your website's visitor as the fourth argument of `initialize`. The widget in the app then restores the consent given on the website. The conditions above apply.

Your website has to hand the token to the app, for example in a deep link. The Brands widget stores it as `$$token` in the `axeptio_cookies` cookie; the TCF widget stores it as `_ax_token` in `localStorage`.

```javascript
await AxeptioSDK.initialize(
  AxeptioService.brands, // or AxeptioService.tcfPublishers
  'your_client_id',
  'your_cookies_version',
  tokenFromWebsite
);
```

<br><br><br>

## iOS WebView Consent Synchronization

### Understanding the iOS Cookie Isolation Issue

Starting with iOS 14, Apple's WKWebView uses isolated cookie storage that doesn't reliably synchronize with the native app's cookie storage (`NSHTTPCookieStorage`). This affects consent state synchronization between:

- Native SDK consent popups (`AxeptioSDK.showConsentScreen()`)
- WebView-based implementations loading Axeptio widgets

**Symptoms:**

- Consent granted via native popup not recognized in WebView
- Consent granted in WebView not recognized by native SDK
- Widget not appearing on physical iOS devices (works in simulators)
- Erratic popup behavior with dual WebView/native implementations

### Token-based Synchronization

The recommended solution is token-based synchronization instead of relying on cookies:

#### Basic Usage

```javascript
import AxeptioSDK from '@axeptio/react-native-sdk';

// Get consent data for WebView synchronization
const consentData = await AxeptioSDK.getConsentDataForWebView();

// Generate JavaScript injection code
const injectionScript = await AxeptioSDK.getWebViewInjectionScript();

// Use with WebView
<WebView
  source={{ uri: 'https://your-website.com' }}
  injectedJavaScript={injectionScript}
  onMessage={(event) => {
    const result = AxeptioSDK.validateWebViewSyncResult(event.nativeEvent.data);
    if (result.success) {
      console.log('Consent synchronized successfully');
    }
  }}
/>;
```

#### URL-based Token Synchronization

For cases where JavaScript injection isn't sufficient:

```javascript
// Add token parameters to URL
const tokenizedUrl = await AxeptioSDK.syncConsentWithWebView(
  'https://your-website.com'
);

<WebView source={{ uri: tokenizedUrl }} />;
```

### Optimized WebView Configuration

Use iOS-optimized WebView configuration to maximize consent synchronization reliability:

#### Automatic Configuration

```javascript
import AxeptioSDK from '@axeptio/react-native-sdk';

// Apply all recommended iOS settings automatically
<WebView
  {...AxeptioSDK.getWebViewProps()}
  source={{ uri: 'https://your-website.com' }}
/>;
```

#### Manual Configuration

```javascript
import { IOSConfigUtils } from '@axeptio/react-native-sdk';

const config = IOSConfigUtils.getOptimizedWebViewConfig();

<WebView
  incognito={config.incognito} // false - enable cookie sharing
  cacheEnabled={config.cacheEnabled} // false - prevent stale consent state
  sharedCookiesEnabled={config.sharedCookiesEnabled} // true - attempt cookie sync
  source={{ uri: 'https://your-website.com' }}
/>;
```

### Troubleshooting and Diagnostics

#### Run Diagnostic Tests

```javascript
// Get comprehensive diagnostic information
const diagnostics = await AxeptioSDK.getDiagnosticInfo();
console.log(diagnostics);

// Test WebView cookie synchronization capability
const testResult = await AxeptioSDK.testWebViewCookieSync();
console.log('Test passed:', testResult.passed);
console.log('Details:', testResult.details);
console.log('Recommendations:', testResult.recommendations);
```

#### WebView Capability Testing

Inject capability test script to validate WebView functionality:

```javascript
const capabilityScript = AxeptioSDK.getWebViewCapabilityTestScript();

<WebView
  source={{ uri: 'https://your-website.com' }}
  injectedJavaScript={capabilityScript}
  onMessage={(event) => {
    const data = JSON.parse(event.nativeEvent.data);
    if (data.type === 'axeptio_webview_capability_test') {
      console.log('WebView capabilities:', data.results);
    }
  }}
/>;
```

#### Common Solutions

1. **Widget not appearing on iOS physical devices:**

   ```javascript
   // Use native-only approach on problematic iOS versions
   import { IOSConfigUtils } from '@axeptio/react-native-sdk';

   if (IOSConfigUtils.isProblematicIOSVersion()) {
     // Show native popup instead
     AxeptioSDK.showConsentScreen();
   } else {
     // Use WebView with proper sync
     const script = await AxeptioSDK.getWebViewInjectionScript();
     // ... configure WebView with script
   }
   ```

2. **Dual WebView/Native conflicts:**

   ```javascript
   // Remove custom WebView implementations, use SDK methods only
   await AxeptioSDK.initialize(/* ... */);
   await AxeptioSDK.setupUI();
   AxeptioSDK.showConsentScreen(); // Native popup only
   ```

3. **React version compatibility issues:**
   Ensure all components use compatible React versions:
   - App: React 19.x
   - SDK: React 19.x
   - Widget-client: React 19.x (if using WebView)

<br><br><br>

## Clear Users Consent Choices

To clear the consent choices stored by the SDK, use the following method:

```java
AxeptioSdk.clearConsent();
```

This will remove all the stored consent data.
<br><br><br>

## Events

The Axeptio SDK triggers various events to notify the app when the user has taken actions related to consent.

To handle these events, you can add an `AxeptioEventListener`. This allows you to react to events such as the consent popup being closed or updates to Google Consent Mode.

```java
const listener: AxeptioEventListener = {
  onPopupClosedEvent: () => {
    // Retrieve consents from UserDefaults/SharedPreferences
    // Check user preferences
    // Run external processes/services based on user consents
  },

  onGoogleConsentModeUpdate: (_consents) => {
    // Handle Google Consent V2 status update
    // You can take further actions based on the consent state
  },
};

// Add the listener to the Axeptio SDK
AxeptioSDK.addListener(listener);
```

### Event Source Identification

Events sent from the SDK (including those triggered via the internal WebView) include an `event_source` value to distinguish between App and Web contexts. This ensures analytics and KPIs are correctly attributed in the Axeptio back office.

The following values are used:

- `sdk-app-tcf`: TCF popup inside mobile apps.
- `sdk-web-tcf`: TCF popup in web browsers.
- `sdk-app-brands`: Brands widget loaded in apps.
- `sdk-web`: Brands widget on websites.

This tagging is handled automatically by the native SDK components used under the hood in the React Native module.

<br><br>

For more detailed information, you can visit the [Axeptio documentation](https://support.axeptio.eu/hc/en-gb).
We hope this guide helps you get started with the Axeptio React Native SDK. Good luck with your integration, and thank you for choosing Axeptio!
