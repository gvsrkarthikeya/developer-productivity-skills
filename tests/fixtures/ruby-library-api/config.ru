require_relative "lib/library"

config_path = ENV.fetch("LIBRARY_CONFIG", File.join(__dir__, "config", "library.json"))
run Library.app(config: Library::Config.load(config_path))
