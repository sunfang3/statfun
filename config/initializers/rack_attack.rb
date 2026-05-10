class Rack::Attack
  # Use Rails.cache for throttling (SolidCache in production, memory in dev/test)
  Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new unless Rails.env.production?

  ### Throttle login attempts by IP
  throttle("logins/ip", limit: 8, period: 60.seconds) do |req|
    if req.path == "/session" && req.post?
      req.ip
    end
  end

  ### General throttle: prevent abuse while allowing normal teaching usage
  throttle("req/ip", limit: 300, period: 60.seconds) do |req|
    req.ip unless req.path.start_with?("/assets")
  end

  ### Custom response for throttled requests
  self.throttled_responder = lambda do |request|
    [429, { "Content-Type" => "text/plain; charset=utf-8" }, ["请求过于频繁，请稍后再试"]]
  end
end
