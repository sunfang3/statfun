if defined?(Lograge)
  Rails.application.configure do
    config.lograge.enabled = Rails.env.production?
    config.lograge.base_controller_class = "ActionController::Base"

    config.lograge.custom_options = lambda do |event|
      {
        request_id: event.payload[:headers]&.dig("action_dispatch.request_id"),
        user_id: event.payload[:current_user]&.id,
        ip: event.payload[:ip]
      }
    end
  end
end
