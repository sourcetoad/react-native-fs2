require "json"

package = JSON.parse(File.read(File.join(__dir__, "package.json")))

# react-native-fs2 5.x builds through Swift Package Manager (Package.swift).
# The React Native CLI still needs a podspec to discover iOS dependencies; CocoaPods apps must use react-native-fs2 4.x.
Pod::Spec.new do |s|
  s.name         = "RNFS2"
  s.version      = package["version"]
  s.summary      = package["description"]
  s.homepage     = package["homepage"]
  s.license      = package["license"]
  s.authors      = {
    "Johannes Lumpe" => "johannes@lum.pe",
    "Hagen Hübel" => "hhuebel@itinance.com",
    "Connor Tumbleson" => "connor@sourcetoad.com"
  }
  s.source       = { :git => "https://github.com/sourcetoad/react-native-fs2.git", :tag => "v#{s.version}" }
  s.ios.deployment_target = "16.0"
end
