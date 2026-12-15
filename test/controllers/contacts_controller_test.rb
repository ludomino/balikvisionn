require "test_helper"

class ContactsControllerTest < ActionDispatch::IntegrationTest
  setup do
    # Axe 12 : le store du rate limit est partage par TOUTES les requetes du
    # meme processus (store en memoire, pas reinitialise entre les tests) --
    # sans ce clear, un test peut demarrer avec un quota deja entame par un
    # test precedent tombe dans le meme processus (rails test en parallelise
    # plusieurs par defaut, mais plusieurs tests peuvent partager un meme worker).
    ContactsController::RATE_LIMIT_STORE.clear
  end

  test "valid submission sends an email and redirects to about with a notice" do
    assert_emails 1 do
      post contact_path, params: { contact: { name: "Jean", email: "jean@example.com", message: "Bonjour" } }
    end

    assert_redirected_to about_path
    assert_equal "Message envoyé, merci !", flash[:notice]
  end

  test "invalid submission does not send an email and re-renders the about page with errors" do
    assert_no_emails do
      post contact_path, params: { contact: { name: "", email: "", message: "" } }
    end

    assert_response :unprocessable_entity
  end

  test "honeypot filled silently discards the message without sending an email" do
    # Même comportement qu'un succès pour un bot, afin de ne pas révéler la détection
    assert_no_emails do
      post contact_path, params: { contact: { name: "Bot", email: "bot@example.com", message: "spam", nickname: "http://spam.com" } }
    end

    assert_redirected_to about_path
  end

  test "GET /contact redirects to the about page" do
    get "/contact"
    assert_redirected_to about_path
  end

  test "au-dela de la limite, redirige avec un message plutot que d'envoyer le mail" do
    valid_params = { contact: { name: "Jean", email: "jean@example.com", message: "Bonjour" } }

    5.times { post contact_path, params: valid_params }

    assert_no_emails do
      post contact_path, params: valid_params
    end

    assert_redirected_to about_path
    assert_equal "Trop de messages envoyés, réessayez plus tard.", flash[:alert]
  end
end
