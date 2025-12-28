# frozen_string_literal: true

module Marker
  # Manages application preferences using GSettings
  class Preferences
    SCHEMA_ID = 'com.github.fabiocolacio.marker'
    EDITOR_SCHEMA = "#{SCHEMA_ID}.editor"
    PREVIEW_SCHEMA = "#{SCHEMA_ID}.preview"
    WINDOW_SCHEMA = "#{SCHEMA_ID}.window"

    class << self
      def instance
        @instance ||= new
      end

      # Delegate all methods to instance
      def method_missing(method, *args, &block)
        if instance.respond_to?(method)
          instance.send(method, *args, &block)
        else
          super
        end
      end

      def respond_to_missing?(method, include_private = false)
        instance.respond_to?(method) || super
      end
    end

    def initialize
      @settings = {}
      @defaults = default_settings
    end

    # Editor settings
    def show_line_numbers
      get(:editor, :show_line_numbers)
    end

    def show_line_numbers=(value)
      set(:editor, :show_line_numbers, value)
    end

    def highlight_current_line
      get(:editor, :highlight_current_line)
    end

    def highlight_current_line=(value)
      set(:editor, :highlight_current_line, value)
    end

    def wrap_text
      get(:editor, :wrap_text)
    end

    def wrap_text=(value)
      set(:editor, :wrap_text, value)
    end

    def show_right_margin
      get(:editor, :show_right_margin)
    end

    def show_right_margin=(value)
      set(:editor, :show_right_margin, value)
    end

    def right_margin_position
      get(:editor, :right_margin_position)
    end

    def right_margin_position=(value)
      set(:editor, :right_margin_position, value)
    end

    def replace_tabs
      get(:editor, :replace_tabs)
    end

    def replace_tabs=(value)
      set(:editor, :replace_tabs, value)
    end

    def tab_width
      get(:editor, :tab_width)
    end

    def tab_width=(value)
      set(:editor, :tab_width, value)
    end

    def auto_indent
      get(:editor, :auto_indent)
    end

    def auto_indent=(value)
      set(:editor, :auto_indent, value)
    end

    def spell_check
      get(:editor, :spell_check)
    end

    def spell_check=(value)
      set(:editor, :spell_check, value)
    end

    def spell_check_lang
      get(:editor, :spell_check_lang)
    end

    def spell_check_lang=(value)
      set(:editor, :spell_check_lang, value)
    end

    def syntax_theme
      get(:editor, :syntax_theme)
    end

    def syntax_theme=(value)
      set(:editor, :syntax_theme, value)
    end

    def enable_syntax_theme
      get(:editor, :enable_syntax_theme)
    end

    def enable_syntax_theme=(value)
      set(:editor, :enable_syntax_theme, value)
    end

    # Preview settings
    def css_theme
      get(:preview, :css_theme)
    end

    def css_theme=(value)
      set(:preview, :css_theme, value)
    end

    def css_toggle
      get(:preview, :css_toggle)
    end

    def css_toggle=(value)
      set(:preview, :css_toggle, value)
    end

    def highlight_theme
      get(:preview, :highlight_theme)
    end

    def highlight_theme=(value)
      set(:preview, :highlight_theme, value)
    end

    def highlight_toggle
      get(:preview, :highlight_toggle)
    end

    def highlight_toggle=(value)
      set(:preview, :highlight_toggle, value)
    end

    def math_toggle
      get(:preview, :math_toggle)
    end

    def math_toggle=(value)
      set(:preview, :math_toggle, value)
    end

    def math_backend
      get(:preview, :math_backend)
    end

    def math_backend=(value)
      set(:preview, :math_backend, value)
    end

    def mermaid_toggle
      get(:preview, :mermaid_toggle)
    end

    def mermaid_toggle=(value)
      set(:preview, :mermaid_toggle, value)
    end

    def preview_zoom_level
      get(:preview, :preview_zoom_level)
    end

    def preview_zoom_level=(value)
      set(:preview, :preview_zoom_level, value)
    end

    # Window settings
    def view_mode
      get(:window, :view_mode)
    end

    def view_mode=(value)
      set(:window, :view_mode, value)
    end

    def use_dark_theme
      get(:window, :use_dark_theme)
    end

    def use_dark_theme=(value)
      set(:window, :use_dark_theme, value)
    end

    def window_width
      get(:window, :window_width)
    end

    def window_width=(value)
      set(:window, :window_width, value)
    end

    def window_height
      get(:window, :window_height)
    end

    def window_height=(value)
      set(:window, :window_height, value)
    end

    def show_sidebar
      get(:window, :show_sidebar)
    end

    def show_sidebar=(value)
      set(:window, :show_sidebar, value)
    end

    def editor_pane_width
      get(:window, :editor_pane_width)
    end

    def editor_pane_width=(value)
      set(:window, :editor_pane_width, value)
    end

    def save
      # Save settings to file
      config_file = File.join(config_dir, 'settings.yml')
      FileUtils.mkdir_p(config_dir)
      File.write(config_file, YAML.dump(@settings))
    end

    def load
      config_file = File.join(config_dir, 'settings.yml')
      if File.exist?(config_file)
        @settings = YAML.safe_load(File.read(config_file), symbolize_names: true) || {}
      end
    rescue StandardError => e
      warn "Failed to load preferences: #{e.message}"
      @settings = {}
    end

    private

    def config_dir
      File.join(ENV['XDG_CONFIG_HOME'] || File.expand_path('~/.config'), 'marker')
    end

    def get(category, key)
      @settings.dig(category, key) || @defaults.dig(category, key)
    end

    def set(category, key, value)
      @settings[category] ||= {}
      @settings[category][key] = value
    end

    def default_settings
      {
        editor: {
          show_line_numbers: true,
          highlight_current_line: true,
          wrap_text: true,
          show_right_margin: false,
          right_margin_position: 80,
          replace_tabs: true,
          tab_width: 4,
          auto_indent: true,
          spell_check: false,
          spell_check_lang: 'en_US',
          syntax_theme: 'classic',
          enable_syntax_theme: true
        },
        preview: {
          css_theme: 'swiss.css',
          css_toggle: true,
          highlight_theme: 'default',
          highlight_toggle: true,
          math_toggle: true,
          math_backend: MathBackend::KATEX,
          mermaid_toggle: true,
          preview_zoom_level: 1.0
        },
        window: {
          view_mode: ViewMode::DUAL_PANE,
          use_dark_theme: false,
          window_width: 900,
          window_height: 600,
          show_sidebar: false,
          editor_pane_width: 450
        }
      }
    end
  end
end
