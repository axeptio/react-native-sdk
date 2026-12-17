# Evaluates react-native-axeptio-sdk.podspec without CocoaPods and prints, as
# JSON, how it declares the Axeptio iOS SDK.
#
# Usage: ruby scripts/podspec-ios-dependency.rb [--with-spm-helper]
#
# --with-spm-helper defines spm_dependency the way React Native >= 0.75 does
# (scripts/react_native_pods.rb); without it the podspec sees React Native < 0.75.

require "json"

PODSPEC = File.expand_path("../react-native-axeptio-sdk.podspec", __dir__)

$calls = { "dependencies" => [], "spm_dependencies" => [] }

module Pod
  class Spec
    attr_accessor :name, :version, :summary, :homepage, :license, :authors,
                  :platforms, :source, :source_files, :compiler_flags,
                  :pod_target_xcconfig

    def initialize
      yield self
    end

    def dependency(name, *requirements)
      $calls["dependencies"] << [name, *requirements]
    end
  end
end

if ARGV.include?("--with-spm-helper")
  def spm_dependency(spec, url:, requirement:, products:)
    $calls["spm_dependencies"] << {
      "pod" => spec.name, "url" => url, "requirement" => requirement, "products" => products,
    }
  end
end

eval(File.read(PODSPEC), binding, PODSPEC)

puts JSON.generate($calls)
