class CategoriesController < ApplicationController
  def index
    @categories = Category.published.order(:position)
  end

  def show
    @category = Category.published.find(params[:id])
    @subcategories = @category.subcategories.published

    # Retour client (29/11) : certaines categories ("Archives", "Argentique")
    # n'ont volontairement qu'une seule sous-categorie fourre-tout, sans
    # thematique a choisir -- on saute directement la grille de selection
    # pour que ca se comporte, cote visiteur, comme une categorie "plate"
    # remplie de photos (le modele de donnees ne change pas : il y a
    # toujours une vraie sous-categorie en coulisses).
    redirect_to category_subcategory_path(@category, @subcategories.first) if @subcategories.one?
  end
end
