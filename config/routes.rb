Rails.application.routes.draw do
  resources :drills do
    # GET /drills/:drill_id/attendance/edit shows who was there, PATCH /drills/:drill_id/attendance saves it.
    # Only team leaders and admins (see DrillAttendancesController).
    resource :attendance, only: %i[ edit update ], controller: "drill_attendances"
  end
  get "scoretavle", to: "scoreboard#index", as: :scoreboard
  get "statistik", to: "statistics#index", as: :statistics
  get "loen", to: "paychecks#show", as: :paycheck
  # Your own profile: GET /min-profil/edit shows the form, PATCH /min-profil saves it.
  resource :profile, only: %i[ edit update ], path: "min-profil"
  resource :session
  resources :passwords, param: :token

  resources :incidents

  resources :users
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
