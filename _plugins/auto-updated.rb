# Fills "{updated}" in a page description with the month and year of the latest
# git commit that touched any of the files listed under "updated_from".
# Needs the full history (actions/checkout with fetch-depth: 0); a shallow clone
# would silently report the date of the last push, so the build stops instead.
require "date"
require "open3"

module AutoUpdated
  def self.git(site, *args)
    out, status = Open3.capture2("git", "-C", site.source, *args)
    raise "auto-updated: git #{args.join(" ")} failed" unless status.success?

    out.strip
  end

  def self.apply(site)
    pages = site.pages.select { |page| page.data["updated_from"] }
    return if pages.empty?

    raise "auto-updated: shallow clone, set fetch-depth: 0" if git(site, "rev-parse", "--is-shallow-repository") == "true"

    pages.each do |page|
      files = Array(page.data["updated_from"])
      stamp = git(site, "log", "-1", "--format=%cs", "--", *files)
      raise "auto-updated: no commit found for #{files.join(", ")}" if stamp.empty?

      month = Date.parse(stamp).strftime("%B %Y")
      page.data["description"] = page.data["description"].to_s.gsub("{updated}", month)
    end
  end
end

Jekyll::Hooks.register :site, :post_read do |site|
  AutoUpdated.apply(site)
end
