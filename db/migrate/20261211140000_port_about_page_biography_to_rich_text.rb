class PortAboutPageBiographyToRichText < ActiveRecord::Migration[8.1]
  class AboutPageDuringMigration < ApplicationRecord
    self.table_name = "about_pages"
  end

  # Le texte deja saisi (simple textarea) est reparti en paragraphes separes
  # par une ligne vide, pour retrouver la mise en forme actuelle une fois
  # affiche comme du rich text (chaque <p> = un paragraphe).
  def up
    AboutPageDuringMigration.reset_column_information
    AboutPageDuringMigration.find_each do |about_page|
      next if about_page.biography.blank?

      paragraphs = about_page.biography.to_s.strip.split(/\r?\n\r?\n+/).map do |paragraph|
        "<p>#{ERB::Util.html_escape(paragraph).gsub(/\r?\n/, "<br>")}</p>"
      end

      ActionText::RichText.create!(
        record_type: "AboutPage",
        record_id: about_page.id,
        name: "biography",
        body: paragraphs.join
      )
    end

    remove_column :about_pages, :biography
  end

  def down
    add_column :about_pages, :biography, :text
    # Pas de reconversion automatique rich text -> texte brut : hors cadre de cette migration.
  end
end
