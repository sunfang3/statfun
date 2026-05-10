Rails.application.config.session_store :cookie_store,
  key: "_statfun_session",
  secure: Rails.env.production?,
  same_site: :lax,
  expire_after: 24.hours,
  httponly: true
