# The Axeptio iOS SDK that react-native-axeptio-sdk embeds.
#
# React Native >= 0.75 (it defines spm_dependency): iOS SDK 2.5.2 from Swift
# Package Manager. Below 0.75: the AxeptioIOSSDK 2.4.0 pod from CocoaPods trunk.
# To move to a new iOS SDK version, change AXEPTIO_IOS_SDK_SPM_VERSION.

AXEPTIO_IOS_SDK_SPM_URL = "https://github.com/axeptio/axeptio-ios-sdk".freeze
AXEPTIO_IOS_SDK_SPM_VERSION = "2.5.2".freeze
AXEPTIO_IOS_SDK_SPM_PRODUCT = "AxeptioSDK".freeze
AXEPTIO_IOS_SDK_POD_VERSION = "2.4.0".freeze

# Call it in the app's Podfile post_install, after react_native_post_install.
#
# AxeptioSDK.framework from Swift Package Manager is a dynamic framework. React
# Native's spm_dependency links it to the react-native-axeptio-sdk pod, but with
# static pods (the React Native and Expo default) Xcode does not embed it in the
# app, and the app crashes at launch with "dyld: Library not loaded". This adds
# the AxeptioSDK package product to every app target of the user project, so
# Xcode links and embeds it. It does nothing below React Native 0.75, where
# CocoaPods embeds the AxeptioIOSSDK pod itself, and nothing on a second run.
# It pins an existing reference to the SDK package to the required version, and
# fails if the app already takes AxeptioSDK from another package.
def axeptio_embed_ios_sdk(installer)
  return unless respond_to?(:spm_dependency, true)

  objects = Xcodeproj::Project::Object
  wanted = { "kind" => "exactVersion", "version" => AXEPTIO_IOS_SDK_SPM_VERSION }
  installer.aggregate_targets.map(&:user_project).compact.uniq.each do |project|
    changed = false
    apps = project.targets.select do |t|
      t.respond_to?(:product_type) && t.product_type == "com.apple.product-type.application"
    end

    package = project.root_object.package_references.find do |p|
      p.is_a?(objects::XCRemoteSwiftPackageReference) && p.repositoryURL == AXEPTIO_IOS_SDK_SPM_URL
    end
    # The pod resolves exactly AXEPTIO_IOS_SDK_SPM_VERSION: a reference to the
    # same package with another requirement would make SPM resolution fail.
    if package && (package.requirement || {}).transform_keys(&:to_s) != wanted
      package.requirement = wanted
      changed = true
    end

    apps.each do |target|
      existing = target.package_product_dependencies.find { |d| d.product_name == AXEPTIO_IOS_SDK_SPM_PRODUCT }
      if existing
        url = existing.package.respond_to?(:repositoryURL) ? existing.package.repositoryURL : nil
        if url == AXEPTIO_IOS_SDK_SPM_URL
          # A product that is not in the Frameworks phase is neither linked nor embedded.
          unless target.frameworks_build_phase.files.any? { |f| f.product_ref == existing }
            build_file = project.new(objects::PBXBuildFile)
            build_file.product_ref = existing
            target.frameworks_build_phase.files << build_file
            changed = true
          end
          next
        end

        raise "#{target.name} already uses the #{AXEPTIO_IOS_SDK_SPM_PRODUCT} product of #{url || 'a local package'}; " \
              "react-native-axeptio-sdk needs it from #{AXEPTIO_IOS_SDK_SPM_URL} #{AXEPTIO_IOS_SDK_SPM_VERSION}. " \
              "Remove that package from the app target, then run pod install again."
      end

      unless package
        package = project.new(objects::XCRemoteSwiftPackageReference)
        package.repositoryURL = AXEPTIO_IOS_SDK_SPM_URL
        package.requirement = wanted
        project.root_object.package_references << package
      end

      product = project.new(objects::XCSwiftPackageProductDependency)
      product.package = package
      product.product_name = AXEPTIO_IOS_SDK_SPM_PRODUCT
      target.package_product_dependencies << product

      build_file = project.new(objects::PBXBuildFile)
      build_file.product_ref = product
      target.frameworks_build_phase.files << build_file
      changed = true
    end

    project.save if changed
  end
end
