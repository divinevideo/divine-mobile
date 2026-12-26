#!/usr/bin/env bash
# Fails when the two tracked iOS Package.resolved files pin different Swift
# packages (#12350).
#
# Flutter resolves Runner.xcodeproj first, then Xcode resolves and builds
# Runner.xcworkspace, each from its own file. Local and CI builds compile the
# workspace versions. Codemagic deletes the workspace file, and Xcode recreates
# it from the project's versions, so store builds compile those. When the files
# differ, the store app has versions that local and CI builds never compile.
set -euo pipefail

PROJECT_RESOLVED="${1:-ios/Runner.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved}"
WORKSPACE_RESOLVED="${2:-ios/Runner.xcworkspace/xcshareddata/swiftpm/Package.resolved}"

for file in "$PROJECT_RESOLVED" "$WORKSPACE_RESOLVED"; do
  if [ ! -f "$file" ]; then
    echo "ERROR: missing $file."
    exit 1
  fi
done

ruby - "$PROJECT_RESOLVED" "$WORKSPACE_RESOLVED" <<'RUBY'
require 'json'

# Only the pins are compared: Xcode may order them differently, and the file
# format and originHash can differ between the two without changing a version.
def pins(path)
  pins = JSON.parse(File.read(path)).fetch('pins')
  raise KeyError, 'no pins' if pins.empty?

  pins.to_h { |pin| [pin.fetch('identity'), [pin.fetch('location'), pin.fetch('state')]] }
rescue JSON::ParserError, KeyError, TypeError, NoMethodError => e
  puts "ERROR: cannot read the pins in #{path}: #{e.message.lines.first&.strip}"
  exit 1
end

def describe(pin, with_location)
  return 'not pinned' if pin.nil?

  location, state = pin
  label = "#{state['version'] || state['branch'] || 'revision'} (#{state['revision']})"
  with_location ? "#{label} from #{location}" : label
end

project_path, workspace_path = ARGV
project = pins(project_path)
workspace = pins(workspace_path)
different = (project.keys | workspace.keys).sort.reject { |id| project[id] == workspace[id] }

if different.any?
  puts 'ERROR: the two iOS Package.resolved files pin different Swift packages.'
  different.each do |id|
    moved = project[id] && workspace[id] && project[id].first != workspace[id].first
    puts "  - #{id}: project #{describe(project[id], moved)}, workspace #{describe(workspace[id], moved)}"
  end
  puts 'Store builds use the project versions; local and CI builds use the workspace ones.'
  puts 'To keep what the store app has, run from mobile/:'
  puts "  cp #{project_path} #{workspace_path}"
  puts 'To change a version, commit the same pins in both files.'
  exit 1
end

puts "Both iOS Package.resolved files pin the same #{project.size} Swift packages."
RUBY
