Rails.application.routes.draw do
  resources :books do
    resources :book_copies, shallow: true, except: %i[ index show new ]
  end
  resource :session, only: %i[ new create destroy ]
  resources :members do
    member {
      patch :activate
      patch :deactivate
    }
  end
  resources :loans, only: %i[ index new create ] do
    member { patch :close }
  end
  resources :reports, only: [ :index ] do
    collection do
      get :available
      get :on_loan
    end
  end
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "reports#index"
end
