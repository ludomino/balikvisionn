import { Controller } from "@hotwired/stimulus"

// Avant : aucune vue plein écran / Après : ouverture, navigation clavier + flèches, focus piégé pour l'a11y
export default class extends Controller {
  static targets = ["overlay", "image", "photo", "caption", "title", "description", "counter", "close"]
  static values = { photos: Array, index: Number }

  // CI (Axe 12) : querySelectorAll ignore le CSS -- un bouton flèche masque
  // (display:none sur son parent .lightbox-controls, cf. retour du 15/12)
  // restait quand meme compte comme "dernier bouton" du piege de focus, qui
  // ne pouvait alors plus jamais se declencher (un element display:none ne
  // peut pas recevoir le focus, document.activeElement ne l'egalait donc
  // jamais) -- Tab s'echappait entierement de la fenetre modale. offsetParent
  // vaut null des qu'un ancetre est display:none (contrairement a
  // getComputedStyle, qui ne regarde que l'element lui-meme) : c'est le test
  // standard pour "reellement affiche et focusable".
  get focusableElements() {
    return Array.from(this.overlayTarget.querySelectorAll("button")).filter(
      (button) => button.offsetParent !== null
    )
  }

  open(event) {
    this.lastFocusedElement = event.currentTarget
    this.indexValue = parseInt(event.params.index, 10)
    this.overlayTarget.classList.add("is-open")
    // Avant : seul body passait en overflow:hidden / Apres : html aussi --
    // sur ce layout (body a max-width + margin: 0 auto), c'est html qui
    // porte le scroll de la page ; bloquer body seul laissait un scroll
    // residuel derriere la photo en plein ecran (retour client 11/12).
    document.documentElement.style.overflow = "hidden"
    document.body.style.overflow = "hidden"
    this.showCurrentPhoto()
    // Avant : focus sur l'overlay lui-même / Après : focus direct sur le premier bouton, cohérent avec le piège de focus dès la première touche Tab
    this.focusableElements[0].focus()

    // Redimensionner la fenêtre peut changer la place disponible pour la légende et pour la photo
    this.resizeListener = () => {
      this.adjustCaptionWidth()
      this.adjustPhotoHeight()
    }
    window.addEventListener("resize", this.resizeListener)
  }

  close() {
    this.overlayTarget.classList.remove("is-open")
    document.documentElement.style.overflow = ""
    document.body.style.overflow = ""
    if (this.lastFocusedElement) this.lastFocusedElement.focus()

    if (this.resizeListener) {
      window.removeEventListener("resize", this.resizeListener)
      this.resizeListener = null
    }
  }

  next() {
    this.indexValue = (this.indexValue + 1) % this.photosValue.length
    this.showCurrentPhoto()
  }

  previous() {
    this.indexValue = (this.indexValue - 1 + this.photosValue.length) % this.photosValue.length
    this.showCurrentPhoto()
  }

  // Avant : navigation clavier/souris uniquement, aucun geste tactile / Après :
  // swipe horizontal (seuil 50px, on ignore un geste surtout vertical pour ne
  // pas interférer avec un défilement accidentel)
  touchStart(event) {
    this.touchStartX = event.changedTouches[0].clientX
    this.touchStartY = event.changedTouches[0].clientY
  }

  touchEnd(event) {
    if (this.touchStartX === undefined) return

    const deltaX = event.changedTouches[0].clientX - this.touchStartX
    const deltaY = event.changedTouches[0].clientY - this.touchStartY
    const SWIPE_THRESHOLD = 50

    if (Math.abs(deltaX) > SWIPE_THRESHOLD && Math.abs(deltaX) > Math.abs(deltaY)) {
      deltaX < 0 ? this.next() : this.previous()
    }

    this.touchStartX = undefined
    this.touchStartY = undefined
  }

  showCurrentPhoto() {
    const photo = this.photosValue[this.indexValue]
    this.imageTarget.src = photo.url
    this.imageTarget.alt = photo.alt
    this.photoTarget.classList.toggle("is-landscape", Boolean(photo.landscape))

    const hasTitle = Boolean(photo.title)
    const hasDescription = Boolean(photo.description)

    this.titleTarget.textContent = photo.title || ""
    this.titleTarget.hidden = !hasTitle
    this.descriptionTarget.textContent = photo.description || ""
    this.descriptionTarget.hidden = !hasDescription
    this.captionTarget.hidden = !hasTitle && !hasDescription

    this.counterTarget.textContent = `${this.indexValue + 1} / ${this.photosValue.length}`

    // Retour client : une photo large (paysage) combinee a une description
    // longue pouvait deborder hors ecran -- la largeur finale de la photo ne
    // se connait qu'une fois chargee (depend de son ratio naturel), d'ou
    // l'attente du chargement avant de mesurer la place reellement disponible.
    this.imageTarget.onload = () => {
      this.adjustCaptionWidth()
      this.adjustPhotoHeight()
    }
    if (this.imageTarget.complete) {
      this.adjustCaptionWidth()
      this.adjustPhotoHeight()
    }
  }

