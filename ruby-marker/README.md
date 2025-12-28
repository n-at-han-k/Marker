# Marker - Ruby GTK4 Edition

A powerful markdown editor for GNOME, rewritten in Ruby using GTK4 and libadwaita.

## Features

- **Live Preview**: Real-time preview with synchronized scrolling
- **GitHub Flavored Markdown**: Full GFM support via Kramdown
- **Math Rendering**: KaTeX or MathJax support for mathematical equations
- **Mermaid Diagrams**: Create flowcharts, sequence diagrams, and more
- **Syntax Highlighting**: Code block highlighting with Rouge
- **Custom Themes**: Multiple CSS themes for the preview pane
- **Multiple View Modes**: Editor only, preview only, dual pane, or dual window
- **Modern UI**: Native GNOME look with libadwaita

## Requirements

### System Dependencies

```bash
# Fedora/RHEL
sudo dnf install ruby ruby-devel gtk4-devel libadwaita-devel \
                 gtksourceview5-devel webkitgtk6.0-devel

# Ubuntu/Debian
sudo apt install ruby ruby-dev libgtk-4-dev libadwaita-1-dev \
                 libgtksourceview-5-dev libwebkitgtk-6.0-dev

# Arch Linux
sudo pacman -S ruby gtk4 libadwaita gtksourceview5 webkitgtk-6.0
```

### Ruby Gems

```bash
gem install gtk4 kramdown kramdown-parser-gfm rouge
```

## Installation

### From Source

```bash
git clone https://github.com/fabiocolacio/Marker.git
cd Marker/ruby-marker
bundle install
sudo rake install
```

### Running Without Installation

```bash
cd ruby-marker
rake run
# or
ruby -Ilib bin/marker
```

## Usage

```bash
# Open Marker
marker

# Open a file
marker document.md

# Open in specific mode
marker -e document.md  # Editor only
marker -p document.md  # Preview only
marker -d document.md  # Dual pane (default)
marker -w document.md  # Dual window

# Export to HTML
marker -o output.html document.md
```

## Keyboard Shortcuts

| Action | Shortcut |
|--------|----------|
| New Document | Ctrl+T |
| Open File | Ctrl+O |
| Save | Ctrl+S |
| Save As | Ctrl+Shift+S |
| Close Document | Ctrl+W |
| Find | Ctrl+F |
| Toggle Sidebar | Ctrl+B |
| Fullscreen | F11 |
| Refresh Preview | Ctrl+R |
| Zoom In | Ctrl++ |
| Zoom Out | Ctrl+- |
| Reset Zoom | Ctrl+0 |
| Quit | Ctrl+Q |

## Configuration

Preferences are stored in `~/.config/marker/settings.yml`.

## License

GPL-3.0 - See [LICENSE.md](../LICENSE.md) for details.

## Credits

- Original C/GTK3 version by Fabio Colacio
- Ruby GTK4 port
- Uses [Kramdown](https://kramdown.gettalong.org/) for markdown processing
- Uses [Rouge](http://rouge.jneen.net/) for syntax highlighting
