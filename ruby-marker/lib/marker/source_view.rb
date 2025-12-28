# frozen_string_literal: true

module Marker
  # GtkSourceView-based text editor for markdown
  class SourceView < GtkSource::View
    def initialize
      super()

      @buffer = GtkSource::Buffer.new(nil)
      self.buffer = @buffer

      setup_language
      apply_preferences
    end

    def buffer
      @buffer
    end

    def apply_preferences
      prefs = Preferences.instance

      # Basic editor settings
      self.show_line_numbers = prefs.show_line_numbers
      self.highlight_current_line = prefs.highlight_current_line
      self.tab_width = prefs.tab_width
      self.insert_spaces_instead_of_tabs = prefs.replace_tabs
      self.auto_indent = prefs.auto_indent
      self.show_right_margin = prefs.show_right_margin
      self.right_margin_position = prefs.right_margin_position

      # Text wrapping
      self.wrap_mode = prefs.wrap_text ? Gtk::WrapMode::WORD_CHAR : Gtk::WrapMode::NONE

      # Apply syntax theme
      if prefs.enable_syntax_theme
        style_manager = GtkSource::StyleSchemeManager.default
        scheme = style_manager.get_scheme(prefs.syntax_theme)
        @buffer.style_scheme = scheme if scheme
      end

      # Monospace font
      add_css_class('monospace')
    end

    private

    def setup_language
      # Set markdown language for syntax highlighting
      lang_manager = GtkSource::LanguageManager.default
      markdown_lang = lang_manager.get_language('markdown')
      @buffer.language = markdown_lang if markdown_lang
    end
  end
end
