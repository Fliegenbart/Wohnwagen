require 'xcodeproj'

# Standalone runner so a normal application build does not depend on UI testing.
project = Xcodeproj::Project.new('Review.xcodeproj')
tests = project.new_target(:ui_test_bundle, 'Review', :ios, '17.0')
tests.build_configurations.each do |configuration|
  configuration.build_settings.merge!(
    'PRODUCT_BUNDLE_IDENTIFIER' => 'com.camperready.ReviewTests',
    'SWIFT_VERSION' => '5.0',
    'TARGETED_DEVICE_FAMILY' => '1',
    'GENERATE_INFOPLIST_FILE' => 'YES',
    'PRODUCT_NAME' => '$(TARGET_NAME)'
  )
end
tests.add_file_references([project.main_group.new_file('Review.swift')])
project.save
scheme = Xcodeproj::XCScheme.new
scheme.add_build_target(tests)
scheme.add_test_target(tests)
scheme.save_as(project.path, 'Review', true)
