# frozen_string_literal: true

module Marker
  # Editor component combining source view and preview
  class Editor < Gtk::Box
    type_register

    signal_new('title-changed', GLib::Signal::RUN_FIRST, nil, nil)
    signal_new('modified-changed', GLib::Signal::RUN_FIRST, nil, nil)

    attr_reader :file, :source_view, :preview

    def initialize
      super(orientation: :vertical, spacing: 0)

      @file = nil
      @file_monitor = nil
      @view_mode = Preferences.instance.view_mode
      @preview_timeout = nil
      @dual_window = nil

      setup_ui
      setup_search_bar
      apply_preferences
    end

    def title
      if @file
        File.basename(@file.path)
      else
        'Untitled'
      end
    end

    def raw_title
      title.sub(/\.(md|markdown|mkd)$/i, '')
    end

    def subtitle
      @file ? File.dirname(@file.path) : ''
    end

    def view_mode
      @view_mode
    end

    def view_mode=(mode)
      return if @view_mode == mode

      old_mode = @view_mode
      @view_mode = mode

      # Close dual window if switching away from it
      if old_mode == ViewMode::DUAL_WINDOW && @dual_window
        @dual_window.close
        @dual_window = nil
      end

      update_view_mode
      refresh_preview if @view_mode != ViewMode::EDITOR_ONLY
    end

    def open_file(file_or_path)
      @file = file_or_path.is_a?(String) ? Gio::File.new_for_path(file_or_path) : file_or_path

      begin
        content = File.read(@file.path)
        @source_view.buffer.text = content
        @source_view.buffer.modified = false

        setup_file_monitor

        signal_emit('title-changed')
        refresh_preview
      rescue StandardError => e
        warn "Failed to open file: #{e.message}"
      end
    end

    def save_file
      if @file
        do_save_file(@file)
      else
        # Need to prompt for filename
        parent = ancestor(Gtk::Window)
        dialog = Gtk::FileDialog.new
        dialog.title = 'Save File'
        dialog.initial_name = 'Untitled.md'

        dialog.save(parent, nil) do |_dialog, result|
          begin
            file = dialog.save_finish(result)
            do_save_file(file)
          rescue GLib::Error => e
            warn "Save cancelled: #{e.message}" unless e.code == Gio::IOErrorEnum::CANCELLED
          end
        end
      end
    end

    def save_file_as(file)
      do_save_file(file)
    end

    def unsaved_changes?
      @source_view.buffer.modified?
    end

    def pane_width
      @paned.position
    end

    def refresh_preview
      return if @view_mode == ViewMode::EDITOR_ONLY

      markdown = @source_view.buffer.text
      base_uri = @file ? "file://#{File.dirname(@file.path)}/" : nil
      cursor_pos = @source_view.buffer.cursor_position

      @preview.render_markdown(markdown, base_uri, cursor_pos)

      if @dual_window
        @dual_window.preview.render_markdown(markdown, base_uri, cursor_pos)
      end
    end

    def toggle_search_bar
      @search_bar.search_mode_enabled = !@search_bar.search_mode_enabled?
      @search_entry.grab_focus if @search_bar.search_mode_enabled?
    end

    def search_bar
      @search_bar
    end

    def apply_preferences
      @source_view.apply_preferences
      @preview.apply_preferences
    end

    def closing
      @file_monitor&.cancel
      @dual_window&.close
    end

    private

    def setup_ui
      # Create paned for editor/preview split
      @paned = Gtk::Paned.new(:horizontal)
      @paned.vexpand = true
      @paned.hexpand = true
      @paned.wide_handle = true
      @paned.position = Preferences.instance.editor_pane_width

      # Source view with scrolled window
      source_scroll = Gtk::ScrolledWindow.new
      source_scroll.hexpand = true
      source_scroll.vexpand = true

      @source_view = SourceView.new
      source_scroll.child = @source_view

      # Connect to text changes for live preview
      @source_view.buffer.signal_connect('changed') do
        on_text_changed
      end

      @source_view.buffer.signal_connect('modified-changed') do
        signal_emit('modified-changed')
      end

      @paned.start_child = source_scroll
      @paned.resize_start_child = true
      @paned.shrink_start_child = false

      # Preview
      preview_scroll = Gtk::ScrolledWindow.new
      preview_scroll.hexpand = true
      preview_scroll.vexpand = true

      @preview = Preview.new
      preview_scroll.child = @preview

      @paned.end_child = preview_scroll
      @paned.resize_end_child = true
      @paned.shrink_end_child = false

      append(@paned)

      update_view_mode
    end

    def setup_search_bar
      @search_bar = Gtk::SearchBar.new
      @search_bar.show_close_button = true

      search_box = Gtk::Box.new(:horizontal, 6)

      @search_entry = Gtk::SearchEntry.new
      @search_entry.hexpand = true
      @search_entry.placeholder_text = 'Search...'
      search_box.append(@search_entry)

      @replace_entry = Gtk::Entry.new
      @replace_entry.placeholder_text = 'Replace...'
      search_box.append(@replace_entry)

      # Search buttons
      prev_btn = Gtk::Button.new_from_icon_name('go-up-symbolic')
      prev_btn.tooltip_text = 'Previous'
      prev_btn.signal_connect('clicked') { search_previous }
      search_box.append(prev_btn)

      next_btn = Gtk::Button.new_from_icon_name('go-down-symbolic')
      next_btn.tooltip_text = 'Next'
      next_btn.signal_connect('clicked') { search_next }
      search_box.append(next_btn)

      replace_btn = Gtk::Button.new(label: 'Replace')
      replace_btn.signal_connect('clicked') { replace_current }
      search_box.append(replace_btn)

      replace_all_btn = Gtk::Button.new(label: 'All')
      replace_all_btn.signal_connect('clicked') { replace_all }
      search_box.append(replace_all_btn)

      @search_bar.child = search_box
      @search_bar.connect_entry(@search_entry)

      # Search on entry change
      @search_entry.signal_connect('search-changed') { perform_search }
      @search_entry.signal_connect('activate') { search_next }

      prepend(@search_bar)

      # Setup search context
      @search_settings = GtkSource::SearchSettings.new
      @search_settings.wrap_around = true

      @search_context = GtkSource::SearchContext.new(@source_view.buffer, @search_settings)
    end

    def update_view_mode
      case @view_mode
      when ViewMode::EDITOR_ONLY
        @paned.start_child.visible = true
        @paned.end_child.visible = false
      when ViewMode::PREVIEW_ONLY
        @paned.start_child.visible = false
        @paned.end_child.visible = true
      when ViewMode::DUAL_PANE
        @paned.start_child.visible = true
        @paned.end_child.visible = true
      when ViewMode::DUAL_WINDOW
        @paned.start_child.visible = true
        @paned.end_child.visible = false
        open_dual_window
      end
    end

    def open_dual_window
      return if @dual_window

      @dual_window = Gtk::Window.new
      @dual_window.title = "Preview - #{title}"
      @dual_window.default_width = 600
      @dual_window.default_height = 600

      preview_scroll = Gtk::ScrolledWindow.new
      preview_scroll.child = Preview.new
      @dual_window.child = preview_scroll

      @dual_window.signal_connect('close-request') do
        @dual_window = nil
        @view_mode = ViewMode::DUAL_PANE
        update_view_mode
        false
      end

      @dual_window.present
      refresh_preview
    end

    def on_text_changed
      # Debounce preview updates
      if @preview_timeout
        GLib::Source.remove(@preview_timeout)
      end

      @preview_timeout = GLib::Timeout.add(300) do
        refresh_preview
        @preview_timeout = nil
        GLib::SOURCE_REMOVE
      end
    end

    def do_save_file(file)
      begin
        content = @source_view.buffer.text
        File.write(file.path, content)

        @file = file
        @source_view.buffer.modified = false

        setup_file_monitor
        signal_emit('title-changed')
      rescue StandardError => e
        warn "Failed to save file: #{e.message}"
      end
    end

    def setup_file_monitor
      @file_monitor&.cancel

      return unless @file

      @file_monitor = @file.monitor_file(Gio::FileMonitorFlags::NONE, nil)
      @file_monitor.signal_connect('changed') do |_monitor, file, _other, event|
        if event == Gio::FileMonitorEvent::CHANGED
          # File was changed externally
          reload_file
        end
      end
    end

    def reload_file
      return unless @file

      GLib::Idle.add do
        content = File.read(@file.path)
        cursor_pos = @source_view.buffer.cursor_position

        @source_view.buffer.text = content
        @source_view.buffer.modified = false

        # Restore cursor position
        iter = @source_view.buffer.get_iter_at_offset([cursor_pos, content.length].min)
        @source_view.buffer.place_cursor(iter)

        refresh_preview
        GLib::SOURCE_REMOVE
      end
    end

    def perform_search
      @search_settings.search_text = @search_entry.text
    end

    def search_next
      iter = @source_view.buffer.get_iter_at_mark(@source_view.buffer.insert)
      @search_context.forward_async(iter, nil) do |_context, result|
        begin
          found, start_iter, end_iter, _wrapped = @search_context.forward_finish(result)
          if found
            @source_view.buffer.select_range(start_iter, end_iter)
            @source_view.scroll_to_iter(start_iter, 0.1, false, 0, 0)
          end
        rescue GLib::Error
          # Not found
        end
      end
    end

    def search_previous
      iter = @source_view.buffer.get_iter_at_mark(@source_view.buffer.insert)
      @search_context.backward_async(iter, nil) do |_context, result|
        begin
          found, start_iter, end_iter, _wrapped = @search_context.backward_finish(result)
          if found
            @source_view.buffer.select_range(start_iter, end_iter)
            @source_view.scroll_to_iter(start_iter, 0.1, false, 0, 0)
          end
        rescue GLib::Error
          # Not found
        end
      end
    end

    def replace_current
      return unless @source_view.buffer.has_selection?

      start_iter, end_iter = @source_view.buffer.selection_bounds
      @search_context.replace(start_iter, end_iter, @replace_entry.text, -1)
      search_next
    end

    def replace_all
      @search_context.replace_all(@replace_entry.text, -1)
    end
  end
end
