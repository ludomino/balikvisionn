# Feuille de route — Balikvisionn

*Dernière mise à jour : 2026-11-02*

## État actuel

- Stack à jour : Ruby 3.4.10, Rails 8.1.3.1 (fusionné sur `master`)
- Modèle de données de base en place : `Category` → `Subcategory` → `Photo` (mosaïque avec `colspan`)
- Tests manuels : Catégories create/update/delete OK. Sous-catégories : create OK, **update/delete KO** (bug connu, priorité axe 1)
- Direction visuelle validée (menu latéral fixe, page catégorie en liste de sous-catégories 4:5, accueil en sélection de favoris curée en admin, pages sous-catégories avec mosaïque 4:5 + lightbox) — voir Axes 8 à 10
- Structure confirmée : partie ADMIN (back-office) et partie USER (front-office) distinctes

## Principes transverses (s'appliquent à tous les axes ci-dessous)

1. **TDD strict** : chaque fonctionnalité (ou correctif) s'accompagne de son test écrit *au moment* où elle est développée — jamais reporté à la fin. Pour un bug, le test qui le reproduit s'écrit avant le correctif.
2. **Accessibilité (a11y)** : sémantique HTML stricte, ARIA, alt text sur toutes les photos, navigation clavier complète.
3. **Protection des images** : mesures dissuasives (anti clic-droit, anti-glisser, anti-hotlink) — à noter : aucune de ces mesures n'est infranchissable pour un utilisateur déterminé (devtools, capture d'écran) ; un filigrane Cloudinary reste la seule protection réellement robuste si nécessaire.
4. **Ratio 4:5 sur toute photo portrait affichée** (ajouté le 2026-10-23, affiné le 2026-10-30) : une photo portrait n'est jamais présentée hors de son ratio natif 4:5 — `aspect-ratio: 4/5` + `object-fit: cover` (cards, couvertures, mosaïque, lightbox, aperçus admin). Une photo paysage bascule vers un affichage adapté à son orientation plutôt que d'être forcée en 4:5 : tuile élargie en mosaïque (8:5/12:5), affichage sans recadrage dans la lightbox. — **précision du 2026-11-01** : le client a transmis un format de livraison officiel distinct (paysage 16:9 à 1920×1080px, portrait 4:5 à 1080×1350px) ; décision actée de garder les ratios internes de mosaïque (8:5/12:5) inchangés, ces deux systèmes répondant à des besoins différents (mise en page du site vs livrables photo).

---

## Axe 1 — Stabilisation du Back-Office (fondations)

**Fonctionnalités**
- [x] Corriger le bug update/delete des sous-catégories
- [x] Authentification admin (générateur natif Rails 8 : `bin/rails generate authentication`)

**Tests**
- [x] Test reproduisant le bug update/delete (couverture confirmée le 2026-09-17 : `admin/subcategories_controller_test.rb` + `system/subcategories_test.rb`, 11 runs / 0 failures)
- [x] Tests d'authentification (accès refusé sans connexion / accordé après / échec sur identifiants invalides)

**Accessibilité**
- [x] Formulaire de connexion : labels associés, focus visible, erreurs annoncées (`aria-live`)


---

## Axe 2 — Modernisation stockage & images

**Fonctionnalités**
- [x] Remplacer `cl_image_tag`/`cl_picture_tag` par un helper natif (`attachment.url()` + transformations Cloudinary passthrough)
- [x] Étendre `colspan` sur `Photo` pour accepter 1/2/3 (migration + validations)
- [x] Validation sécurité des uploads :
  - [x] Type de fichier réel (via `Marcel`) : JPEG/PNG/WebP/HEIC uniquement, reste rejeté
  - [x] Poids max en garde-fou (20 Mo) — validation modèle + pré-check contrôleur avant `.attach`
  - [x] Redimensionnement/compression auto à l'upload (`transformation:` dans `storage.yml`, max 2500px, `quality: auto`)
- [x] Performance : lazy loading (`loading="lazy"`), format auto Cloudinary (`f_auto,q_auto`)

**Tests**
- [x] Validations de `colspan` (1/2/3 acceptés, autres rejetés)
- [x] Rendu du helper image (alt, lazy loading, cas non-attaché)
- [x] Upload rejeté si type de fichier invalide ou poids excessif

**Accessibilité**
- [x] Ajouter un champ `alt_text` (ou `description`) sur `Photo`, éditable depuis l'admin