  // Retour client (15/12) : agrandit la photo en plein ecran en calculant la
  // place reellement disponible (meme logique que adjustCaptionWidth) plutot
  // qu'un pourcentage fixe de la hauteur d'ecran -- verifie en direct qu'une
  // valeur fixe (ex. 82vh) chevauchait le bouton fermer sur une fenetre plus
  // basse (~760px de haut). La photo reste centree verticalement (cf. CSS) --
  // seul le bouton fermer impose une marge desormais, les fleches/compteur
  // etant masques (cf. CSS) : cette marge s'applique de la meme facon en haut
  // et en bas pour garder un centrage visuellement equilibre (un ancrage en
  // haut, essaye puis retire, laissait un grand vide injustifie en haut).
  //
  // Deux bugs trouves en verifiant en direct avant de livrer :
  // - Sur les photos PAYSAGE, la feuille de style garde "max-height: 75vh"
  //   (en plus de "height: auto") -- un "height" en inline ne l'ecrase pas,
  //   ce plafond reste actif et empechait ces photos de grandir du tout.
  //   Il faut aussi ecraser "max-height" en inline.
  // - Sur MOBILE, la legende est SOUS la photo (dans le flux), pas a cote --
  //   agrandir la photo au maximum ne laisse alors plus de place pour elle,
  //   qui serait coupee en bas d'ecran (aucun scroll possible, cf. retour
  //   client du 11/12). Cette fonction ne doit donc s'appliquer qu'en
  //   desktop, comme adjustCaptionWidth le fait deja pour la meme raison.
  adjustPhotoHeight() {
    if (window.innerWidth <= 640) {
      // Mobile : on laisse la feuille de style gerer (75vh, deja dimensionne
      // pour laisser la place a la legende en dessous, cf. retour du 11/12).
      this.imageTarget.style.removeProperty("height")
      this.imageTarget.style.removeProperty("max-height")
      return
    }

    // Retour client (15/12) : marge plus petite pour le portrait -- verifie en
    // direct qu'un portrait, toujours nettement plus etroit que l'ecran (sa
    // largeur suit son ratio 4/5), ne s'approche jamais du bouton fermer
    // horizontalement, contrairement au paysage (largeur quasi libre, cf.
    // commentaire ci-dessus : chevauchement reel constate a marge reduite).
    const isLandscape = this.photoTarget.classList.contains("is-landscape")
    const CLOSE_GUTTER = isLandscape ? 20 : 8   // applique symetriquement en haut ET en bas
    const MIN_HEIGHT = 300    // en dessous, la photo serait ridiculement petite -- fenetre quasi inutilisable de toute facon

    const closeBottom = this.closeTarget.getBoundingClientRect().bottom
    const requiredMargin = closeBottom + CLOSE_GUTTER
    const available = Math.max(window.innerHeight - requiredMargin * 2, MIN_HEIGHT)

    // "height" ET "max-height" en inline (et pas l'un ou l'autre) : le CSS de
    // base fixe "height" pour le portrait mais "max-height" pour le paysage
    // -- un seul des deux ne suffit pas a couvrir les deux cas (verifie en
    // direct). aspect-ratio/object-fit restent actifs et recalculent la
    // largeur en consequence.
    this.imageTarget.style.height = `${available}px`
    this.imageTarget.style.maxHeight = `${available}px`
  }

  // Ajuste la largeur max de la legende (ou la fait passer sous la photo en
  // dernier recours) selon la place reellement disponible a droite de la
  // photo -- evite qu'une description longue deborde hors ecran sans pour
  // autant deplacer la legende dans les cas, tres majoritaires, ou elle a
  // largement la place (cf. retour du 11/12 : un premier essai deplacait la
  // legende pour TOUTE photo paysage, meme quand il y avait largement la place).
  adjustCaptionWidth() {
    if (window.innerWidth <= 640) {
      // Mobile : la legende est deja sous la photo via son propre CSS, rien a calculer.
      this.photoTarget.classList.remove("caption-below")
      this.captionTarget.style.removeProperty("max-width")
      return
    }

    const CAPTION_MARGIN = 32  // .lightbox-caption { margin-left: 32px }
    const SCREEN_GUTTER = 20   // marge minimale gardee avant le bord de l'ecran
    const DEFAULT_MAX_WIDTH = 280
    const MIN_USABLE_WIDTH = 120 // en dessous, le texte wrapperait mot par mot -- illisible

    // Le bord droit de l'image elle-meme, pas de .lightbox-photo (qui
    // s'elargirait a la largeur de la legende une fois celle-ci passee en
    // 90vw, faussant la mesure a la prochaine photo -- piege rencontre en
    // verifiant ce correctif en direct avant de l'livrer).
    const imageRight = this.imageTarget.getBoundingClientRect().right
    const available = window.innerWidth - imageRight - CAPTION_MARGIN - SCREEN_GUTTER

    if (available < MIN_USABLE_WIDTH) {
      this.photoTarget.classList.add("caption-below")
      this.captionTarget.style.removeProperty("max-width")
    } else {
      this.photoTarget.classList.remove("caption-below")
      this.captionTarget.style.maxWidth = `${Math.min(DEFAULT_MAX_WIDTH, available)}px`
    }
  }

  // Avant : Tab pouvait sortir de la modale / Après : Tab boucle entre les boutons de l'overlay, Shift+Tab dans l'autre sens
  trapFocus(event) {
    const elements = this.focusableElements
    const first = elements[0]
    const last = elements[elements.length - 1]

    if (event.shiftKey && document.activeElement === first) {
      event.preventDefault()
      last.focus()
    } else if (!event.shiftKey && document.activeElement === last) {
      event.preventDefault()
      first.focus()
    }
  }
}
