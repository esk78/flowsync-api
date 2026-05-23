# frozen_string_literal: true

namespace :admin do
  desc 'Promote an existing user to admin. Usage: bin/rails "admin:promote[email@example.com,true]" to also unblock.'
  task :promote, %i[email unblock] => :environment do |_task, args|
    email = args[:email].to_s.strip
    abort 'email is required' if email.blank?

    user = User.find_by(email:)
    abort "user not found: #{email}" unless user

    user.role = :admin
    user.blocked_at = nil if ActiveModel::Type::Boolean.new.cast(args[:unblock])
    user.save!

    puts "Promoted #{user.email} to admin"
  end
end
