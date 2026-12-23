Pod::Spec.new do |s|
  s.name             = 'th_paste_button'
  s.version          = '0.1.0'
  s.summary          = "Apple's own Paste button as a Flutter widget."
  s.description      = <<-DESC
Shows UIPasteControl, which hands over the clipboard without a question of the phone, and asks
whether the clipboard holds a web link without reading it.
                       DESC
  s.homepage         = 'https://github.com/niktravelhunter/th-system-settings'
  s.license          = { :type => 'MIT', :file => '../LICENSE' }
  s.author           = 'Niklas Brenner'
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'Flutter'
  s.platform         = :ios, '15.0'
  s.swift_version    = '5.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end
