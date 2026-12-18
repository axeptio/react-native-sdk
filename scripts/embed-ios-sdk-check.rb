# Runs ios/axeptio_ios_sdk.rb's axeptio_embed_ios_sdk against a fake Xcode
# project (no CocoaPods, no xcodeproj gem) and prints what it changed as JSON.
#
# Usage: ruby scripts/embed-ios-sdk-check.rb [--with-spm-helper] [--runs N]
#
# --with-spm-helper defines spm_dependency the way React Native >= 0.75 does.
# --runs N calls the helper N times on the same project (idempotence).

require "json"

module Xcodeproj
  class Project
    module Object
      class XCRemoteSwiftPackageReference
        attr_accessor :repositoryURL, :requirement
      end

      class XCSwiftPackageProductDependency
        attr_accessor :package, :product_name
      end

      class PBXBuildFile
        attr_accessor :product_ref
      end
    end
  end
end

FakeRoot = Struct.new(:package_references)
FakePhase = Struct.new(:files)
FakeTarget = Struct.new(:name, :product_type, :package_product_dependencies, :frameworks_build_phase)

class FakeProject
  attr_reader :root_object, :targets, :saves

  def initialize(targets)
    @root_object = FakeRoot.new([])
    @targets = targets
    @saves = 0
  end

  def new(klass)
    klass.new
  end

  def save
    @saves += 1
  end
end

FakeAggregate = Struct.new(:user_project)
FakeInstaller = Struct.new(:aggregate_targets)

if ARGV.include?("--with-spm-helper")
  def spm_dependency(spec, url:, requirement:, products:); end
end

require_relative "../ios/axeptio_ios_sdk"

def target(name, type)
  FakeTarget.new(name, type, [], FakePhase.new([]))
end

app = target("App", "com.apple.product-type.application")
ext = target("Widget", "com.apple.product-type.app-extension")
project = FakeProject.new([app, ext])

# --existing-requirement V: the user project already references the SDK URL,
# pinned to exact version V, and the app target already uses its product.
if ARGV.include?("--existing-requirement")
  ref = Xcodeproj::Project::Object::XCRemoteSwiftPackageReference.new
  ref.repositoryURL = "https://github.com/axeptio/axeptio-ios-sdk"
  ref.requirement = { "kind" => "exactVersion", "version" => ARGV[ARGV.index("--existing-requirement") + 1] }
  project.root_object.package_references << ref
  dep = Xcodeproj::Project::Object::XCSwiftPackageProductDependency.new
  dep.package = ref
  dep.product_name = "AxeptioSDK"
  app.package_product_dependencies << dep
  # --linked: the product is also in the app's Frameworks build phase.
  if ARGV.include?("--linked")
    file = Xcodeproj::Project::Object::PBXBuildFile.new
    file.product_ref = dep
    app.frameworks_build_phase.files << file
  end
end

# --foreign-product: the app target uses an AxeptioSDK product of another package.
if ARGV.include?("--foreign-product")
  other = Xcodeproj::Project::Object::XCRemoteSwiftPackageReference.new
  other.repositoryURL = "https://example.com/fork/axeptio-ios-sdk"
  other.requirement = { "kind" => "exactVersion", "version" => "9.9.9" }
  project.root_object.package_references << other
  dep = Xcodeproj::Project::Object::XCSwiftPackageProductDependency.new
  dep.package = other
  dep.product_name = "AxeptioSDK"
  app.package_product_dependencies << dep
end
# Two aggregate targets can share one user project: it is changed once.
installer = FakeInstaller.new([FakeAggregate.new(project), FakeAggregate.new(project)])

runs = (ARGV[ARGV.index("--runs") + 1] if ARGV.include?("--runs")).to_i
runs = 1 if runs < 1
begin
  runs.times { axeptio_embed_ios_sdk(installer) }
rescue => e
  puts JSON.generate("error" => e.message)
  exit 0
end

describe = lambda do |t|
  {
    "products" => t.package_product_dependencies.map do |d|
      { "product" => d.product_name, "url" => d.package.repositoryURL }
    end,
    "linked" => t.frameworks_build_phase.files.map { |f| f.product_ref.product_name },
  }
end

puts JSON.generate(
  "packages" => project.root_object.package_references.map do |p|
    { "url" => p.repositoryURL, "requirement" => p.requirement }
  end,
  "app" => describe.call(app),
  "extension" => describe.call(ext),
  "saves" => project.saves,
)
