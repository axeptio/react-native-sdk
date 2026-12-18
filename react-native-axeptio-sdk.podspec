require "json"
require_relative "ios/axeptio_ios_sdk"

package = JSON.parse(File.read(File.join(__dir__, "package.json")))
folly_compiler_flags = '-DFOLLY_NO_CONFIG -DFOLLY_MOBILE=1 -DFOLLY_USE_LIBCPP=1 -Wno-comma -Wno-shorten-64-to-32'

Pod::Spec.new do |s|
  s.name         = "react-native-axeptio-sdk"
  s.version      = package["version"]
  s.summary      = package["description"]
  s.homepage     = package["homepage"]
  s.license      = package["license"]
  s.authors      = package["author"]

  s.platforms    = { :ios => '15.0' }
  s.source       = { :git => "https://github.com/axeptio/react-native-sdk.git", :tag => "#{s.version}" }

  s.source_files = "ios/**/*.{h,m,mm,swift}"
  # The Axeptio iOS SDK 2.5.2 is published only through Swift Package Manager
  # (CocoaPods trunk is read-only). React Native >= 0.75 defines spm_dependency
  # (scripts/react_native_pods.rb) and gets 2.5.2; older React Native falls back
  # to the AxeptioIOSSDK 2.4.0 pod from trunk. Versions: ios/axeptio_ios_sdk.rb.
  if respond_to?(:spm_dependency, true)
    spm_dependency(s,
      url: AXEPTIO_IOS_SDK_SPM_URL,
      requirement: { kind: "exactVersion", version: AXEPTIO_IOS_SDK_SPM_VERSION },
      products: [AXEPTIO_IOS_SDK_SPM_PRODUCT]
    )
  else
    s.dependency "AxeptioIOSSDK", AXEPTIO_IOS_SDK_POD_VERSION
  end


  # Use install_modules_dependencies helper to install the dependencies if React Native version >=0.71.0.
  # See https://github.com/facebook/react-native/blob/febf6b7f33fdb4904669f99d795eba4c0f95d7bf/scripts/cocoapods/new_architecture.rb#L79.
  if respond_to?(:install_modules_dependencies, true)
    install_modules_dependencies(s)
  else
  s.dependency "React-Core"

  # Don't install the dependencies when we run `pod install` in the old architecture.
  if ENV['RCT_NEW_ARCH_ENABLED'] == '1' then
    s.compiler_flags = folly_compiler_flags + " -DRCT_NEW_ARCH_ENABLED=1"
    s.pod_target_xcconfig    = {
        "HEADER_SEARCH_PATHS" => "\"$(PODS_ROOT)/boost\"",
        "OTHER_CPLUSPLUSFLAGS" => "-DFOLLY_NO_CONFIG -DFOLLY_MOBILE=1 -DFOLLY_USE_LIBCPP=1",
        "CLANG_CXX_LANGUAGE_STANDARD" => "c++17"
    }
    s.dependency "React-Codegen"
    s.dependency "RCT-Folly"
    s.dependency "RCTRequired"
    s.dependency "RCTTypeSafety"
    s.dependency "ReactCommon/turbomodule/core"
   end
  end
end
