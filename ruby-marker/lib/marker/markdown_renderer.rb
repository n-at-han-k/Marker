# frozen_string_literal: true

require 'kramdown'
require 'kramdown-parser-gfm'
require 'rouge'

module Marker
  # Renders markdown to HTML using Kramdown with GFM support
  class MarkdownRenderer
    def initialize
      @options = {
        input: 'GFM',
        hard_wrap: false,
        syntax_highlighter: :rouge,
        syntax_highlighter_opts: {
          line_numbers: false,
          css_class: 'highlight',
          span: { class: 'code-span' },
          block: { class: 'code-block' }
        },
        math_engine: nil, # We use KaTeX/MathJax client-side
        smart_quotes: %w[lsquo rsquo ldquo rdquo],
        typographic_symbols: {
          hellip: "\u2026",
          mdash: "\u2014",
          ndash: "\u2013"
        }
      }
    end

    # Render markdown to HTML
    def render(markdown)
      # Parse YAML frontmatter if present
      frontmatter, content = extract_frontmatter(markdown)

      # Process special blocks (mermaid, etc.)
      content = process_special_blocks(content)

      # Convert to HTML
      document = Kramdown::Document.new(content, @options)
      html = document.to_html

      # Add frontmatter info if present
      html = render_frontmatter(frontmatter) + html if frontmatter && !frontmatter.empty?

      # Post-process for scientific markdown features
      html = post_process(html)

      html
    end

    # Extract YAML frontmatter from markdown
    def extract_frontmatter(markdown)
      return [nil, markdown] unless markdown.start_with?('---')

      parts = markdown.split(/^---\s*$/, 3)
      return [nil, markdown] if parts.length < 3

      begin
        frontmatter = YAML.safe_load(parts[1], symbolize_names: true)
        [frontmatter, parts[2]]
      rescue StandardError
        [nil, markdown]
      end
    end

    # Get document title from frontmatter
    def extract_title(markdown)
      frontmatter, = extract_frontmatter(markdown)
      frontmatter&.dig(:title)
    end

    # Render LaTeX output
    def render_latex(markdown)
      frontmatter, content = extract_frontmatter(markdown)

      document = Kramdown::Document.new(content, @options.merge(input: 'GFM'))
      document.to_latex
    end

    private

    def extract_frontmatter(markdown)
      return [nil, markdown] unless markdown.start_with?('---')

      parts = markdown.split(/^---\s*$/, 3)
      return [nil, markdown] if parts.length < 3

      begin
        frontmatter = YAML.safe_load(parts[1], symbolize_names: true)
        [frontmatter, parts[2]]
      rescue StandardError
        [nil, markdown]
      end
    end

    def render_frontmatter(frontmatter)
      return '' unless frontmatter

      html = '<div class="frontmatter">'

      if frontmatter[:title]
        html += "<h1 class=\"title\">#{escape_html(frontmatter[:title])}</h1>"
      end

      if frontmatter[:subtitle]
        html += "<p class=\"subtitle\">#{escape_html(frontmatter[:subtitle])}</p>"
      end

      if frontmatter[:author]
        authors = Array(frontmatter[:author])
        html += "<p class=\"authors\">#{authors.map { |a| escape_html(a) }.join(', ')}</p>"
      end

      if frontmatter[:date]
        html += "<p class=\"date\">#{escape_html(frontmatter[:date])}</p>"
      end

      if frontmatter[:abstract]
        html += "<div class=\"abstract\"><h2>Abstract</h2><p>#{escape_html(frontmatter[:abstract])}</p></div>"
      end

      html += '</div>'
      html
    end

    def process_special_blocks(content)
      # Convert mermaid code blocks to div elements
      content.gsub(/```mermaid\n(.*?)```/m) do
        diagram = Regexp.last_match(1)
        "<pre class=\"mermaid\">#{escape_html(diagram)}</pre>"
      end
    end

    def post_process(html)
      # Add IDs to headings for TOC linking
      html = add_heading_ids(html)

      # Process figure captions
      html = process_figures(html)

      html
    end

    def add_heading_ids(html)
      counter = Hash.new(0)

      html.gsub(/<(h[1-6])>(.*?)<\/\1>/i) do
        tag = Regexp.last_match(1)
        content = Regexp.last_match(2)

        # Generate ID from content
        id = content.downcase.gsub(/<[^>]+>/, '').gsub(/[^\w\s-]/, '').gsub(/\s+/, '-')
        counter[id] += 1
        id = "#{id}-#{counter[id]}" if counter[id] > 1

        "<#{tag} id=\"#{id}\">#{content}</#{tag}>"
      end
    end

    def process_figures(html)
      # Convert images with alt text containing 'figure:' prefix into figure elements
      html.gsub(/<img([^>]*?)alt="figure:\s*([^"]*)"([^>]*?)>/i) do
        attrs1 = Regexp.last_match(1)
        caption = Regexp.last_match(2)
        attrs2 = Regexp.last_match(3)

        <<~HTML
          <figure>
            <img#{attrs1}alt="#{caption}"#{attrs2}>
            <figcaption>#{caption}</figcaption>
          </figure>
        HTML
      end
    end

    def escape_html(text)
      text.to_s
          .gsub('&', '&amp;')
          .gsub('<', '&lt;')
          .gsub('>', '&gt;')
          .gsub('"', '&quot;')
    end
  end
end
