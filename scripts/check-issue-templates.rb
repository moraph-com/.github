#!/usr/bin/env ruby
# Checks the issue forms (.yml) and templates (.md) in a folder the way GitHub reads them.
# GitHub drops a broken template from the chooser of every moraph-com repo without telling anyone.
# Usage: ruby scripts/check-issue-templates.rb [folder]   (default .github/ISSUE_TEMPLATE)
# Ruby, not Python: macOS ships Ruby with YAML (Psych) but its python3 has no PyYAML.
# Written for Ruby 2.6 (macOS system Ruby) and later. Exit 0 if every file passes, 1 if any is broken.
require "json"
require "yaml"

KINDS = %w[markdown input textarea dropdown checkboxes].freeze
ID_RE = /\A[A-Za-z0-9_-]+\z/
# GitHub drops an unknown label and ignores an issue type the org lacks, both without a word, so a
# typo quietly stops triage. Labels come from labels.json (what sync-labels.yml creates); types are
# the org's enabled ones (gh api orgs/moraph-com/issue-types): update this list when they change.
LABELS = JSON.parse(File.read(File.expand_path("../.github/labels.json", __dir__))).map { |l| l["name"] }.freeze
TYPES = %w[Task Bug Feature Initiative Epic].freeze

# Returns the reason the file is broken, or nil.
def problem(path)
  text = File.read(path, encoding: "UTF-8")
  md = File.extname(path) == ".md"
  if md
    parts = text.split("---\n", 3)
    text = parts.length == 3 && parts[0].empty? ? parts[1] : ""
  end
  data = YAML.safe_load(text)
  return "no YAML mapping (.md files need front matter between --- lines)" unless data.is_a?(Hash)

  stem = File.basename(path, File.extname(path))
  need = md ? %w[name about] : stem == "config" ? [] : %w[name description body]
  missing = need.select { |k| data[k].nil? || data[k] == "" || data[k] == [] }
  return "missing or empty: #{missing.join(', ')}" unless missing.empty?
  labels = data["labels"] || []
  labels = labels.split(",").map(&:strip).reject(&:empty?) if labels.is_a?(String)
  unknown = Array(labels).map(&:to_s).reject { |l| LABELS.include?(l) }
  return "label not in .github/labels.json: #{unknown.join(', ')}" unless unknown.empty?
  type = data["type"]
  return "issue type #{type.inspect} is not one of the org's types (#{TYPES.sort.join(', ')})" unless type.nil? || TYPES.include?(type.to_s)
  return nil unless need.include?("body")

  body = data["body"]
  return "body is not a list" unless body.is_a?(Array)
  ids = []
  body.each_with_index do |item, i|
    n = i + 1
    kind = item.is_a?(Hash) ? item["type"] : nil
    return "body item #{n}: unknown type #{kind.inspect}" unless KINDS.include?(kind)
    attrs = item["attributes"].is_a?(Hash) ? item["attributes"] : {}
    key = kind == "markdown" ? "value" : "label"
    return "body item #{n} (#{kind}): missing attributes.#{key}" if attrs[key].nil? || attrs[key] == ""
    return "body item #{n} (markdown): validations are not allowed on markdown" if kind == "markdown" && item.key?("validations")
    if item.key?("id")
      id = item["id"].to_s
      return "body item #{n} (#{kind}): id #{id.inspect} may only use A-Z, a-z, 0-9, _ and -" unless id =~ ID_RE
      ids << id
    end
    next unless %w[dropdown checkboxes].include?(kind)
    opts = attrs["options"]
    return "body item #{n} (#{kind}): needs a non-empty attributes.options list" unless opts.is_a?(Array) && !opts.empty?
    labels = opts.map { |o| kind == "checkboxes" && o.is_a?(Hash) ? o["label"].to_s : o.to_s }
    dup = labels.select { |l| labels.count(l) > 1 }.uniq
    return "body item #{n} (#{kind}): repeated option: #{dup.sort.join(', ')}" unless dup.empty?
  end
  dup = ids.select { |i| ids.count(i) > 1 }.uniq
  return "repeated body id: #{dup.sort.join(', ')}" unless dup.empty?
  nil
rescue StandardError, Psych::Exception => e
  e.message.tr("\n", " ")
end

dir = ARGV[0] || ".github/ISSUE_TEMPLATE"
abort "usage: check-issue-templates.rb [folder]: #{dir} is not a folder" unless File.directory?(dir)
files = Dir.children(dir).sort.select { |f| %w[.yml .yaml .md].include?(File.extname(f)) }.map { |f| File.join(dir, f) }
bad = files.empty? ? ["#{dir}: no templates found"] : []
files.each do |f|
  why = problem(f)
  bad << "#{f}: #{why}" if why
end
prefix = ENV["GITHUB_ACTIONS"] == "true" ? "::error::" : "broken: "
bad.each { |b| puts prefix + b }
puts "#{files.length} templates checked, #{bad.length} broken"
exit(bad.empty? ? 0 : 1)
