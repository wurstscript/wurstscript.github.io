# frozen_string_literal: true

require "digest"

Jekyll::Hooks.register :site, :post_read do |site|
  covers = {}
  site.collections.fetch("news").docs.each do |post|
    image = post.data["image"].to_s
    path = site.in_source_dir(image)
    if image == "/assets/images/empty.png" || !File.file?(path)
      raise Jekyll::Errors::FatalException, "#{post.relative_path} needs an original news image. Generate a new cover."
    end

    digest = Digest::SHA256.file(path).hexdigest
    if (previous = covers[digest])
      raise Jekyll::Errors::FatalException, "#{post.relative_path} and #{previous} share a news image. Generate a new cover."
    end
    covers[digest] = post.relative_path
  end
end
