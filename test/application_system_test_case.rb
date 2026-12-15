require "test_helper"

# CI (Axe 12) : contourne une incompatibilite entre Capybara 3.40.0 (la
# derniere version disponible -- deja verifie via `bundle update capybara`,
# aucun changement) et les versions recentes de Chrome (158 au moment
# d'ecrire ceci, en CI comme en local). En fin de chaque test, Capybara
# nettoie les cookies/stockage du navigateur via la commande Chrome
# DevTools Protocol Storage.clearDataForOrigin, en lui passant
# origin: '*' (= "toutes les origines") -- un joker qu'une version recente
# de Chrome refuse desormais avec "invalid argument: * is not a valid URL",
# faisant planter le teardown de PRESQUE TOUS les tests systeme, qu'ils
# aient reussi ou non (confirme : 26 des 30 tests systeme en erreur,
# toujours a l'identique apres mise a jour des gems).
#
# Pourquoi ne pas juste desactiver ce nettoyage : sans lui, un cookie de
# session (ex. connexion admin) pourrait fuiter d'un test au suivant.
# On remplace donc le joker par l'origine reelle du serveur de test
# (ex. http://127.0.0.1:34753), capturee AVANT l'appel a about:blank un peu
# plus loin dans la methode (apres quoi current_url ne refleterait plus la
# bonne page) -- plus precis qu'un "*" global, et accepte par Chrome.
#
# A retirer si une future version de Capybara corrige ce point en amont
# (verifier avec `bundle outdated capybara` de temps en temps).
require "capybara/selenium/driver_specializations/chrome_driver"

module Capybara::Selenium::Driver::ChromeDriver
  def reset!
    return unless @browser

    switch_to_window(window_handles.first)
    window_handles.slice(1..).each { |win| close_window(win) }
    return super if chromedriver_version < 73

    origin = begin
      uri = URI.parse(current_url)
      "#{uri.scheme}://#{uri.host}:#{uri.port}" if uri.host
    rescue URI::InvalidURIError
      nil
    end

    timer = Capybara::Helpers.timer(expire_in: 10)
    begin
      clear_storage unless uniform_storage_clear?
      @browser.navigate.to('about:blank')
      wait_for_empty_page(timer)
    rescue *unhandled_alert_errors
      accept_unhandled_reset_alert
      retry
    end

    execute_cdp('Storage.clearDataForOrigin', origin: origin, storageTypes: storage_types_to_clear) if origin
  end
end

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :chrome, screen_size: [1400, 1400]

    def system_sign_in_as(user)
    visit new_session_path
    fill_in "Adresse email", with: user.email_address
    fill_in "Mot de passe", with: "password"
    click_button "Se connecter"
    assert_current_path admin_root_path # attend la fin de la navigation Turbo avant de continuer
  end

  # Capybara met en cache UNE session par pilote (:selenium_chrome_mobile
  # compris), partagée entre toutes les méthodes de test qui l'utilisent —
  # y compris d'un fichier à l'autre (sidebar_test.rb ET responsive_test.rb
  # l'utilisent tous les deux). Un nom de session unique à chaque appel
  # force une fenêtre de navigateur neuve à chaque fois, pour qu'aucun état
  # (focus, overflow, classes CSS) ne puisse fuiter d'un test au suivant.
  def using_mobile_driver(&block)
    Capybara.using_session("mobile-#{SecureRandom.hex(4)}") do
      Capybara.using_driver(:selenium_chrome_mobile, &block)
    end
  end
end

Capybara.register_driver :selenium_chrome_mobile do |app|
  options = Selenium::WebDriver::Chrome::Options.new
  options.add_emulation(
    device_metrics: { width: 390, height: 844, pixelRatio: 3, touch: true },
    user_agent: "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
  )
  Capybara::Selenium::Driver.new(app, browser: :chrome, options: options)
end
