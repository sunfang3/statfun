Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  # Authentication
  resource :session, only: %i[new create destroy]
  resource :registration, only: %i[new create]

  root "pages#home"
end
