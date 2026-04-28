# frozen_string_literal: true

# Thin adapter so we can swap S3 for local storage in development/test
class StorageService
  def self.upload(file_path, key:)
    if Rails.env.production? || ENV['STORAGE_PROVIDER'] == 's3'
      upload_to_s3(file_path, key:)
    else
      copy_to_local(file_path, key:)
    end
  end

  def self.upload_to_s3(file_path, key:)
    s3 = Aws::S3::Resource.new(
      region:            ENV.fetch('AWS_REGION'),
      access_key_id:     ENV.fetch('AWS_ACCESS_KEY_ID'),
      secret_access_key: ENV.fetch('AWS_SECRET_ACCESS_KEY')
    )

    obj = s3.bucket(ENV.fetch('AWS_BUCKET')).object(key)
    obj.upload_file(file_path, acl: 'private')

    # Return a pre-signed URL valid for 7 days
    obj.presigned_url(:get, expires_in: 7.days.to_i)
  end

  def self.copy_to_local(file_path, key:)
    dest = Rails.root.join('public', 'storage', key)
    FileUtils.mkdir_p(File.dirname(dest))
    FileUtils.cp(file_path, dest)

    "/storage/#{key}"
  end
end
