class SubcategoriesController < ApplicationController
  def show
    @category = Category.published.find(params[:category_id])
    @subcategory = @category.subcategories.published.find(params[:id])

    # Retour client (29/11) : categories "fourre-tout" (Archives, Argentique)
    # -- une seule sous-categorie, sans thematique a choisir -- le nom de
    # cette sous-categorie (ex. "Four tout test") n'a donc aucun sens pour le
    # visiteur ; on ne l'affiche en titre que lorsque la categorie a
    # reellement plusieurs sous-categories (meme definition de "plate" que
    # dans _sidebar.html.erb : au plus une sous-categorie publiee).
    @category_is_flat = @category.subcategories.published.size <= 1
  end
end
