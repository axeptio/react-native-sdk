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
# Two aggregate targets can share one user project: it is changed once.
installer = FakeInstaller.new([FakeAggregate.new(project), FakeAggregate.new(project)])

runs = (ARGV[ARGV.index("--runs") + 1] if ARGV.include?("--runs")).to_i
runs = 1 if runs < 1
runs.times { axeptio_embed_ios_sdk(installer) }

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
