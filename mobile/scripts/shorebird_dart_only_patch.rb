# frozen_string_literal: true

# Copied from main before switching to the verified release branch. Run the
# same signed staging command for the preview and the actual patch.
require 'json'
require 'open3'
require 'yaml'

platform = ENV.fetch('SHOREBIRD_PLATFORM')
unless %w[android ios].include?(platform) && ARGV.first(3) == ['shorebird', 'patch', platform] &&
       ARGV.grep(/\A--track(=|\z)/) == ['--track=staging']
  abort 'Expected a Shorebird patch command for the selected platform on staging only.'
end

case ENV.fetch('FLUTTER_VERSION')
when '3.47.9'
  # The legacy CLI rejects asset differences directly.
  exec(*ARGV)
when '3.50.3'
  # Shorebird rebuilds after the dry run. Require the release's upload
  # exclusion as well as checking the preview, including zero-byte changes.
  config = YAML.safe_load(File.read('shorebird.yaml'))
  unless config['assets'] == { 'ignore' => ['**'], 'max_size_bytes' => 0 }
    abort 'The release lacks the Dart-only asset policy. Use a store release.'
  end
else
  abort 'Unsupported patch toolchain.'
end

output, status = Open3.capture2(*ARGV, '--dry-run', '--json')
abort 'Shorebird patch preview failed.' unless status.success?
begin
  result = JSON.parse(output)
rescue JSON::ParserError
  abort 'Invalid Shorebird preview response.'
end
report = result.fetch('data')
version = ARGV.find { |argument| argument.start_with?('--release-version=') }
unless result['status'] == 'success' && report['dry_run'] == true &&
       report['app_id'] == config.fetch('app_id') && report['platform'] == platform &&
       version == "--release-version=#{report.fetch('release_version')}"
  abort 'Shorebird preview did not match the requested release.'
end

# CLI 1.6.159 omits these fields when no changes are present. Reject even
# ignored assets: a Dart fix that depends on a new font needs a store build.
expected = %w[dry_run app_id platform release_id release_version link_percentage]
unless report.key?('release_id') && (report.keys - expected).empty?
  abort 'Unexpected preview fields or asset/native differences. Use a store release.'
end

exec(*ARGV)
