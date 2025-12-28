# frozen_string_literal: true

module Marker
  # Preferences dialog window
  class PreferencesDialog < Adw::PreferencesWindow
    def initialize(parent)
      super()

      self.title = 'Preferences'
      self.transient_for = parent
      self.modal = true

      @prefs = Preferences.instance

      add_editor_page
      add_preview_page
      add_window_page
    end

    private

    def add_editor_page
      page = Adw::PreferencesPage.new
      page.title = 'Editor'
      page.icon_name = 'text-editor-symbolic'

      # Display group
      display_group = Adw::PreferencesGroup.new
      display_group.title = 'Display'

      add_switch_row(display_group, 'Show Line Numbers', @prefs.show_line_numbers) do |value|
        @prefs.show_line_numbers = value
      end

      add_switch_row(display_group, 'Highlight Current Line', @prefs.highlight_current_line) do |value|
        @prefs.highlight_current_line = value
      end

      add_switch_row(display_group, 'Show Right Margin', @prefs.show_right_margin) do |value|
        @prefs.show_right_margin = value
      end

      add_spin_row(display_group, 'Right Margin Position', @prefs.right_margin_position, 40, 200) do |value|
        @prefs.right_margin_position = value
      end

      add_switch_row(display_group, 'Wrap Text', @prefs.wrap_text) do |value|
        @prefs.wrap_text = value
      end

      page.add(display_group)

      # Editing group
      editing_group = Adw::PreferencesGroup.new
      editing_group.title = 'Editing'

      add_switch_row(editing_group, 'Auto Indent', @prefs.auto_indent) do |value|
        @prefs.auto_indent = value
      end

      add_switch_row(editing_group, 'Use Spaces Instead of Tabs', @prefs.replace_tabs) do |value|
        @prefs.replace_tabs = value
      end

      add_spin_row(editing_group, 'Tab Width', @prefs.tab_width, 1, 12) do |value|
        @prefs.tab_width = value
      end

      page.add(editing_group)

      # Spell check group
      spell_group = Adw::PreferencesGroup.new
      spell_group.title = 'Spell Check'

      add_switch_row(spell_group, 'Enable Spell Check', @prefs.spell_check) do |value|
        @prefs.spell_check = value
      end

      add_entry_row(spell_group, 'Spell Check Language', @prefs.spell_check_lang) do |value|
        @prefs.spell_check_lang = value
      end

      page.add(spell_group)

      # Theme group
      theme_group = Adw::PreferencesGroup.new
      theme_group.title = 'Syntax Theme'

      add_switch_row(theme_group, 'Enable Syntax Theme', @prefs.enable_syntax_theme) do |value|
        @prefs.enable_syntax_theme = value
      end

      themes = get_available_syntax_themes
      add_combo_row(theme_group, 'Syntax Theme', themes, @prefs.syntax_theme) do |value|
        @prefs.syntax_theme = value
      end

      page.add(theme_group)

      add(page)
    end

    def add_preview_page
      page = Adw::PreferencesPage.new
      page.title = 'Preview'
      page.icon_name = 'emblem-documents-symbolic'

      # CSS group
      css_group = Adw::PreferencesGroup.new
      css_group.title = 'Styling'

      add_switch_row(css_group, 'Use Custom CSS', @prefs.css_toggle) do |value|
        @prefs.css_toggle = value
      end

      css_themes = get_available_css_themes
      add_combo_row(css_group, 'CSS Theme', css_themes, @prefs.css_theme) do |value|
        @prefs.css_theme = value
      end

      page.add(css_group)

      # Code highlighting group
      highlight_group = Adw::PreferencesGroup.new
      highlight_group.title = 'Code Highlighting'

      add_switch_row(highlight_group, 'Enable Syntax Highlighting', @prefs.highlight_toggle) do |value|
        @prefs.highlight_toggle = value
      end

      highlight_themes = %w[default github monokai solarized-dark solarized-light nord dracula]
      add_combo_row(highlight_group, 'Highlight Theme', highlight_themes, @prefs.highlight_theme) do |value|
        @prefs.highlight_theme = value
      end

      page.add(highlight_group)

      # Math group
      math_group = Adw::PreferencesGroup.new
      math_group.title = 'Math Rendering'

      add_switch_row(math_group, 'Enable Math Rendering', @prefs.math_toggle) do |value|
        @prefs.math_toggle = value
      end

      math_backends = %w[KaTeX MathJax]
      current_backend = @prefs.math_backend == MathBackend::KATEX ? 'KaTeX' : 'MathJax'
      add_combo_row(math_group, 'Math Backend', math_backends, current_backend) do |value|
        @prefs.math_backend = value == 'KaTeX' ? MathBackend::KATEX : MathBackend::MATHJAX
      end

      page.add(math_group)

      # Diagrams group
      diagrams_group = Adw::PreferencesGroup.new
      diagrams_group.title = 'Diagrams'

      add_switch_row(diagrams_group, 'Enable Mermaid Diagrams', @prefs.mermaid_toggle) do |value|
        @prefs.mermaid_toggle = value
      end

      page.add(diagrams_group)

      add(page)
    end

    def add_window_page
      page = Adw::PreferencesPage.new
      page.title = 'Window'
      page.icon_name = 'preferences-system-windows-symbolic'

      # Appearance group
      appearance_group = Adw::PreferencesGroup.new
      appearance_group.title = 'Appearance'

      add_switch_row(appearance_group, 'Use Dark Theme', @prefs.use_dark_theme) do |value|
        @prefs.use_dark_theme = value
        style_manager = Adw::StyleManager.default
        if value
          style_manager.color_scheme = Adw::ColorScheme::FORCE_DARK
        else
          style_manager.color_scheme = Adw::ColorScheme::DEFAULT
        end
      end

      page.add(appearance_group)

      # View group
      view_group = Adw::PreferencesGroup.new
      view_group.title = 'Default View'

      view_modes = ['Editor Only', 'Preview Only', 'Dual Pane', 'Dual Window']
      current_mode = view_modes[@prefs.view_mode]
      add_combo_row(view_group, 'Default View Mode', view_modes, current_mode) do |value|
        @prefs.view_mode = view_modes.index(value)
      end

      add_switch_row(view_group, 'Show Sidebar', @prefs.show_sidebar) do |value|
        @prefs.show_sidebar = value
      end

      page.add(view_group)

      add(page)
    end

    def add_switch_row(group, title, initial_value, &block)
      row = Adw::SwitchRow.new
      row.title = title
      row.active = initial_value

      row.signal_connect('notify::active') do
        block.call(row.active?)
      end

      group.add(row)
      row
    end

    def add_spin_row(group, title, initial_value, min, max, &block)
      row = Adw::SpinRow.new_with_range(min, max, 1)
      row.title = title
      row.value = initial_value

      row.signal_connect('notify::value') do
        block.call(row.value.to_i)
      end

      group.add(row)
      row
    end

    def add_entry_row(group, title, initial_value, &block)
      row = Adw::EntryRow.new
      row.title = title
      row.text = initial_value || ''

      row.signal_connect('notify::text') do
        block.call(row.text)
      end

      group.add(row)
      row
    end

    def add_combo_row(group, title, options, initial_value, &block)
      row = Adw::ComboRow.new
      row.title = title

      # Create string list model
      model = Gtk::StringList.new(options)
      row.model = model

      # Set initial selection
      initial_index = options.index(initial_value) || 0
      row.selected = initial_index

      row.signal_connect('notify::selected') do
        block.call(options[row.selected])
      end

      group.add(row)
      row
    end

    def get_available_syntax_themes
      manager = GtkSource::StyleSchemeManager.default
      manager.scheme_ids.to_a
    end

    def get_available_css_themes
      css_dir = Marker.styles_dir
      return ['swiss.css'] unless Dir.exist?(css_dir)

      Dir.glob(File.join(css_dir, '*.css')).map { |f| File.basename(f) }.sort
    end
  end
end
