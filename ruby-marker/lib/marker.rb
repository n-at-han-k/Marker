# frozen_string_literal: true

# Marker - A GTK4 Markdown Editor for GNOME
# Copyright (C) 2017-2018 Fabio Colacio
# Ruby GTK4 conversion 2024

require 'yaml'
require 'fileutils'
require 'optparse'

# Try to load GTK bindings
begin
  require 'gi'

  # Set version requirements before loading
  GI.require_version('Gtk', '4.0')
  GI.require_version('Adw', '1')
  GI.require_version('GtkSource', '5')
  GI.require_version('WebKit', '6.0')

  require 'gtk4'
  require 'adw'
  require 'gtksourceview5'
  require 'webkit2-gtk'
rescue LoadError => e
  # Try alternative loading methods
  begin
    require 'gir_ffi-gtk4'
    require 'gir_ffi'

    GirFFI.setup :Gtk, '4.0'
    GirFFI.setup :Adw, '1'
    GirFFI.setup :GtkSource, '5'
    GirFFI.setup :WebKit, '6.0'
  rescue LoadError
    warn "Error loading GTK4 bindings: #{e.message}"
    warn ''
    warn 'Please install the required gems:'
    warn '  gem install gtk4'
    warn ''
    warn 'And ensure GTK4 development libraries are installed:'
    warn '  Fedora: dnf install gtk4-devel libadwaita-devel gtksourceview5-devel webkitgtk6.0-devel'
    warn '  Ubuntu: apt install libgtk-4-dev libadwaita-1-dev libgtksourceview-5-dev libwebkitgtk-6.0-dev'
    warn '  Arch: pacman -S gtk4 libadwaita gtksourceview5 webkitgtk-6.0'
    exit 1
  end
end

# Load marker components
require_relative 'marker/version'
require_relative 'marker/preferences'
require_relative 'marker/markdown_renderer'
require_relative 'marker/source_view'
require_relative 'marker/preview'
require_relative 'marker/editor'
require_relative 'marker/window'
require_relative 'marker/preferences_dialog'
require_relative 'marker/application'

module Marker
  APP_ID = 'com.github.fabiocolacio.marker'
  APP_NAME = 'Marker'

  # View modes for the editor
  module ViewMode
    EDITOR_ONLY = 0
    PREVIEW_ONLY = 1
    DUAL_PANE = 2
    DUAL_WINDOW = 3
  end

  # Math rendering backends
  module MathBackend
    KATEX = 0
    MATHJAX = 1
  end

  class << self
    def data_dir
      @data_dir ||= find_data_dir
    end

    def styles_dir
      File.join(data_dir, 'styles')
    end

    def scripts_dir
      File.join(data_dir, 'scripts')
    end

    private

    def find_data_dir
      # Check possible locations
      locations = [
        File.expand_path('../data', __dir__),                    # Development
        File.expand_path('../../share/marker', __dir__),         # Installed (relative)
        '/usr/local/share/marker',                               # Installed (local)
        '/usr/share/marker',                                     # Installed (system)
        File.join(ENV['XDG_DATA_HOME'] || '~/.local/share', 'marker') # User install
      ]

      locations.find { |loc| Dir.exist?(loc) } || locations.first
    end
  end
end
