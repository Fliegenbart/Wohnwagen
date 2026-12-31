require 'fileutils'
require 'pathname'
require 'rubygems'
require 'xcodeproj'

ROOT = File.expand_path('..', __dir__)
PROJECT_PATH = File.join(ROOT, 'CamperReady.xcodeproj')

FileUtils.rm_rf(PROJECT_PATH)

project = Xcodeproj::Project.new(PROJECT_PATH)
project.root_object.attributes['LastUpgradeCheck'] = '2600'
project.root_object.attributes['TargetAttributes'] = {}

app_target = project.new_target(:application, 'CamperReady', :ios, '17.0')
test_target = project.new_target(:unit_test_bundle, 'CamperReadyTests', :ios, '17.0')
test_target.add_dependency(app_target)

def configure_target(target, bundle_id, test_host_path: nil)
  target.build_configurations.each do |config|
    config.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = bundle_id
    config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '17.0'
    config.build_settings['SWIFT_VERSION'] = '5.0'
    config.build_settings['SWIFT_EMIT_LOC_STRINGS'] = 'NO'
    config.build_settings['GENERATE_INFOPLIST_FILE'] = 'NO'
    config.build_settings['CODE_SIGN_STYLE'] = 'Automatic'
    config.build_settings['TARGETED_DEVICE_FAMILY'] = '1'
    config.build_settings['MARKETING_VERSION'] = '1.0'
    config.build_settings['CURRENT_PROJECT_VERSION'] = '5'
    config.build_settings['SWIFT_STRICT_CONCURRENCY'] = 'minimal'
    config.build_settings['ASSETCATALOG_COMPILER_APPICON_NAME'] = 'AppIcon'
    config.build_settings['LD_RUNPATH_SEARCH_PATHS'] = '$(inherited) @executable_path/Frameworks'
    next unless test_host_path

    config.build_settings['BUNDLE_LOADER'] = test_host_path
    config.build_settings['TEST_HOST'] = test_host_path
    config.build_settings['LD_RUNPATH_SEARCH_PATHS'] = '$(inherited) @loader_path/Frameworks @executable_path/Frameworks'
  end
end

configure_target(app_target, 'com.camperready.app')
configure_target(test_target, 'com.camperready.appTests', test_host_path: '$(BUILT_PRODUCTS_DIR)/CamperReady.app/CamperReady')

main_group = project.main_group
source_group = main_group.find_subpath('CamperReady', true)
test_group = main_group.find_subpath('CamperReadyTests', true)
scripts_group = main_group.find_subpath('Scripts', true)
scripts_group.set_source_tree('<group>')

def ensure_group(root_group, relative_directory)
  return root_group if relative_directory == '.' || relative_directory.empty?

  relative_directory.split('/').inject(root_group) do |group, path_component|
    group[path_component] || group.new_group(path_component)
  end
end

def add_files(project:, root_group:, target:, base_directory:)
  Dir.glob(File.join(base_directory, '**', '*.{swift,md}')).sort.each do |absolute_path|
    relative_path = Pathname.new(absolute_path).relative_path_from(Pathname.new(ROOT)).to_s
    relative_directory = File.dirname(relative_path)
    group = ensure_group(root_group, relative_directory.sub("#{root_group.display_name}/", ''))
    file_ref = group.files.find { |ref| ref.path == relative_path } || group.new_file(relative_path)
    target.source_build_phase.add_file_reference(file_ref) if absolute_path.end_with?('.swift')
  end
end

def add_asset_catalogs(root_group:, target:, base_directory:)
  Dir.glob(File.join(base_directory, '**', '*.xcassets')).sort.each do |absolute_path|
    relative_path = Pathname.new(absolute_path).relative_path_from(Pathname.new(ROOT)).to_s
    relative_directory = File.dirname(relative_path)
    group = ensure_group(root_group, relative_directory.sub("#{root_group.display_name}/", ''))
    file_ref = group.files.find { |ref| ref.path == relative_path } || group.new_file(relative_path)
    target.resources_build_phase.add_file_reference(file_ref)
  end
end

