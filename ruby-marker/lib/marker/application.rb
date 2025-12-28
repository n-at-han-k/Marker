# frozen_string_literal: true

module Marker
  # Main GTK4 Application class
  class Application < Adw::Application
    class << self
      def instance
        @instance
      end

      def run(argv = ARGV)
        app = new
        @instance = app
        app.run(argv)
      end
    end

    def initialize
      super(
        application_id: APP_ID,
        flags: Gio::ApplicationFlags::HANDLES_OPEN
      )

      @windows = []
      @options = parse_options

      signal_connect('activate') { on_activate }
      signal_connect('open') { |_, files, _hint| on_open(files) }
      signal_connect('shutdown') { on_shutdown }

      setup_actions
    end

    def on_activate
      load_preferences
      create_new_window
    end

    def on_open(files)
      load_preferences

      if @options[:output]
        # Export mode
        export_file(files.first, @options[:output])
        quit
        return
      end

      files.each do |file|
        open_file(file)
      end
    end

    def on_shutdown
      Preferences.instance.save
    end

    def create_new_window
      window = Window.new(self)
      @windows << window
      window.present

      apply_view_mode_option(window)
      window
    end

    def create_new_window_from_file(file)
      window = Window.new(self)
      @windows << window
      window.open_file(file)
      window.present

      apply_view_mode_option(window)
      window
    end

    def open_file(file)
      if @windows.any?
        @windows.last.new_editor_from_file(file)
      else
        create_new_window_from_file(file)
      end
    end

    def quit_app
      @windows.each(&:try_close)
    end

    private

    def parse_options
      options = {}

      OptionParser.new do |opts|
        opts.banner = "Usage: marker [options] [file...]"

        opts.on('-e', '--editor', 'Open in editor-only mode') do
          options[:view_mode] = ViewMode::EDITOR_ONLY
        end

        opts.on('-p', '--preview', 'Open in preview-only mode') do
          options[:view_mode] = ViewMode::PREVIEW_ONLY
        end

        opts.on('-d', '--dual-pane', 'Open in dual-pane mode') do
          options[:view_mode] = ViewMode::DUAL_PANE
        end

        opts.on('-w', '--dual-window', 'Open in dual-window mode') do
          options[:view_mode] = ViewMode::DUAL_WINDOW
        end

        opts.on('-o', '--output FILE', 'Export markdown to FILE') do |file|
          options[:output] = file
        end

        opts.on('-v', '--version', 'Show version') do
          puts "Marker #{VERSION}"
          exit
        end

        opts.on('-h', '--help', 'Show this help') do
          puts opts
          exit
        end
      end.parse!(ARGV)

      options
    rescue OptionParser::InvalidOption => e
      warn e.message
      {}
    end

    def load_preferences
      Preferences.instance.load

      # Apply dark theme preference
      style_manager = Adw::StyleManager.default
      if Preferences.instance.use_dark_theme
        style_manager.color_scheme = Adw::ColorScheme::FORCE_DARK
      else
        style_manager.color_scheme = Adw::ColorScheme::DEFAULT
      end
    end

    def setup_actions
      # New window action
      new_action = Gio::SimpleAction.new('new', nil)
      new_action.signal_connect('activate') { create_new_window }
      add_action(new_action)

      # Preferences action
      prefs_action = Gio::SimpleAction.new('preferences', nil)
      prefs_action.signal_connect('activate') { show_preferences }
      add_action(prefs_action)

      # About action
      about_action = Gio::SimpleAction.new('about', nil)
      about_action.signal_connect('activate') { show_about }
      add_action(about_action)

      # Quit action
      quit_action = Gio::SimpleAction.new('quit', nil)
      quit_action.signal_connect('activate') { quit_app }
      add_action(quit_action)

      # Set keyboard shortcuts
      set_accels_for_action('app.quit', ['<Control>q'])
      set_accels_for_action('app.new', ['<Control>n'])
      set_accels_for_action('app.preferences', ['<Control>comma'])
    end

    def show_preferences
      dialog = PreferencesDialog.new(active_window)
      dialog.present
    end

    def show_about
      about = Adw::AboutWindow.new
      about.transient_for = active_window
      about.modal = true

      about.application_name = APP_NAME
      about.application_icon = APP_ID
      about.version = VERSION
      about.comments = 'A markdown editor for GNOME'
      about.website = 'https://github.com/fabiocolacio/Marker'
      about.issue_url = 'https://github.com/fabiocolacio/Marker/issues'
      about.license_type = Gtk::License::GPL_3_0
      about.developers = ['Fabio Colacio', 'Martino Ferrari']
      about.artists = ['Fabio Colacio']
      about.copyright = 'Copyright 2017-2024 Fabio Colacio'

      about.present
    end

    def apply_view_mode_option(window)
      return unless @options[:view_mode]

      editor = window.active_editor
      editor&.view_mode = @options[:view_mode]
    end

    def export_file(file, output)
      content = File.read(file.path)
      renderer = MarkdownRenderer.new
      html = renderer.render(content)

      # Determine format from extension
      ext = File.extname(output).downcase
      case ext
      when '.html'
        File.write(output, html)
      when '.pdf'
        # Would need additional library for PDF export
        warn "PDF export not yet implemented in Ruby version"
      else
        File.write(output, html)
      end
    end
  end
end
