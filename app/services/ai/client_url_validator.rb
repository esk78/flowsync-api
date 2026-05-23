# frozen_string_literal: true

require 'ipaddr'
require 'resolv'

module Ai
  class ClientUrlValidator
    BLOCKED_RANGES = %w[
      0.0.0.0/8 10.0.0.0/8 100.64.0.0/10 127.0.0.0/8 169.254.0.0/16
      172.16.0.0/12 192.0.0.0/24 192.0.2.0/24 192.168.0.0/16
      198.18.0.0/15 198.51.100.0/24 203.0.113.0/24 224.0.0.0/4
      240.0.0.0/4 ::/128 ::1/128 ::ffff:0:0/96 64:ff9b::/96
      100::/64 2001:db8::/32 fc00::/7 fe80::/10 ff00::/8
    ].map { |range| IPAddr.new(range) }.freeze

    def initialize(url, production: Rails.env.production?, allowlist: ENV.fetch('AI_CLIENT_ALLOWED_HOSTS', '').split(',').map(&:strip).reject(&:blank?))
      @url = url.to_s.strip
      @production = production
      @allowlist = allowlist
    end

    def normalize
      uri = URI.parse(@url)
      raise ArgumentError, 'must be http or https' unless %w[http https].include?(uri.scheme)
      raise ArgumentError, 'must use https in production' if @production && uri.scheme != 'https'
      raise ArgumentError, 'credentials are not allowed' if uri.userinfo.present?
      raise ArgumentError, 'host is required' if uri.host.blank?
      raise ArgumentError, 'host is not allowed' if @allowlist.any? && @allowlist.exclude?(uri.host)

      validate_host!(uri.host)
      uri.path = uri.path.delete_suffix('/')
      uri.query = nil
      uri.fragment = nil
      uri.to_s.delete_suffix('/')
    rescue URI::InvalidURIError => e
      raise ArgumentError, e.message
    end

    def validate_host!(host)
      raise ArgumentError, 'IP literal hosts are not allowed' if ip_literal?(host)

      Resolv.each_address(host) do |address|
        ip = IPAddr.new(address)
        raise ArgumentError, 'private or reserved hosts are not allowed' if BLOCKED_RANGES.any? { |range| range.include?(ip) }
      end
    rescue Resolv::ResolvError
      raise ArgumentError, 'host could not be resolved'
    end

    private

    def ip_literal?(host)
      IPAddr.new(host)
      true
    rescue ArgumentError
      false
    end
  end
end
