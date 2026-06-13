require "sidekiq/web"

Rails.application.routes.draw do
  resources :campaigns, only: %i[index show new create] do
    # Action is :launch, not :dispatch, since `dispatch` is reserved by ActionController.
    post :dispatch, on: :member, action: :launch
  end

  # No auth on the dashboard yet; lock this down before production.
  mount Sidekiq::Web => "/sidekiq"

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/*
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest

  # Defines the root path route ("/")
  root "campaigns#index"
end
