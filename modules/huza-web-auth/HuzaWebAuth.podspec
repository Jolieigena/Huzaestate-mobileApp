Pod::Spec.new do |s|
  s.name         = "HuzaWebAuth"
  s.version      = "1.0.0"
  s.summary      = "Web sign-in in Apple's secure sign-in sheet for the HuzaEstate app."
  s.homepage     = "https://huzaestate.com"
  s.license      = { :type => "UNLICENSED" }
  s.authors      = { "Huzalabs" => "info@huzalabs.com" }
  s.platforms    = { :ios => "15.1" }
  s.source       = { :git => "https://github.com/Jolieigena/Huzaestate-mobileApp.git", :tag => s.version.to_s }
  s.source_files = "ios/*.{h,m}"
  s.frameworks   = "AuthenticationServices", "UIKit"
  if respond_to?(:install_modules_dependencies, true)
    install_modules_dependencies(s)
  else
    s.dependency "React-Core"
  end
end
