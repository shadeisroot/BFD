Rails.application.routes.draw do
  resources :drills
  get "scoretavle", to: "scoreboard#index", as: :scoreboard
  get "udrykningskort", to: "incident_maps#show", as: :incident_map
  get "statistik", to: "statistics#index", as: :statistics
  get "loen", to: "paychecks#show", as: :paycheck
  # Your own profile: GET /min-profil/edit shows the form, PATCH /min-profil saves it.
  resource :profile, only: %i[ edit update ], path: "min-profil"
  resource :session
  resources :passwords, param: :token

  resources :incidents

  resources :users
  # Hold (teams), admin only: /hold, /hold/new, /hold/1/edit
  resources :teams, path: "hold", except: %i[ show ]
  # Køretøjer (vehicles), admin only: /koeretoejer, /koeretoejer/new, /koeretoejer/1/edit
  resources :vehicles, path: "koeretoejer", except: %i[ show ]
  # Forside-billeder (the Forside slider), admin only: /forside-billeder, /forside-billeder/new, /forside-billeder/1/edit
  resources :slides, path: "forside-billeder", except: %i[ show ]
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "home#index"
end