**Sécurité images**
- [x] Filigrane évalué : écarté pour l'instant — le plafond 2500px à l'upload sert déjà de protection, priorité donnée à la présentation visuelle du portfolio. Réévaluable si besoin exprimé par le client (overlay Cloudinary, ajout rapide le cas échéant).


---

## Axe 3 — Éditeur mosaïque en Back-Office

**Fonctionnalités**
- [x] Glisser-déposer pour réordonner les photos (Stimulus + SortableJS, forceFallback pour fiabilité)
- [x] Redimensionnement de case (1/2/3)
- [x] Suppression de photo
- [x] Décision technique : Stimulus + SortableJS (cohérent avec l'architecture existante, pas de build step)

**Tests**
- [x] Test système (Capybara) du drag-and-drop : position persistée en base
- [x] Test de suppression : DB + blob Cloudinary bien supprimés

**Accessibilité**
- [x] Alternative clavier au drag-and-drop (boutons monter/descendre, `<select>` pour la taille)


---

## Axe 4 — Pages Front-Office manquantes

**Fonctionnalités**
- [x] Page "À propos" (biographie éditable depuis l'admin)
- [x] Contact par mail (formulaire ou lien)
- [x] Finalisation accueil : grille 6 catégories, label au survol (+ tap mobile)
- [x] Finalisation pages sous-catégories : mosaïque + lightbox plein écran avec navigation précédent/suivant
- [x] SEO & partage social : meta description par page, Open Graph (`og:image`, `og:title`), sitemap.xml généré dynamiquement (`request`/`url_for`, aucun domaine codé en dur)
- [x] Anti-spam sur le formulaire de contact (champ honeypot)

**Tests**
- [x] Rendu de chaque page (présence des catégories, navigation, ouverture lightbox)
- [x] Envoi du formulaire de contact (`ActionMailer::TestHelper`)
- [x] Champ honeypot rejette bien une soumission bot

**Accessibilité**
- [x] Sémantique HTML (`<nav>`, `<main>`, `<section>`, landmarks ARIA)
- [x] Lightbox : `role="dialog"`, `aria-modal="true"`, focus trap, fermeture Échap, restitution du focus, navigation clavier (flèches)
- [x] `alt` obligatoire sur chaque photo affichée
- [x] Contraste suffisant des labels de catégorie sur fond photo (halo de texte + fond semi-opaque sur `.card-category-text`)

**Sécurité images**
- [x] Désactivation du menu contextuel (`contextmenu` JS)
- [x] `user-select: none` / anti-glisser ajustés en CSS et HTML
- [ ] Headers anti-hotlink (vérification `Referer`, configurable côté Cloudinary)


---

## Axe 5 — Interface Back-Office : tableau de bord & finitions admin

*Ajouté suite à validation des maquettes le 2026-09-17 (thème sombre #0a0a0a, accent kaki, Archivo)*
*Dernière mise à jour : 2026-09-12* → 2026-09-22

**Fonctionnalités**
- [x] Tableau de bord admin (nouvelle page d'accueil back-office)
  - [x] Indicateurs clés (nb catégories, sous-catégories, photos publiées)
  - [x] Alerte "catégories sans photo de couverture"
  - [x] Raccourcis (nouvelle catégorie / nouvelle sous-catégorie / modifier À propos)
  - [x] Grille de synthèse des catégories
  - [ ] *(bloc "derniers messages" + badge non-lus de la maquette volontairement omis — dépend de la V2, cf. Roadmap V2 en fin de fichier)*
- [x] Refonte visuelle des formulaires existants (`CategoryForm`, `SubcategoryForm`, `AboutForm`) sur le thème admin validé
- [x] Refonte visuelle de la vue catégorie admin (fil d'ariane, actions modifier/supprimer, grille sous-catégories)
- [x] Refonte visuelle de l'éditeur mosaïque (poignée de drag, boutons de taille 1/2/3 et suppression en overlay) — confirmé conforme lors de l'audit du 2026-10-23

**Tests**
- [x] Rendu du tableau de bord (indicateurs, alerte conditionnelle)

**Accessibilité**
- [x] Formulaires admin : labels associés, focus visible, erreurs annoncées (`aria-live`)
- [x] Contraste du texte secondaire vérifié au ratio WCAG AA (couleur réelle `$text-muted: #f4f4f4`, ratio 15:1 à 19:1 selon le fond — largement conforme)

**Responsive**
- [x] Adaptation mobile et tablette du back-office (Dashboard, CategoryForm, SubcategoryForm, PhotoEditor, AboutForm, CategoryShow) et du site public (Accueil, CategoryShow, À propos + Contact) — breakpoint mobile à `640px`, palier intermédiaire à `900px` pour `SubcategoryForm` et la page À propos (dont le layout desktop ne tenait pas tel quel en tablette), tablette ≥900px identique au desktop


---

## Axe 6 — Responsive & audit transverse

*Terminé le 2026-09-24*

**Fonctionnalités**
- [x] Adaptation mobile (grille empilée, label affiché au tap)

**Tests**
- [x] Tests système à plusieurs largeurs de viewport (`responsive_test.rb`)
- [x] Vérification de l'affichage du label au tap sur mobile (émulation tactile Chrome, `responsive_test.rb`)

**Accessibilité**
- [x] Audit complet (axe-core, WCAG 2A/2AA, 7 pages publiques + admin) — 4 violations réelles trouvées et corrigées (`accessibility_test.rb`)
- [x] Zoom texte 200 % sans casser la mise en page (en-têtes en `min-height`, vérifié manuellement)
- [x] Zones tactiles ≥ 44×44px — exception documentée : contrôles overlay de l'éditeur mosaïque en `span-1` (~22-30px), un vrai 44px ferait se chevaucher les boutons sur des vignettes de ~100-120px

**Sécurité images**
- [x] Blocage du menu contextuel "enregistrer l'image" en appui long (tactile) — `-webkit-touch-callout: none` + `user-select: none`, étendu à toutes les images publiques


---

## Axe 7 — Environnement de Préproduction (recette client)

*Ajouté le 2026-09-24 — objectif : offrir au client un environnement de démonstration fidèle à la prod, pour recette avant toute mise en ligne officielle*

**Infrastructure**
- [x] Créer le service Web de préprod sur Render — `balikvisionn-staging`, région Frankfurt
- [x] Créer le projet Postgres de préprod sur Neon (plan gratuit — persistant, sans expiration, contrairement au Postgres gratuit de Render qui expire à 30 jours)
- [x] `config/environments/staging.rb` (base `production.rb`, logs plus verbeux)
- [x] Variables d'environnement dédiées : `RAILS_MASTER_KEY`, `DATABASE_URL` (URL "pooled" Neon côté app, URL directe côté migrations, `prepared_statements: false` dans `database.yml`), `CLOUDINARY_URL` (isolation automatique par environnement via `folder: <%= Rails.env %>` dans `storage.yml` — pas de compte/dossier séparé nécessaire)
- [x] Domaine/sous-domaine de préprod dédié — sous-domaine fourni par Render (`balikvisionn-staging.onrender.com`), pas de nom de domaine personnalisé

**Protection & indexation**
- [x] Non-indexation par les moteurs de recherche — header `X-Robots-Tag: noindex, nofollow` vérifié sur les réponses authentifiées
- [x] Authentification HTTP basique le temps de la recette

**Déploiement**
- [x] Déploiement automatique vers la préprod à chaque push sur la branche d'intégration — Render pointe désormais sur `master`
- [ ] `bin/rails test` + `bin/rails test:system` exécutés en CI avant chaque déploiement — reporté à l'Axe 12 (mise en place du CI via GitHub Actions) ; en attendant, tests lancés manuellement en local avant chaque push

**Recette**
- [x] Première recette client sur la préprod, effectuée — retours consolidés à l'origine des Axes 8 à 10 (navigation, admin, page d'accueil) ; décidé de laisser l'environnement vierge et de recueillir les retours du client directement


---

## Axe 8 — Navigation & architecture de l'information (public)

*Ajouté le 2026-10-23 — refonte de la navigation publique (menu latéral fixe) et de l'arborescence catégorie/sous-catégorie, suite à la maquette validée.*

**Fonctionnalités**
- [x] Nouveau composant menu latéral fixe (desktop) : toutes les catégories + sous-catégories toujours dépliées, « À propos » et réseaux sociaux inclus — ajout d'un lien "Toutes les catégories" vers `/categories` en plus des catégories/sous-catégories
- [x] Version mobile : menu hors-écran (off-canvas) déclenché par un burger, même contenu que desktop
- [x] Retirer le `header nav` centré actuel (`_navbar.scss`, `layouts/application.html.erb`) au profit du layout sidebar + contenu
- [x] Nouvelle route + vue publique pour une sous-catégorie unique (`GET /categories/:category_id/subcategories/:id`), extraite de l'actuel `categories#show`
- [x] `categories#show` devient la page « liste des sous-catégories » : grille de cards ratio 4:5 (nom centré, pas de compteur de photos)
- [x] Nouvelle page sous-catégorie : reprend la mosaïque actuelle, retire la bannière cover et le `border-radius`, chaque tuile en ratio 4:5 (cf. principe transverse n°4)
- [x] Page d'accueil : remplacée par la sélection de favoris — voir Axe 10 (fait), ne pas implémenter de grille « 6 catégories » fixe
- [x] Lightbox : ajouter `title` + description, cadrage photo en 4:5 — **déviation** : paysage en `object-fit: contain` plutôt qu'un cadrage forcé en 4:5 (une vraie photo paysage écrasée en 4:5 était visuellement mauvaise) ; compteur `"X / Y"` plutôt que « X sur Y photos » (préférence explicite) ; bouton « Fermer » remplacé par un simple ✕ ; texte de la légende gardé en blanc plutôt qu'en `#151818` (charte 4.1) — fond de la visionneuse quasi-noir (`rgba(0,0,0,0.92)`), du texte sombre y serait illisible, confirmé avec le client le 2026-10-30 ; **affinement du 30/10** : légende sortie de la photo — plus de superposition texte/image (ni dégradé, ni carré noir) ; bloc de texte en dessous de la photo, aligné à gauche (flush avec le bord de l'image), photo réduite à 75vh (au lieu de 85vh) pour lui laisser la place
- [x] Page À propos : photo recadrée en ratio 4:5, remplace l'avatar circulaire actuel (public uniquement — l'avatar admin reste inchangé, non demandé)
- [x] Filtrer les sous-catégories en statut brouillon hors des pages publiques (listings + sitemap)
- [x] **Ajout non prévu initialement** : fix `mosaic_crop_ratio` colspan 3 paysage (`6:5` → `12:5`) — ne correspondait pas au ratio CSS réel du conteneur (`12/5`), causait un recadrage Cloudinary trop serré par rapport à l'affichage (bug déjà présent en admin depuis l'Axe 9, découvert et corrigé ici)
- [x] **Lot « finitions » du 2026-10-31** (9 retours client, desktop + mobile) : header public réduit (hauteur, logo, padding), liens de retour en arrière supprimés (redondants avec le menu latéral), typographie publique réduite, titres de page catégorie/sous-catégorie harmonisés (même alignement, même taille) ; voile blanc permanent retiré des cards de catégorie en tactile — **et en desktop sur précision du client**, remplacé par un halo de texte ; mobile : filtre retiré sur les pages catégorie et sous-catégorie, bug de grille CSS de la mosaïque publique corrigé (colonnes dégénérées, même famille de bug que l'Axe 9/10 — marge latérale ajoutée, ratios paysage 8:5/12:5 préservés après une première correction trop large qui les écrasait tous en 4:5) ; page À propos : espace réduit avant le titre en mobile ; lightbox mobile : flèche précédente inatteignable corrigée (`z-index` explicite — root cause réelle : ordre de peinture DOM, pas un souci de `position: sticky`), swipe tactile ajouté (gauche/droite), overlay repassé en noir plein (`#000`, plus de transparence résiduelle)
- [x] **Révision du 2026-11-01** : lien « Toutes les catégories » retiré de la sidebar (décision Axe 8 du 29/10 annulée) — la navigation entre catégories se fait désormais uniquement via la liste de catégories de la sidebar elle-même
- [x] **Révision du 2026-11-01** : sous-catégories de la sidebar repassées de « toujours dépliées » (décision initiale de l'Axe 8) à **visibles seulement pour la catégorie en cours de consultation** (`@category == category`) — pas d'accordéon JS, logique serveur simple (pas de préférence exprimée entre les deux approches)
- [x] **Révision du 2026-11-01** : page catégorie — titre `<h1>` retiré, cards de sous-catégories alignées à gauche (`justify-content: flex-start`, au lieu de centrées) ; libellé au survol des cards : espacement resserré, blanc et gras (même poids que les titres de la sidebar), halo de texte repassé en sombre pour rester lisible sur une photo claire (l'ancien halo blanc était devenu inutile une fois le texte passé en blanc)
- [x] **Révision du 2026-11-01** : logo déplacé dans la sidebar (taille alignée sur le logo admin, 36px), header desktop entièrement retiré (`display: none` ≥641px) — le mobile garde son header actuel inchangé (logo centré + burger) ; sidebar repassée `position: sticky` après vérification en direct (un premier essai sans sticky, demandé puis revu après avoir vu le rendu réel), largeur réduite de 280px à 240px
- [x] **Révision du 2026-11-01** : réseaux sociaux de la sidebar réordonnés (mail → Instagram → Twitter, au lieu de Twitter → Instagram → mail) ; icône mail renvoie désormais vers le formulaire de contact (`/a-propos#contact`) plutôt qu'un lien `mailto:`
- [x] **Révision du 2026-11-01** : lightbox — légende repositionnée en bas à droite de la photo sur desktop (`position: absolute`, hors du flux : la photo reste centrée à l'écran, seule la légende déborde), inchangée sous la photo en mobile où sa largeur a été corrigée (`width: 90vw` explicite — `max-width` seul ne suffisait pas, le parent flex réduisait la légende à la largeur de son texte)

**Tests**
- [x] Rendu de la page catégorie (grille de cards, lien vers chaque sous-catégorie)
- [x] Rendu de la nouvelle page sous-catégorie (mosaïque, pas de bannière)
- [x] Sous-catégorie en brouillon : inaccessible par URL directe, absente des listings
- [x] Menu latéral : présence de toutes les catégories/sous-catégories, lien À propos, liens réseaux sociaux
- [x] `sitemap.xml` exclut les sous-catégories brouillon
- [x] Rendu en 4:5 sans déformation sur chaque composant image public (cards, mosaïque, lightbox) — couvre aussi `mosaic_crop_ratio` colspan 2/3 paysage

**Accessibilité**
- [x] Menu latéral : navigation clavier complète, focus visible, `aria-current` sur l'élément actif
- [x] Menu mobile off-canvas : focus trap, fermeture Échap, restitution du focus

**Responsive**
- [x] Menu latéral desktop / off-canvas mobile, breakpoint cohérent avec l'existant (640px)


---

## Axe 9 — Admin : brouillons, mise en avant, couverture de sous-catégorie

*Ajouté le 2026-10-23 — vu le 2026-10-28*

**Fonctionnalités**
- [x] Migration `subcategories` : ajouter `status` (`draft`/`published`, défaut `draft`)
- [x] Migration `subcategories` : ajouter l'attachment `cover` (`has_one_attached :cover`)
- [x] Migration `photos` : ajouter `title` (string) — `description` (text) ajoutée aussi, non prévue initialement, pour l'affichage pleine page (Axe 8)
- [x] Formulaire sous-catégorie : champ « Image de couverture » (même pattern que `CategoryForm`) — aperçu en direct dès le choix du fichier, étendu à `CategoryForm` et à la page À propos par cohérence
- [x] Formulaire sous-catégorie : bouton « Enregistrer comme brouillon » à côté d'« Annuler »
- [x] Badge « Brouillon » sur le formulaire et sur la grille des sous-catégories (même pattern que le badge « Sans couverture » déjà en place)
- [x] Éditeur mosaïque : bouton ★ par photo — fait avec l'Axe 10
- [x] Éditeur mosaïque : champ « Titre » par photo, en plus de l'alt text existant
- [x] ~~Migration `photos` : ajouter `rowspan`~~ — **implémenté différemment** : pas de colonne `rowspan`, le ratio 4:5 est obtenu uniquement en CSS (`grid-column`/`grid-row` dérivés de `colspan`). En revanche, migration `width`/`height` (integer) ajoutée, remplies via l'API Cloudinary (Active Storage ne peut pas analyser les images en local, vips/ImageMagick absents) — sert à détecter l'orientation de la photo source.
- [x] Éditeur mosaïque : les boutons de taille 1/2/3 pilotent désormais la taille du bloc (largeur + hauteur en CSS, pas de colonne dédiée)
- [x] Grille mosaïque : `grid-auto-flow: dense` déjà en place, confirmé fonctionnel après résolution du bug de cache CSS (voir note ci-dessous)
- [x] **Ajout non prévu initialement** : bascule automatique paysage/portrait par tuile (`Photo#landscape?`), une photo paysage en taille 2/3 s'étire en largeur (ratio 8:5 / 12:5) Taille 1 reste toujours 4:5 quelle que soit l'orientation.
- [x] Aperçus admin : couverture sous-catégorie (grille et formulaire) recadrés en 4:5 (ou carré pour la miniature 72×72 du formulaire, volontairement) ; mosaïque en 4:5/8:5/12:5 selon orientation
- [x] Aperçus admin : photo de la page À propos — **conclusion** : reste en miniature carrée 78×78 (pas de recadrage 4:5), cohérent avec toutes les autres miniatures de formulaire (catégories, sous-catégories), volontairement carrées quel que soit le recadrage final (cf. ligne juste au-dessus) ; pas de vue grille séparée pour la page À propos qui justifierait un traitement différent
- [x] Tableau de bord : carte stat « Brouillons en cours » — ajoutée en 4e tuile de `.admin-stats-row`, en plus du compteur par carte catégorie déjà existant (« · N brouillon(s) »)
- [x] Tableau de bord : section « Brouillons en cours » (liste + lien « Reprendre → »)
- [x] Tableau de bord : bouton « + Nouveau brouillon » — même pattern que le select « + Nouvelle sous-catégorie » déjà en place, intégré à la section ci-dessus
- [x] **Ajout non prévu initialement** (29-30/10) : menu de navigation admin (burger), accessible depuis toutes les pages du back-office — ★ Favoris de la home, Toutes les catégories, Brouillons en cours (ancre vers le tableau de bord), À propos ; réutilise `sidebar_controller.js` tel quel (focus trap, Échap, restitution du focus déjà couverts côté public, Axe 8) ; retire en conséquence les boutons « Modifier la page À propos » devenus redondants sur le tableau de bord et `/admin/categories`
- [x] **Ajout non prévu initialement** (30/10) : éditeur mosaïque, bouton ✕ dédié pour refermer le panneau titre/description/texte alternatif — le panneau ouvert recouvrait jusqu'ici le bouton crayon qui l'avait ouvert, aucun moyen de le refermer autrement qu'en rechargeant la page

**Tests**
- [x] Migration `status` : défaut `draft`, transition vers `published`
- [x] Sous-catégorie brouillon : exclue des routes publiques (filtre `.published` ajouté sur `CategoriesController#show`, bug réel trouvé en recette — le filtre n'existait pas du tout avant)
- [x] Bouton ★ : couvert par les tests `Admin::HomeFeaturesController` (création/suppression depuis catégorie, sous-catégorie et photo)
- [x] Tailles 1/2/3 : ratio 4:5 (portrait) ou 8:5/12:5 (paysage) confirmés à l'affichage, vérifiés pixel par pixel via DevTools
- [x] Packing `grid-auto-flow: dense` : trou résolu (`align-self: start` sur les tuiles paysage, qui ne s'étirent plus à la hauteur de leur ligne de grille partagée)

**Accessibilité**
- [x] Alternative clavier au bouton ★ : c'est un lien standard (`link_to`), focusable et activable au clavier (Tab + Entrée) comme n'importe quel lien — champ titre déjà un input standard
- [x] Badge brouillon annoncé correctement par les lecteurs d'écran (pas seulement une couleur) — préfixe « Statut : » caché visuellement (`.visually-hidden`)

**Responsive**
- [x] Tableau de bord, formulaire sous-catégorie et éditeur mosaïque : adaptation mobile cohérente avec l'existant (Axe 5) — vérifié en direct (375px) ; a révélé un vrai bug de grille CSS sur l'éditeur mosaïque (pistes `grid-template-columns` dégénérées à 0px en ≤640px, dû au mélange `aspect-ratio` + spans 1/2/3 + `grid-auto-flow: dense`), corrigé en même temps que l'écran « Favoris de la home » (Axe 10, CSS partagé) : la mosaïque bascule désormais en liste empilée 1 colonne sur mobile


---

## Axe 10 — Page d'accueil : sélection de favoris (catégories, sous-catégories & photos)

*Ajouté le 2026-10-23 — vu le 2026-10-29*

**Fonctionnalités**
- [x] Nouveau modèle `HomeFeature` : association polymorphe `featurable` — **étendue à 3 types** (`Category`, `Subcategory` et `Photo`, et non seulement `Category`/`Photo` comme prévu initialement, à la demande explicite), colonne `position` pour l'ordre d'affichage
- [x] Migration associée + validations — unicité par `featurable` (scope `featurable_type`), `position` auto-assignée à la création (`before_validation`) plutôt qu'une simple présence ; **ajout non prévu** : `colspan` (1/2/3) pour piloter la taille d'affichage, même logique que l'éditeur mosaïque
- [x] `dependent: :destroy` sur `Category`, `Subcategory` et `Photo` : la suppression retire automatiquement le favori associé
- [x] Sur la grille des catégories (admin) : bouton ★
- [x] **Ajout non prévu initialement** : bouton ★ aussi sur les cards de sous-catégories et sur chaque photo de l'éditeur mosaïque (ce dernier point reporté depuis l'Axe 9, implémenté ici)
- [x] Nouvel écran admin « Favoris de la home » : liste ordonnable en glisser-déposer — **réutilise les classes `.admin-mosaic-*` de l'éditeur mosaïque** plutôt qu'une liste ad hoc : mêmes boutons de taille 1/2/3, aperçu recadré selon l'orientation (paysage/portrait), légende (type + nom), compteur de favoris et lien de retour au tableau de bord
- [x] Tableau de bord : raccourci « ★ Favoris de la home »
- [x] Page d'accueil : grille affichant les `HomeFeature` dans l'ordre défini, chaque tuile en ratio 4:5 (pas de bascule paysage/portrait ici, contrairement à l'admin — toutes les tuiles restent en 4:5) — **servie par un nouveau `HomeController#index`** plutôt que `CategoriesController#index`, pour un nommage cohérent avec `AboutController`/`ContactsController` ; `categories#index` (grille de toutes les catégories) est conservée comme page séparée à `/categories`, désormais liée depuis la sidebar sous le libellé « Toutes les catégories » — décision du 2026-10-29, lien ajouté le 2026-10-30
- [x] Lien de chaque tuile : `category_path` pour une `Category` ou une `Subcategory` (vers sa catégorie parente, en l'absence de page sous-catégorie dédiée côté public — Axe 8), route de la catégorie parente de la sous-catégorie de la photo pour un `Photo`

**Tests**
- [x] Création/suppression d'un `HomeFeature` depuis une catégorie, une sous-catégorie et une photo
- [x] Réordonnancement persisté en base
- [x] Rendu de la home : lien catégorie vs lien sous-catégorie selon le type (`HomeControllerTest`)
- [x] Suppression d'une catégorie/sous-catégorie/photo favorite : le favori disparaît proprement (`dependent: :destroy`)

**Accessibilité**
- [x] Alternative clavier au glisser-déposer de l'écran « Favoris de la home » — **pas de nouveaux boutons** (la mosaïque avait justement retiré les boutons monter/descendre par manque de place ET parce que le pattern lui-même n'était pas le bon) : la poignée de glisser-déposer existante devient un bouton focusable, Flèche haut/bas la déplace d'une position, zone aria-live pour annoncer le changement

**Responsive**
- [x] Vérifié en direct (375px) sur « Favoris de la home » — a révélé le même bug de grille CSS que l'éditeur mosaïque (Axe 9, ci-dessus), corrigé pour les deux écrans (CSS partagé)

---

## Axe 11 — Qualité & couverture globale

- [x] Mesurer la couverture de tests réelle (SimpleCov), combler les trous identifiés — fait le 2026-12-11 : SimpleCov installé (`group :test` du Gemfile), rapport dans `coverage/index.html` (non committé, `/coverage` dans `.gitignore`), aucun seuil minimum imposé pour l'instant (à revoir une fois le chiffre stabilisé). Partant de 92.96 %, trous réels comblés : `Photo#landscape?`/`#mosaic_crop_ratio` n'étaient testés que via `Subcategory` (chemin différent du concern, `refresh: true`) et jamais directement sur `Photo` ; `PhotosHelper#photo_lightbox_url` et `PasswordsMailer#reset` n'avaient aucun test dédié ; `PagesController` (+ sa vue) était du code mort depuis l'introduction de `HomeController` (aucune route, texte par défaut du générateur jamais personnalisé) — supprimé plutôt que testé. Couverture finale : 94.69 %. Trous restants, documentés plutôt que forcés : `ApplicationCable::Channel`/`Connection` et `ApplicationJob` (boilerplate Rails sans logique propre — Connection reste nécessaire à Turbo Stream même sans broadcast explicite dans le code) ; les appels `Cloudinary::Api.resource` dans `OrientationTrackable#fetch_cloudinary_dimensions` (court-circuités par construction en test, le service `:test` d'Active Storage ne répond pas à `public_id` — les mocker demanderait une infra de simulation d'API absente du projet, pour un gain marginal)
- [x] Vérifier qu'aucune route admin n'est accessible sans authentification — confirmé le 2026-12-11 : toutes les routes du namespace `admin` passent par `Admin::BaseController` (concern `Authentication`, `before_action :require_authentication`), aucun contrôleur admin n'appelle `allow_unauthenticated_access` ; test de non-régression ajouté, qui parcourt les routes réellement déclarées plutôt qu'une liste figée à la main (`test/integration/admin_authentication_test.rb`)
- [x] Revue de sécurité générale (paramètres filtrés, protection CSRF) — confirmé le 2026-12-11 : CSRF actif par défaut (`protect_from_forgery with: :exception`, hérité de `config.load_defaults 7.0`), aucune occurrence de `permit!`/`to_unsafe_h` dans le code ; chaque `create`/`update` passe par `params.require(...).permit(...)`, sauf `colspan` (`Admin::PhotosController`/`Admin::HomeFeaturesController`) qui assigne un seul attribut nommé directement (pas de mass assignment possible) sans vérifier le retour de `.update` — la validation modèle (`inclusion: 1..3`) bloque toute valeur invalide, échec silencieux sans conséquence de sécurité, noté pour référence future


---

## Axe 12 — Préparation au déploiement

- [ ] Choix définitif de l'hébergement (VPS + Kamal vs PaaS)
- [ ] Base de données de production : démarrer sur Neon (plan gratuit) tant que le trafic reste faible ; bascule vers le plan Launch (pay-as-you-go, PITR 7 jours) déclenchée par un critère concret — juste avant de partager l'URL avec le client, ou dès que perdre des données au-delà de 6h devient risqué — pas un abonnement payant dès le premier jour (Crunchy Bridge en plan B si le comportement à l'usage ne convient pas)
- [ ] Configuration production réelle : domaine, `force_ssl`, `RAILS_MASTER_KEY`, clés Cloudinary
- [ ] Vérifier headers anti-hotlink et CSP avec le vrai domaine
- [x] Mise en place du CI via GitHub Actions — fait le 2026-12-15 : deux jobs (`test` et `system_test`), Postgres en service container, exécution automatique de `bin/rails test` + `bin/rails test:system` sur chaque push/PR vers `master` (pas de script `bin/ci` séparé, le workflow appelle directement ces commandes). Le tout premier run a révélé trois choses réelles, jamais détectées faute d'avoir relancé `rails test:system` depuis plusieurs fonctionnalités : une incompatibilité Capybara/Chrome récent (CDP `Storage.clearDataForOrigin origin: '*'` rejeté par Chrome 158+, contournée par un monkeypatch documenté dans `test/application_system_test_case.rb`), un vrai manque d'accessibilité sur l'éditeur Trix de la page À propos (corrigé), et un vrai bug de piège de focus clavier dans le lightbox introduit en masquant les flèches (corrigé) — en plus de 3 tests devenus obsolètes, mis à jour pour refléter des comportements déjà voulus
- [ ] Conformité légale française : mentions légales, politique de confidentialité (RGPD, collecte email via contact)
- [x] Protection anti-abus sur les endpoints publics sensibles — fait le 2026-12-15 : la connexion admin l'avait déjà via le mécanisme natif `rate_limit` de Rails 8 (`SessionsController`, 10 tentatives / 3 min) ; même mécanisme ajouté sur `ContactsController` (5 soumissions / 10 min) plutôt que d'introduire la gem `Rack::Attack` pour un seul endpoint restant — store de cache dédié (`ActiveSupport::Cache::MemoryStore`), indépendant du `:null_store` de l'environnement de test et du cache global de l'app (pas encore configuré pour la prod), ce qui permet de tester réellement le déclenchement de la limite


---

## Axe 13 — Mise en production

- [ ] Premier déploiement
- [ ] Smoke tests manuels en conditions réelles (incluant vérif a11y et protection images)
- [ ] Sauvegardes de base de données automatiques et récurrentes (pas ponctuelles)
- [ ] Monitoring d'erreurs en production (Sentry ou Honeybadger)


---

## Roadmap V2 — Améliorations futures

- [ ] **Gestion des messages de contact**
  - [ ] Persistance : migration + modèle `Contact` en ActiveRecord (`read_at`, `archived_at`) — actuellement un simple objet de formulaire, rien n'est stocké
  - [ ] `ContactsController` : enregistrer le message en base en plus de l'envoi mail
  - [ ] Page "Messages de contact" en admin (liste, non lus mis en évidence, répondre par mail, archiver) — maquette déjà validée (`ContactMessages.dc.html` + `ContactMessagesMobile.dc.html`)
  - [ ] Réactiver, sur le tableau de bord (Axe 5), le bloc "derniers messages" et le badge non-lus, omis en V1
  - [ ] Tests : modèle (persistance, statut), contrôleur (message enregistré + mail envoyé), marquer lu/archiver

- [x] ~~Orientation portrait pour la mosaïque~~ — **remplacé, voir Axe 9** : la contrainte 4:5 imposée sur toutes les photos du site (2026-10-23) réactive la colonne `rowspan` envisagée ici, mais sans le choix exclusif paysage/portrait prévu en septembre — chaque tuile est désormais scalée en bloc N×N (`colspan` = `rowspan`), ce qui garde toujours le ratio 4:5 sans bascule globale à gérer.
