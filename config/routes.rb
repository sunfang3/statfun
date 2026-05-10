Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  # Authentication
  resource :session, only: %i[new create destroy]
  resource :registration, only: %i[new create]

  # Data & Analysis
  resources :datasets, only: %i[index new create show destroy] do
    resources :analyses, only: %i[new create show]
  end

  # Classes
  resources :klasses, only: %i[index new create show destroy] do
    resource :dashboard, only: :show
    resources :assignments, only: %i[index new create show edit update destroy] do
      resources :submissions, only: %i[create update]
    end
  end

  # Export
  resources :exports, only: :create
  resources :enrollments, only: %i[create destroy]

  # Onboarding
  resource :onboarding, only: :show

  root "pages#home"
end
