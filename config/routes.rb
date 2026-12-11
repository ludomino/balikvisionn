Rails.application.routes.draw do
  resource :session
  resources :passwords, param: :token

  root to: "home#index"
  resources :categories, only: [:index, :show] do
    resources :subcategories, only: [:show]
  end

  get "about", to: "about#show"

  get "sitemap.xml", to: "sitemap#index", as: :sitemap, defaults: { format: :xml }
  resource :contact, only: [:create]
  get "contact", to: redirect("/about"), as: nil # filet de sécurité si l'utilisateur rafraîchit après une erreur 422

  namespace :admin do
    root to: "dashboard#index"
    resource :about_page, only: [:edit, :update]

    resources :home_features, only: [:index, :destroy] do
      collection do
        patch :reorder
      end
      member do
        patch :colspan
      end
    end

    resources :categories do
      collection do
        patch :reorder
      end
      resource :home_feature, only: [:create, :destroy]
      # only: necessaire ici (contrairement a :categories juste au-dessus, qui
      # implemente bien index/show) -- Admin::SubcategoriesController ne definit
      # ni index ni show (la liste se fait en ligne sur la page categorie, Axe 9) ;
      # sans cette restriction, Rails generait quand meme ces deux routes, qui
      # levaient ActionNotFound -- et ActionNotFound est leve AVANT meme que
      # before_action :require_authentication s'execute, donc ces routes
      # fantomes n'etaient jamais protegees par l'authentification (trouve via
      # le test d'Axe 11 qui parcourt toutes les routes admin reellement
      # declarees).
      resources :subcategories, only: [:new, :create, :edit, :update, :destroy] do
        collection do
          patch :reorder
        end
        resource :home_feature, only: [:create, :destroy]
        resources :photos, only: [:destroy] do
          resource :home_feature, only: [:create, :destroy]
          collection do
            patch :reorder
          end
          member do
            patch :colspan
          end
        end
      end
    end
  end
end
