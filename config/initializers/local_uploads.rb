# Development only: files uploaded on a local copy are saved on this computer, in public/system/local-uploads (git
# ignores public/system), and shown from there. Removing one deletes only its local file. Nothing is written to or
# deleted from a bucket, even when bucket keys are set: any other bucket call raises.
#
# Files already in the database copy have no local file, so they show from the bucket in S3_BUCKET_NAME
# (.env.development), by their public addresses.
#
# Production and staging are unaffected: this does nothing outside development.
if Rails.env.development?
  module LocalUploads
    FOLDER = 'system/local-uploads'

    def self.root
      Rails.public_path.join(FOLDER)
    end

    def flush_writes
      @queued_for_write.each do |style, file|
        target = local_upload(style)
        log("saving locally #{target}")
        FileUtils.mkdir_p(target.dirname)
        FileUtils.cp(file.path, target)
        FileUtils.chmod(0o644, target)
        file.rewind
      end
      after_flush_writes
      @queued_for_write = {}
    end

    # Called with the bucket paths of files being replaced or removed; only local files are deleted.
    def flush_deletes
      @queued_for_delete.uniq.each do |key|
        target = LocalUploads.root.join(key.delete_prefix('/'))
        next unless target.file?

        log("deleting locally #{target}")
        target.delete
        folder = target.dirname
        while folder.to_s.start_with?("#{LocalUploads.root}/") && folder.empty?
          folder.rmdir
          folder = folder.dirname
        end
      end
      @queued_for_delete = []
    end

    # The live site asks the bucket. Here a recorded file name is enough, so pages don't wait on the bucket.
    def exists?(style = default_style)
      original_filename.present?
    end

    def url(style_name = default_style, options = {})
      target = local_upload(style_name)
      return super unless target&.file?

      options = default_options.merge(options == true || options == false ? { timestamp: options } : options)
      address = "/#{FOLDER}/#{path(style_name).delete_prefix('/')}"
      address = Paperclip::UrlGenerator.escape(address).gsub(/[?()\[\]+]/) { |c| "%#{c.ord.to_s(16).upcase}" } if options[:escape]
      options[:timestamp] && updated_at.present? ? "#{address}?#{updated_at}" : address
    end

    def s3_interface
      raise "#{instance.class.name}##{name}: no bucket access on a local copy (config/initializers/local_uploads.rb)"
    end

    private

    def local_upload(style)
      key = path(style)
      key && LocalUploads.root.join(key.delete_prefix('/'))
    end
  end

  Paperclip::Storage::S3.prepend(LocalUploads)
end
