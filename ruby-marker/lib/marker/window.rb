# frozen_string_literal: true

module Marker
  # Main application window
  class Window < Adw::ApplicationWindow
    def initialize(app)
      super(application: app)

      @editors = []
      @current_editor = nil

      setup_window
      setup_header_bar
      setup_content
      setup_actions
      setup_signals

      # Create initial editor
      new_editor
    end

    def active_editor
      @current_editor
    end

    def open_file(file_or_path)
      file = file_or_path.is_a?(String) ? Gio::File.new_for_path(file_or_path) : file_or_path

      # Check if file is already open
      existing = @editors.find { |e| e.file&.path == file.path }
      if existing
        switch_to_editor(existing)
        return
      end

      # Create new editor for the file
      new_editor_from_file(file)
    end

    def new_editor
      editor = Editor.new
      add_editor(editor)
      editor
    end

    def new_editor_from_file(file)
      editor = Editor.new
      editor.open_file(file)
      add_editor(editor)
      editor
    end

    def save_active_file
      @current_editor&.save_file
    end

    def save_active_file_as
      dialog = Gtk::FileDialog.new
      dialog.title = 'Save As'
      dialog.initial_name = @current_editor&.title || 'Untitled.md'

      dialog.save(self, nil) do |_dialog, result|
        begin
          file = dialog.save_finish(result)
          @current_editor&.save_file_as(file)
          update_title
        rescue GLib::Error => e
          warn "Save cancelled or failed: #{e.message}" unless e.code == Gio::IOErrorEnum::CANCELLED
        end
      end
    end

    def close_current_document
      return if @editors.empty?
      return unless @current_editor

      if @current_editor.unsaved_changes?
        show_save_dialog do |response|
          case response
          when :save
            @current_editor.save_file
            remove_editor(@current_editor)
          when :discard
            remove_editor(@current_editor)
          end
          # :cancel does nothing
        end
      else
        remove_editor(@current_editor)
      end
    end

    def try_close
      unsaved = @editors.select(&:unsaved_changes?)

      if unsaved.empty?
        close
        return true
      end

      # Show dialog for unsaved changes
      dialog = Adw::AlertDialog.new(
        'Save Changes?',
        "You have #{unsaved.length} document(s) with unsaved changes."
      )
      dialog.add_response('cancel', 'Cancel')
      dialog.add_response('discard', 'Discard')
      dialog.add_response('save', 'Save All')
      dialog.default_response = 'save'
      dialog.close_response = 'cancel'
      dialog.set_response_appearance('discard', Adw::ResponseAppearance::DESTRUCTIVE)
      dialog.set_response_appearance('save', Adw::ResponseAppearance::SUGGESTED)

      dialog.signal_connect('response') do |_d, response|
        case response
        when 'save'
          unsaved.each(&:save_file)
          close
        when 'discard'
          close
        end
        # 'cancel' does nothing
      end

      dialog.present(self)
      false
    end

    def toggle_sidebar
      @sidebar_visible = !@sidebar_visible
      @sidebar_flap.reveal_flap = @sidebar_visible
    end

    def show_sidebar
      @sidebar_visible = true
      @sidebar_flap.reveal_flap = true
    end

    def hide_sidebar
      @sidebar_visible = false
      @sidebar_flap.reveal_flap = false
    end

    def search
      @current_editor&.toggle_search_bar
    end

    def toggle_fullscreen
      if @fullscreen
        unfullscreen
        @fullscreen = false
      else
        fullscreen
        @fullscreen = true
      end
    end

    def refresh_preview
      @current_editor&.refresh_preview
    end

    private

    def setup_window
      self.title = APP_NAME
      self.default_width = Preferences.instance.window_width
      self.default_height = Preferences.instance.window_height
      @fullscreen = false
      @sidebar_visible = Preferences.instance.show_sidebar
    end

    def setup_header_bar
      @header_bar = Adw::HeaderBar.new

      # Open button
      open_btn = Gtk::Button.new_from_icon_name('document-open-symbolic')
      open_btn.tooltip_text = 'Open File (Ctrl+O)'
      open_btn.signal_connect('clicked') { open_file_dialog }
      @header_bar.pack_start(open_btn)

      # New document button
      new_btn = Gtk::Button.new_from_icon_name('tab-new-symbolic')
      new_btn.tooltip_text = 'New Document (Ctrl+T)'
      new_btn.signal_connect('clicked') { new_editor }
      @header_bar.pack_start(new_btn)

      # Save button
      save_btn = Gtk::Button.new_from_icon_name('document-save-symbolic')
      save_btn.tooltip_text = 'Save (Ctrl+S)'
      save_btn.signal_connect('clicked') { save_active_file }
      @header_bar.pack_start(save_btn)

      # Menu button
      menu_btn = Gtk::MenuButton.new
      menu_btn.icon_name = 'open-menu-symbolic'
      menu_btn.tooltip_text = 'Main Menu'
      menu_btn.menu_model = create_app_menu
      @header_bar.pack_end(menu_btn)

      # View mode button
      @view_mode_btn = Gtk::MenuButton.new
      @view_mode_btn.icon_name = 'view-dual-symbolic'
      @view_mode_btn.tooltip_text = 'View Mode'
      @view_mode_btn.menu_model = create_view_mode_menu
      @header_bar.pack_end(@view_mode_btn)

      # Search button
      search_btn = Gtk::Button.new_from_icon_name('system-search-symbolic')
      search_btn.tooltip_text = 'Find (Ctrl+F)'
      search_btn.signal_connect('clicked') { search }
      @header_bar.pack_end(search_btn)
    end

    def setup_content
      # Main content box
      main_box = Gtk::Box.new(:vertical, 0)

      # Add header bar
      main_box.append(@header_bar)

      # Sidebar flap
      @sidebar_flap = Adw::Flap.new
      @sidebar_flap.fold_policy = Adw::FlapFoldPolicy::NEVER
      @sidebar_flap.reveal_flap = @sidebar_visible
      @sidebar_flap.vexpand = true

      # Document list for sidebar
      @doc_list = Gtk::ListBox.new
      @doc_list.selection_mode = Gtk::SelectionMode::SINGLE
      @doc_list.signal_connect('row-selected') { |_, row| on_doc_selected(row) }

      sidebar_scroll = Gtk::ScrolledWindow.new
      sidebar_scroll.child = @doc_list
      sidebar_scroll.width_request = 200

      @sidebar_flap.flap = sidebar_scroll

      # Editor stack
      @editor_stack = Gtk::Stack.new
      @editor_stack.transition_type = Gtk::StackTransitionType::CROSSFADE
      @editor_stack.hexpand = true
      @editor_stack.vexpand = true

      @sidebar_flap.content = @editor_stack

      main_box.append(@sidebar_flap)

      # Set main content
      self.content = main_box
    end

    def setup_actions
      # File actions
      add_action_with_accel('open', '<Control>o') { open_file_dialog }
      add_action_with_accel('save', '<Control>s') { save_active_file }
      add_action_with_accel('save-as', '<Control><Shift>s') { save_active_file_as }
      add_action_with_accel('close', '<Control>w') { close_current_document }
      add_action_with_accel('new-tab', '<Control>t') { new_editor }

      # Edit actions
      add_action_with_accel('search', '<Control>f') { search }

      # View actions
      add_action_with_accel('toggle-sidebar', '<Control>b') { toggle_sidebar }
      add_action_with_accel('fullscreen', 'F11') { toggle_fullscreen }
      add_action_with_accel('refresh', '<Control>r') { refresh_preview }

      # View mode actions
      add_view_mode_action('editor-only', ViewMode::EDITOR_ONLY)
      add_view_mode_action('preview-only', ViewMode::PREVIEW_ONLY)
      add_view_mode_action('dual-pane', ViewMode::DUAL_PANE)
      add_view_mode_action('dual-window', ViewMode::DUAL_WINDOW)

      # Zoom actions
      add_action_with_accel('zoom-in', '<Control>plus') { @current_editor&.preview&.zoom_in }
      add_action_with_accel('zoom-out', '<Control>minus') { @current_editor&.preview&.zoom_out }
      add_action_with_accel('zoom-original', '<Control>0') { @current_editor&.preview&.zoom_original }
    end

    def setup_signals
      signal_connect('close-request') do
        !try_close
      end
    end

    def add_action_with_accel(name, accel, &block)
      action = Gio::SimpleAction.new(name, nil)
      action.signal_connect('activate') { block.call }
      add_action(action)
      application.set_accels_for_action("win.#{name}", [accel]) if accel
    end

    def add_view_mode_action(name, mode)
      action = Gio::SimpleAction.new(name, nil)
      action.signal_connect('activate') { set_view_mode(mode) }
      add_action(action)
    end

    def set_view_mode(mode)
      @current_editor&.view_mode = mode
      update_view_mode_icon
    end

    def update_view_mode_icon
      icon = case @current_editor&.view_mode
             when ViewMode::EDITOR_ONLY then 'text-editor-symbolic'
             when ViewMode::PREVIEW_ONLY then 'emblem-documents-symbolic'
             when ViewMode::DUAL_PANE then 'view-dual-symbolic'
             when ViewMode::DUAL_WINDOW then 'view-paged-symbolic'
             else 'view-dual-symbolic'
             end
      @view_mode_btn.icon_name = icon
    end

    def create_app_menu
      menu = Gio::Menu.new

      file_section = Gio::Menu.new
      file_section.append('New Window', 'app.new')
      file_section.append('Save As...', 'win.save-as')
      menu.append_section(nil, file_section)

      view_section = Gio::Menu.new
      view_section.append('Toggle Sidebar', 'win.toggle-sidebar')
      view_section.append('Fullscreen', 'win.fullscreen')
      view_section.append('Refresh Preview', 'win.refresh')
      menu.append_section(nil, view_section)

      zoom_section = Gio::Menu.new
      zoom_section.append('Zoom In', 'win.zoom-in')
      zoom_section.append('Zoom Out', 'win.zoom-out')
      zoom_section.append('Reset Zoom', 'win.zoom-original')
      menu.append_section(nil, zoom_section)

      app_section = Gio::Menu.new
      app_section.append('Preferences', 'app.preferences')
      app_section.append('About Marker', 'app.about')
      app_section.append('Quit', 'app.quit')
      menu.append_section(nil, app_section)

      menu
    end

    def create_view_mode_menu
      menu = Gio::Menu.new
      menu.append('Editor Only', 'win.editor-only')
      menu.append('Preview Only', 'win.preview-only')
      menu.append('Dual Pane', 'win.dual-pane')
      menu.append('Dual Window', 'win.dual-window')
      menu
    end

    def open_file_dialog
      dialog = Gtk::FileDialog.new
      dialog.title = 'Open Markdown File'

      # Set up filters
      filters = Gio::ListStore.new(Gtk::FileFilter)

      md_filter = Gtk::FileFilter.new
      md_filter.name = 'Markdown Files'
      md_filter.add_pattern('*.md')
      md_filter.add_pattern('*.markdown')
      md_filter.add_pattern('*.mkd')
      filters.append(md_filter)

      all_filter = Gtk::FileFilter.new
      all_filter.name = 'All Files'
      all_filter.add_pattern('*')
      filters.append(all_filter)

      dialog.filters = filters

      dialog.open(self, nil) do |_dialog, result|
        begin
          file = dialog.open_finish(result)
          open_file(file)
        rescue GLib::Error => e
          warn "Open cancelled or failed: #{e.message}" unless e.code == Gio::IOErrorEnum::CANCELLED
        end
      end
    end

    def add_editor(editor)
      @editors << editor
      editor_id = "editor-#{@editors.length}"

      @editor_stack.add_named(editor, editor_id)

      # Add to document list
      row = create_doc_row(editor)
      @doc_list.append(row)

      switch_to_editor(editor)

      # Connect to editor signals
      editor.signal_connect('title-changed') { update_title }
      editor.signal_connect('modified-changed') { update_title }
    end

    def remove_editor(editor)
      index = @editors.index(editor)
      return unless index

      @editors.delete(editor)
      @editor_stack.remove(editor)

      # Remove from document list
      row = @doc_list.row_at_index(index)
      @doc_list.remove(row) if row

      # Switch to another editor or create new one
      if @editors.empty?
        new_editor
      else
        new_index = [index, @editors.length - 1].min
        switch_to_editor(@editors[new_index])
      end
    end

    def switch_to_editor(editor)
      return if @current_editor == editor

      @current_editor = editor
      editor_index = @editors.index(editor)

      # Update stack
      child = @editor_stack.visible_child = editor

      # Update document list selection
      row = @doc_list.row_at_index(editor_index)
      @doc_list.select_row(row) if row

      update_title
      update_view_mode_icon
    end

    def create_doc_row(editor)
      row = Gtk::ListBoxRow.new

      box = Gtk::Box.new(:horizontal, 6)
      box.margin_start = 6
      box.margin_end = 6
      box.margin_top = 6
      box.margin_bottom = 6

      label = Gtk::Label.new(editor.title)
      label.hexpand = true
      label.xalign = 0
      label.ellipsize = Pango::EllipsizeMode::END
      box.append(label)

      # Close button
      close_btn = Gtk::Button.new_from_icon_name('window-close-symbolic')
      close_btn.add_css_class('flat')
      close_btn.add_css_class('circular')
      close_btn.signal_connect('clicked') do
        @current_editor = editor
        close_current_document
      end
      box.append(close_btn)

      row.child = box
      row
    end

    def on_doc_selected(row)
      return unless row

      index = row.index
      return if index < 0 || index >= @editors.length

      switch_to_editor(@editors[index])
    end

    def update_title
      if @current_editor
        modified = @current_editor.unsaved_changes? ? '*' : ''
        self.title = "#{modified}#{@current_editor.title} - #{APP_NAME}"
      else
        self.title = APP_NAME
      end
    end

    def show_save_dialog(&block)
      dialog = Adw::AlertDialog.new(
        'Save Changes?',
        'The document has been modified. Save changes before closing?'
      )
      dialog.add_response('cancel', 'Cancel')
      dialog.add_response('discard', 'Discard')
      dialog.add_response('save', 'Save')
      dialog.default_response = 'save'
      dialog.close_response = 'cancel'
      dialog.set_response_appearance('discard', Adw::ResponseAppearance::DESTRUCTIVE)
      dialog.set_response_appearance('save', Adw::ResponseAppearance::SUGGESTED)

      dialog.signal_connect('response') do |_d, response|
        block.call(response.to_sym)
      end

      dialog.present(self)
    end
  end
end
