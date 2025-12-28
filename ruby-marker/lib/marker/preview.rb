# frozen_string_literal: true

module Marker
  # WebKit-based markdown preview
  class Preview < WebKit::WebView
    SCROLL_AMOUNT = 50

    def initialize
      super()

      @zoom_level = Preferences.instance.preview_zoom_level
      @renderer = MarkdownRenderer.new

      setup_settings
      apply_preferences
    end

    def render_markdown(markdown, base_uri = nil, cursor_pos = 0)
      html = generate_html(markdown)
      load_html(html, base_uri || 'file:///')
    end

    def zoom_in
      @zoom_level = [@zoom_level + 0.1, 3.0].min
      self.zoom_level = @zoom_level
    end

    def zoom_out
      @zoom_level = [@zoom_level - 0.1, 0.3].max
      self.zoom_level = @zoom_level
    end

    def zoom_original
      @zoom_level = 1.0
      self.zoom_level = @zoom_level
    end

    def set_zoom_level(level)
      @zoom_level = [[level, 0.3].max, 3.0].min
      self.zoom_level = @zoom_level
    end

    def scroll_left
      run_javascript("window.scrollBy(-#{SCROLL_AMOUNT}, 0);", nil, nil)
    end

    def scroll_right
      run_javascript("window.scrollBy(#{SCROLL_AMOUNT}, 0);", nil, nil)
    end

    def scroll_up
      run_javascript("window.scrollBy(0, -#{SCROLL_AMOUNT});", nil, nil)
    end

    def scroll_down
      run_javascript("window.scrollBy(0, #{SCROLL_AMOUNT});", nil, nil)
    end

    def scroll_to_top
      run_javascript("window.scrollTo(0, 0);", nil, nil)
    end

    def scroll_to_bottom
      run_javascript("window.scrollTo(0, document.body.scrollHeight);", nil, nil)
    end

    def apply_preferences
      @zoom_level = Preferences.instance.preview_zoom_level
      self.zoom_level = @zoom_level
    end

    private

    def setup_settings
      settings.enable_javascript = true
      settings.enable_developer_extras = false
      settings.allow_file_access_from_file_urls = true
      settings.allow_universal_access_from_file_urls = true
    end

    def generate_html(markdown)
      prefs = Preferences.instance

      # Render markdown to HTML
      content = @renderer.render(markdown)

      # Build CSS
      css = build_css

      # Build JavaScript includes
      scripts = build_scripts

      <<~HTML
        <!DOCTYPE html>
        <html>
        <head>
          <meta charset="UTF-8">
          <meta name="viewport" content="width=device-width, initial-scale=1.0">
          <style>
            #{css}
          </style>
          #{scripts}
        </head>
        <body>
          #{content}
          #{build_post_scripts}
        </body>
        </html>
      HTML
    end

    def build_css
      prefs = Preferences.instance
      css = []

      # Base styling
      css << <<~CSS
        body {
          font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Oxygen, Ubuntu, sans-serif;
          line-height: 1.6;
          padding: 20px;
          max-width: 900px;
          margin: 0 auto;
        }

        pre {
          overflow-x: auto;
          padding: 1em;
          border-radius: 4px;
        }

        code {
          font-family: 'JetBrains Mono', 'Fira Code', 'Source Code Pro', monospace;
        }

        img {
          max-width: 100%;
          height: auto;
        }

        table {
          border-collapse: collapse;
          width: 100%;
          margin: 1em 0;
        }

        th, td {
          border: 1px solid #ddd;
          padding: 8px;
          text-align: left;
        }

        th {
          background-color: #f4f4f4;
        }

        blockquote {
          border-left: 4px solid #ddd;
          margin: 1em 0;
          padding-left: 1em;
          color: #666;
        }
      CSS

      # Load custom CSS theme if enabled
      if prefs.css_toggle && prefs.css_theme
        css_file = File.join(Marker.styles_dir, prefs.css_theme)
        if File.exist?(css_file)
          css << File.read(css_file)
        end
      end

      css.join("\n")
    end

    def build_scripts
      prefs = Preferences.instance
      scripts = []

      # Highlight.js for code highlighting
      if prefs.highlight_toggle
        scripts << '<script src="https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/highlight.min.js"></script>'
        theme = prefs.highlight_theme || 'default'
        scripts << "<link rel=\"stylesheet\" href=\"https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/styles/#{theme}.min.css\">"
      end

      # KaTeX or MathJax for math rendering
      if prefs.math_toggle
        if prefs.math_backend == MathBackend::KATEX
          scripts << '<link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/katex@0.16.9/dist/katex.min.css">'
          scripts << '<script src="https://cdn.jsdelivr.net/npm/katex@0.16.9/dist/katex.min.js"></script>'
          scripts << '<script src="https://cdn.jsdelivr.net/npm/katex@0.16.9/dist/contrib/auto-render.min.js"></script>'
        else
          scripts << '<script src="https://cdn.jsdelivr.net/npm/mathjax@3/es5/tex-mml-chtml.js"></script>'
        end
      end

      # Mermaid for diagrams
      if prefs.mermaid_toggle
        scripts << '<script src="https://cdn.jsdelivr.net/npm/mermaid@10/dist/mermaid.min.js"></script>'
      end

      scripts.join("\n")
    end

    def build_post_scripts
      prefs = Preferences.instance
      scripts = []

      # Initialize highlight.js
      if prefs.highlight_toggle
        scripts << '<script>hljs.highlightAll();</script>'
      end

      # Initialize KaTeX
      if prefs.math_toggle && prefs.math_backend == MathBackend::KATEX
        scripts << <<~JS
          <script>
            document.addEventListener("DOMContentLoaded", function() {
              renderMathInElement(document.body, {
                delimiters: [
                  {left: "$$", right: "$$", display: true},
                  {left: "$", right: "$", display: false},
                  {left: "\\\\[", right: "\\\\]", display: true},
                  {left: "\\\\(", right: "\\\\)", display: false}
                ]
              });
            });
          </script>
        JS
      end

      # Initialize Mermaid
      if prefs.mermaid_toggle
        scripts << '<script>mermaid.initialize({startOnLoad: true});</script>'
      end

      scripts.join("\n")
    end
  end
end
