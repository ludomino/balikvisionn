require "test_helper"

# Axe 11 : verifie qu'aucune route admin n'est accessible sans authentification --
# pas seulement les quelques actions deja couvertes, action par action, dans les
# tests de controllers existants, mais TOUTES les routes admin reellement
# declarees (lues depuis config/routes.rb plutot que recopiees a la main), pour
# qu'une nouvelle route ajoutee plus tard sans avoir pense a ce test precis reste
# protegee automatiquement -- sinon ce test ne la verrait jamais passer au travers.
class AdminAuthenticationTest < ActionDispatch::IntegrationTest
  test "every admin route redirects an unauthenticated visitor to the login page" do
    admin_routes = Rails.application.routes.routes.select do |route|
      route.defaults[:controller]&.start_with?("admin/")
    end

    assert admin_routes.size >= 15,
      "seulement #{admin_routes.size} route(s) admin trouvee(s) -- le filtre a probablement un probleme"

    tested = 0

    admin_routes.each do |route|
      verb = route.verb
      next unless %w[GET POST PATCH PUT DELETE].include?(verb)

      path = route.path.spec.to_s
        .gsub(/\(.*?\)/, "")     # retire les segments optionnels, ex. (.:format)
        .gsub(/:[a-z_]+/, "1")   # remplace chaque segment dynamique (:id, :category_id...) par une valeur bidon

      next if path.include?(":") # filet de securite si un segment resistait au remplacement

      case verb
      when "GET"    then get path
      when "POST"   then post path
      when "PATCH"  then patch path
      when "PUT"    then put path
      when "DELETE" then delete path
      end

      assert_redirected_to new_session_path,
        "#{verb} #{path} n'a pas redirige vers la page de connexion (status obtenu : #{response.status})"
      tested += 1
    end

    assert tested >= 15, "seulement #{tested} route(s) testee(s) -- verifier le remplacement des segments dynamiques"
  end
end
