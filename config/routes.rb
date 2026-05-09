Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  # Authentication
  resource :session, only: %i[new create destroy]
  resource :registration, only: %i[new create]

  resources :datasets, only: %i[index new create show destroy] do
    resources :analyses, only: %i[new create show]
  end

  root "pages#home"
end
