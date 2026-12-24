#!/usr/bin/env ruby
# Read-only inventory for local IPA retention. Never change Apple release state.
require 'json'
require 'time'
require 'dotenv'
require 'spaceship'

root = File.expand_path('..', __dir__)
started_at = Time.now.utc.iso8601
Dotenv.load(File.join(root, 'fastlane/.env'))
Spaceship::ConnectAPI.token = Spaceship::ConnectAPI::Token.create(
  key_id: ENV.fetch('APP_STORE_CONNECT_KEY_ID'),
  issuer_id: ENV.fetch('APP_STORE_CONNECT_ISSUER_ID'),
  filepath: File.expand_path(ENV.fetch('APP_STORE_CONNECT_KEY_FILE'), root)
)
app = Spaceship::ConnectAPI::App.find('com.flixie.flixieApp')
raise 'Unexpected Apple app' unless app && app.id.to_s == '6779375028'

# No limit: Spaceship fetches every page. Include all store versions, including
# historical, live, submitted, rejected, and not-yet-submitted versions.
versions = app.get_app_store_versions.map do |version|
  build = version.get_build
  {version: version.version_string, build: build&.version,
   state: version.app_store_state, platform: version.platform}
end
builds = app.get_builds(includes: Spaceship::ConnectAPI::Build::ESSENTIAL_INCLUDES).map do |build|
  {version: build.app_version, build: build.version.to_s, platform: build.platform,
   state: build.processing_state, uploaded_at: build.uploaded_date}
end
raise 'Apple returned an empty inventory' if versions.empty? || builds.empty?

puts JSON.generate({app_id: app.id.to_s, bundle_id: app.bundle_id,
                    checked_at: started_at, complete: true,
                    versions: versions, builds: builds})
