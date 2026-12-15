class ContactsController < ApplicationController
  # Axe 12 : protection anti-abus sur le seul endpoint public qui en manquait
  # encore -- la connexion admin l'a deja via ce meme mecanisme natif de
  # Rails 8 (cf. SessionsController), donc pas besoin d'ajouter Rack::Attack
  # pour un seul endpoint restant. Store dedie (pas le cache_store global de
  # l'app, qui n'est meme pas encore configure pour la prod) : plus simple,
  # et testable independamment de :null_store (le cache de l'environnement
  # de test, qui ne persiste jamais rien).
  RATE_LIMIT_STORE = ActiveSupport::Cache::MemoryStore.new

  rate_limit to: 5, within: 10.minutes, store: RATE_LIMIT_STORE, only: :create,
    with: -> { redirect_to about_path, alert: "Trop de messages envoyés, réessayez plus tard." }

  def create
    @contact = Contact.new(contact_params)

    if @contact.spam?
      # Réponse identique à un succès : on ne révèle jamais au bot que le honeypot a été détecté
      redirect_to about_path, notice: "Message envoyé, merci !"
      return
    end

    if @contact.valid?
      ContactMailer.notification(@contact).deliver_now
      redirect_to about_path, notice: "Message envoyé, merci !"
    else
      @about_page = AboutPage.instance
      render "about/show", status: :unprocessable_entity
    end
  end

  private

  def contact_params
    params.require(:contact).permit(:name, :email, :message, :nickname)
  end
end
