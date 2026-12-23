Rails.application.routes.draw do
  resources :drills do
    # Your own date when you can't take the drill on its day: /drills/1/min-dato/edit. Undo with DELETE.
    resource :my_date, only: %i[ edit update destroy ], path: "min-dato", controller: "my_drill_dates"
    # Team leaders: fritaget, "Kom ikke" or undo for one person: PATCH /drills/1/status with user_id and status.
    resource :status, only: :update, controller: "drill_statuses"
  end
  get "scoretavle", to: "scoreboard#index", as: :scoreboard
  get "statistik", to: "statistics#index", as: :statistics
  # Several years side by side: /statistik/flere-aar?periode=3
  get "statistik/flere-aar", to: "statistics#years", as: :yearly_statistics
  get "loen", to: "paychecks#show", as: :paycheck
  # Andre timer (meetings, courses …), team leaders and admin: /andre-timer/new, /andre-timer/1/edit. Listed on Løndata.
  resources :time_entries, path: "andre-timer", only: %i[ new create edit update destroy ]
  # Your own profile: GET /min-profil/edit shows the form, PATCH /min-profil saves it.
  resource :profile, only: %i[ edit update ], path: "min-profil"
  resource :session
  # "Glemt adgangskode?" only says to contact an administrator (there is no email).
  resources :passwords, only: :new

  resources :incidents

  resources :users do
    # Admin resets someone's password and gets a one-time code: POST /users/1/nulstil-adgangskode
    resource :password_reset, only: :create, path: "nulstil-adgangskode"
    # Admin marks someone as fratrådt (/users/1/fratraadt/new), or takes them back (/users/1/genaktiver/new).
    resource :departure, only: %i[ new create ], path: "fratraadt"
    resource :return, only: %i[ new create ], path: "genaktiver"
  end
  # After logging in with a one-time code you must choose a new password here before anything else.
  resource :password_change, only: %i[ edit update ], path: "ny-adgangskode"
  # A new user's first login, after choosing a password: address, birthday and mobile.
  resource :profile_completion, only: %i[ edit update ], path: "dine-oplysninger"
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
