# frozen_string_literal: true

require_relative 'lib/marker/version'

Gem::Specification.new do |spec|
  spec.name = 'marker-editor'
  spec.version = Marker::VERSION
  spec.authors = ['Fabio Colacio']
  spec.email = ['fabio.colacio.14@csu.fullerton.edu']

  spec.summary = 'A GTK4 Markdown Editor for GNOME'
  spec.description = 'Marker is a feature-rich markdown editor for GNOME, ' \
                     'featuring live preview, syntax highlighting, math rendering ' \
                     'with KaTeX/MathJax, Mermaid diagrams, and custom CSS themes.'
  spec.homepage = 'https://github.com/fabiocolacio/Marker'
  spec.license = 'GPL-3.0'
  spec.required_ruby_version = '>= 3.0.0'

  spec.metadata['homepage_uri'] = spec.homepage
  spec.metadata['source_code_uri'] = 'https://github.com/fabiocolacio/Marker'
  spec.metadata['changelog_uri'] = 'https://github.com/fabiocolacio/Marker/blob/master/CHANGELOG.md'
  spec.metadata['bug_tracker_uri'] = 'https://github.com/fabiocolacio/Marker/issues'

  spec.files = Dir.chdir(__dir__) do
    `git ls-files -z`.split("\x0").reject do |f|
      (File.expand_path(f) == __FILE__) ||
        f.start_with?('test/', 'spec/', 'features/', '.git', '.github')
    end
  end
  spec.bindir = 'bin'
  spec.executables = ['marker']
  spec.require_paths = ['lib']

  # Runtime dependencies
  spec.add_dependency 'gtk4', '~> 4.2'
  spec.add_dependency 'kramdown', '~> 2.4'
  spec.add_dependency 'kramdown-parser-gfm', '~> 1.1'
  spec.add_dependency 'rouge', '~> 4.2'

  # Development dependencies
  spec.add_development_dependency 'rake', '~> 13.0'
  spec.add_development_dependency 'rubocop', '~> 1.60'
end