def add_project_files(root_group:, patterns:)
  patterns.each do |pattern|
    Dir.glob(File.join(ROOT, pattern)).sort.each do |absolute_path|
      relative_path = Pathname.new(absolute_path).relative_path_from(Pathname.new(ROOT)).to_s
      relative_directory = File.dirname(relative_path)
      group = ensure_group(root_group, relative_directory.sub("#{root_group.display_name}/", ''))
      group.files.find { |ref| ref.path == relative_path } || group.new_file(relative_path)
    end
  end
end

def apply_base_configurations(target:, debug_ref:, release_ref:)
  target.build_configurations.each do |config|
    config.base_configuration_reference = config.name == 'Debug' ? debug_ref : release_ref
  end
end

add_files(project: project, root_group: source_group, target: app_target, base_directory: File.join(ROOT, 'CamperReady'))
add_files(project: project, root_group: test_group, target: test_target, base_directory: File.join(ROOT, 'CamperReadyTests'))
add_asset_catalogs(root_group: source_group, target: app_target, base_directory: File.join(ROOT, 'CamperReady'))
add_project_files(root_group: source_group, patterns: ['CamperReady/Config/*.xcconfig', 'CamperReady/Support/*.plist', 'CamperReady/Support/*.xcprivacy'])
add_project_files(root_group: test_group, patterns: ['CamperReadyTests/Support/*.plist'])

shared_config_ref = source_group['Config']['Shared.xcconfig']
app_debug_config_ref = source_group['Config']['App-Debug.xcconfig']
app_release_config_ref = source_group['Config']['App-Release.xcconfig']
tests_debug_config_ref = source_group['Config']['Tests-Debug.xcconfig']
tests_release_config_ref = source_group['Config']['Tests-Release.xcconfig']

project.build_configuration_list.build_configurations.each do |config|
  config.base_configuration_reference = shared_config_ref
end

apply_base_configurations(target: app_target, debug_ref: app_debug_config_ref, release_ref: app_release_config_ref)
apply_base_configurations(target: test_target, debug_ref: tests_debug_config_ref, release_ref: tests_release_config_ref)

project.root_object.known_regions = %w[en de fr nl Base]
catalog = source_group['Resources'].new_file('CamperReady/Resources/Localizable.xcstrings')
catalog.last_known_file_type = 'text.json.xcstrings'
app_target.resources_build_phase.add_file_reference(catalog)
catalog = source_group['Resources'].new_file('CamperReady/Resources/InfoPlist.xcstrings')
catalog.last_known_file_type = 'text.json.xcstrings'
app_target.resources_build_phase.add_file_reference(catalog)
app_target.resources_build_phase.add_file_reference(source_group['Resources'].new_file('CamperReady/Resources/CamperModels.json'))
app_target.resources_build_phase.add_file_reference(source_group['Resources'].new_file('CamperReady/Resources/VehicleSpecs.json'))
app_target.resources_build_phase.add_file_reference(source_group['Support']['PrivacyInfo.xcprivacy'])
project.save

scheme = Xcodeproj::XCScheme.new
scheme.configure_with_targets(app_target, test_target)
scheme.save_as(PROJECT_PATH, 'CamperReady', true)

scheme_path = File.join(PROJECT_PATH, 'xcshareddata', 'xcschemes', 'CamperReady.xcscheme')
scheme_contents = File.read(scheme_path)

launch_payload = <<~XML
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "#{app_target.uuid}"
            BuildableName = "CamperReady.app"
            BlueprintName = "CamperReady"
            ReferencedContainer = "container:CamperReady.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
      <MacroExpansion>
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "#{app_target.uuid}"
            BuildableName = "CamperReady.app"
            BlueprintName = "CamperReady"
            ReferencedContainer = "container:CamperReady.xcodeproj">
         </BuildableReference>
      </MacroExpansion>
XML

scheme_contents.sub!(
  /(<LaunchAction\b[^>]*>\n)(\s*<\/LaunchAction>)/,
  "\\1#{launch_payload}\\2"
)

File.write(scheme_path, scheme_contents)

puts "Generated #{PROJECT_PATH}"
