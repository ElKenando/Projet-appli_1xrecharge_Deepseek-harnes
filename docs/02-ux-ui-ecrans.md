# Section 2 — Parcours UX/UI & structure des écrans

> Version 1.0 · Étape 1/3 · Application mobile de guichet numérique 1xBet (Mobcash)

---

## 2.1 Architecture de l'information & navigation

**Navigation principale : barre d'onglets basse (Bottom Navigation) à 5 entrées.**

```
┌─────────────────────────────────────────────┐
│                                             │
│   (contenu de l'écran actif)                │
│                                             │
│                                             │
├─────────────────────────────────────────────┤
│  🏠 Accueil │ 🎁 Promo │ 🎫 Coupons │ 💼 Business │ 🕘 Historique │
└─────────────────────────────────────────────┘
```

| Onglet | Icône | Contenu principal | Rôle |
|--------|-------|-------------------|------|
| **Accueil** | maison | Dépôt/Retrait, solde, carrousel pub, À la Une, historique récent | Hub d'action principal |
| **Promotion** | cadeau | Offres actives, conditions, CTA | Engagement / conversion |
| **Coupons** | ticket | Consultation, gestion, vérification, partage | Fidélisation |
| **Business** | mallette | Partenaires, affiliation, revendeurs | Croissance du réseau |
| **Historique** | horloge | Transactions filtrables + reçus | Confiance / traçabilité |

**Hiérarchie de navigation (arbre) :**

```
App
├── Onboarding / Connexion (PIN + OTP + biométrie)
├── Accueil
│   ├── Dépôt            (parcours guidé 5 étapes)
│   ├── Retrait          (parcours guidé 5 étapes)
│   ├── Carrousel pub    (lien externe / écran interne)
│   ├── À la Une         (détail offre)
│   ├── Historique récent (→ Historique filtré)
│   └── Profil / Paramètres (langue, sécurité, notifications)
├── Promotion
├── Coupons
│   ├── Détail coupon / QR
│   ├── Vérification coupon
│   └── Partage
├── Business
└── Historique
    └── Détail transaction → Reçu (téléchargement / partage)
```

---

## 2.2 Design System (tokens)

L'identité visuelle reprend les codes 1xBet (bleu profond, accent chaud) avec une rigueur **fintech** : confiance, lisibilité, hiérarchie claire.

### 2.2.1 Couleurs

| Token | Valeur | Usage |
|-------|--------|-------|
| `--color-primary` | `#1B4B9B` (bleu 1xBet) | Actions principales, en-têtes |
| `--color-primary-contrast` | `#FFFFFF` | Texte sur primary |
| `--color-accent` | `#F5A623` (ambre) | Dépôt (entrée d'argent) |
| `--color-accent-2` | `#E53935` | Retrait / erreurs / soldes négatifs |
| `--color-success` | `#2E7D32` | Statut « validé » |
| `--color-warning` | `#F9A825` | Statut « en attente » |
| `--color-error` | `#C62828` | Statut « échoué » / erreurs |
| `--color-surface` | `#FFFFFF` | Cartes, fonds élevés |
| `--color-background` | `#F4F6FA` | Fond d'écran |
| `--color-text` | `#10203A` | Texte principal |
| `--color-text-muted` | `#5C6B84` | Texte secondaire |

> Contraintes d'accessibilité : contraste ≥ **4.5:1** texte normal, ≥ **3:1** gros texte/UI. Les statuts ne reposent **jamais** sur la couleur seule (icône + libellé).

### 2.2.2 Typographie

| Rôle | Police | Taille / graisse |
|------|--------|------------------|
| Display (montant solde) | Inter / SF Pro | 32–40 · SemiBold, chiffres tabulaires |
| Titre | Inter | 20 · Bold |
| Sous-titre | Inter | 16 · SemiBold |
| Corps | Inter | 14 · Regular |
| Légende / helper | Inter | 12 · Regular, muted |

> Les **montants** utilisent des chiffres tabulaires (monospace) pour un alignement stable, séparateur de milliers et symbole `FCFA` / `XOF`.

### 2.2.3 Espacements, rayons, élévations, mouvement

| Token | Valeur |
|-------|--------|
| Grille d'espacement | base `4px` : `4/8/12/16/20/24/32/48` |
| Rayon carte | `12px` · rayon bouton `12px` · rayon champ `8px` |
| Élévation | ombres douces `0 2 8 rgba(16,32,58,.08)` |
| Motion | transitions `150–250ms`, easing `ease-out` ; pas d'animations > 500 ms |

### 2.2.4 Composants réutilisables

`AppBar` · `BottomNav` · `PrimaryButton` · `SecondaryButton` · `AmountCard` · `TransactionRow` · `StatusChip` · `CarouselBanner` · `FeaturedOfferCard` · `CouponCard` · `Sheet/Modal` · `TextFieldValidated` · `SkeletonLoader` · `Toast` · `EmptyState` · `ErrorState` · `ReceiptView`.

---

## 2.3 Écran d'accueil (Hub principal)

### 2.3.1 En-tête supérieur (spécification complémentaire)

- **Sélecteur de langue instantané** : `🌐 FR ▾` (ou icône langue) — bascule de langue **instantanée** without redémarrage (cf. §2.10). Le sélecteur est **extensible** : les langues FR / EN sont fournies ; d'autres locales peuvent être ajoutées facilement via fichiers de traduction i18n (voir §2.10.1).
- **Badge de statut de service/connexion** : indicateur discret (ex. point vert « Opérationnelle » / point ambre « Maintenance » / point rouge « Hors ligne ») dans l'en-tête, alimenté par un `GET /v1/health` du BFF (ou le dernier état de connexion connu). Ce badge s'adapte en temps réel (connexion réseau, statut des passerelles, maintenance).
- **Accès rapide au profil/sécurité** : icône profil dans l'en-tête → écrans profil (identité du caissier, sécurité : changement de PIN, gestion des sessions, statut de l'appareil, logs de sécurité).

### 2.3.2 Wireframe

```
┌────────────────────────────────────────────────────┐
│  👤 Agent Nom   1 250 000 FCFA ▾  [● opérationnelle] │   ← header (profil, langue, badge de statut)
├────────────────────────────────────────────────────┤
│  ╔══════════════════════════════════════════════╗ │
│  ║  💰 DÉPÔT      (Flooz · Tmoney · Pispi)   ║ │   ← actions principales
│  ║  💸 RETRAIT    (Flooz · Tmoney · Pispi)   ║ │      deux boutons larges,
│  ║  "Le client verse"   "Le client reçoit"   ║ │      très contrastés, immédiatement
│  ╚══════════════════════════════════════════════╝ │      visibles au-dessus de la ligne de
├────────────────────────────────────────────────────┤      flottaison (les blocs carrousel et
│  ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓  │      « À la Une » viennent après)
│  ▓▓  [ Bannière promo 1 — CTA ]   ● ○ ○      (auto-scroll, pause au toucher,
│  ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓      indicateurs de pagination)
├────────────────────────────────────────────────────┤
│  ⭐ À la Une                         Voir tout ›│   ← cartes éditoriales mises en avant
├────────────────────────────────────────────────────┤
│  🕘 Dernières transactions                ›   ← historique récent
└────────────────────────────────────────────────────┘
```

### 2.3.3 Détails des zones de l'accueil

- **Zone de publicité défilante (carrousel horizontal fluide)** :
  - Données dynamiques du back-office : `GET /v1/content/banners` (visuel, titre court, action interne ou lien externe).
  - Comportement : **auto-défilement** (intervalle configurable, pause au toucher), **swipe manuel**, **indicateurs de pagination** (points indicateurs), pas de saut forcé.
  - Règles (détaillées §2.5.1) : liens externes → navigateur in-app ; liens internes → navigation profonde ; fallback si image absente ; tracking d'impression/clic (anonymisé).

- **Actions principales — Dépôt & Retrait** :
  - Deux boutons **larges** et très contrastés (Dépôt accent ambre, Retrait accent rouge), **immédiatement visibles au-dessus de la ligne de flottaison** (carrousel pub et zone À la Une viennent en dessous).
  - Icônes distinctes (ex. 📥 pour Dépôt, 📤 pour Retrait) et **indication rapide des méthodes disponibles** : sous chaque bouton, petit texte ou badge « via Flooz · Tmoney · Pispi » (moyens disponibles selon `GET /v1/payment-methods`).
  - Chaque bouton ouvre le parcours Dépôt/Retrait (cf. §2.4).

- **Zone d'annonce d'offres à la Une** :
  - Cartes éditoriales mises en avant (actualités du guichet, opérations spéciales, guides rapides, avantages clients).
  - Cartes horizontales (`FeaturedOfferCard`) : visuel + titre + sous-titre + CTA ; scroll horizontal ; tap → détail (ou page Promotion filtrée).

### 2.3.4 Comportements complémentaires

- **Solde caisse** : rafraîchi via Mobcash à l'ouverture + pull-to-refresh ; masqué d'un clic (icône œil) pour la discrétion.
- **Badge de statut de service/connexion** : alimenté par le backend (healthy / maintenance / offline) ; le re-bascule automatiquement si le statut change (polling léger ou push de l'API Gateway).
- **Cloche de notifications** : badge de compteur, liste des alertes (transaction terminée, offre, maintenance d'un moyen).

---

## 2.4 Parcours Dépôt & Retrait (guided flow, 4 étapes)

Les deux parcours partagent la même mécanique, avec un sens opposé (encaisser vs décaisser).

### 2.4.1 Étapes du parcours (version 4 étapes)

| # | Étape | Dépôt | Retrait |
|---|-------|-------|---------|
| 1 | **Saisie & sélection** | Choix du sens, saisie identifiant client/joueur, sélection Flooz/Tmoney/Pispi, saisie montant, numéro/référence si requis | idem |
| 2 | **Récapitulatif transparent** | Montant saisi, frais éventuels, montant net crédité, limites applicables | Montant saisi, frais, montant net reçu, limites |
| 3 | **Confirmation sécurisée** | Validation par PIN applicatif ou biométrie, génération clé d'idempotence avant envoi | idem |
| 4 | **Écran de suivi & reçu instantané** | Statut en cours/validé, référence unique, horodatage, partage (image/PDF/texte), accès direct Historique | idem |

### 2.4.2 Détail des écrans

**Étape 1 — Saisie & sélection**
```
┌───────────────────────────────┐
│  ←  Dépôt            1 / 4    │   ← indicateur de progression
│  Identifiant joueur 1xBet     │
│  ┌───────────────────────────┐│
│  │  Numéro de compte (8 ch.) ││   ← input masqué/mono
│  └───────────────────────────┘│
│  ✓ Compte vérifié — « Client A »│  ← résultat Mobcash (nom masqué)
│                               │
│  Moyen : [ Flooz  ][ Tmoney ][ Pispi ] │  ← sélection visible
│  ┌───────────────────────────┐│
│  │  Montant  25 000  FCFA   ││   ← clavier numérique, chiffres tabulaires
│  └───────────────────────────┘│
│  Numéro client : [__________] │  ← si requis par le moyen
│                               │
│  [   Continuer   ]            │
└───────────────────────────────┘
```
- La **vérification est côté BFF** (Mobcash) : l'app ne peut pas forger un statut.
- Erreurs : `Joueur introuvable`, `Compte suspendu`, `Vérification indisponible`.
- La liste des moyens provient de `GET /v1/payment-methods` (déjà filtrée) ; un moyen en `DEGRADED/OFF` est affiché **grisé** avec la raison (« maintenance »), conformément au circuit breaker (§1.5.4).

**Étape 2 — Récapitulatif transparent**
```
┌───────────────────────────────┐
│  ←  Dépôt            2 / 4    │
│  Compte : 12345678            │
│  Moyen  : Flooz · 90 123 4567 │
│                               │
│  Montant        25 000 FCFA   │
│  Frais             −500 FCFA  │   ← affichage explicite
│  ──────────────────────────── │
│  Net crédité    24 500 FCFA   │   ← montant réellement crédité
│  Limite restante 475 000 FCFA │
│                               │
│  [   Confirmer le dépôt   ]   │
└───────────────────────────────┘
```
- **Transparence des frais** : le client voit toujours le net. Aucun frais caché.
- Un changement de frais entre l'étape 1 et 2 est **re-détecté** et re-demandé confirmation (re-quote).

**Étape 3 — Confirmation sécurisée**
```
┌───────────────────────────────┐
│  Confirmation sécurisée       │
│  Entrez votre PIN / Empreinte │
│  ┌─●─●─●─●─┐                  │   ← PIN applicatif ou biométrie
│  └─────────┘                  │
│  [   Valider   ]              │
│                               │
│  ... traitement (spinner) ... │
└───────────────────────────────┘
```
- Génération de la **clé d'idempotence** côté app avant l'envoi (voir §5.2).

**Étape 4 — Écran de suivi & reçu instantané**
```
┌───────────────────────────────┐
│  ✅ Dépôt réussi              │
│  Réf : TX-20261202-000123     │
│  02/12/2026 14:32:15          │
│  Net crédité : 24 500 FCFA    │
│                               │
│  [ Télécharger le reçu ]      │   ← image / PDF / texte
│  [ Partager ]                 │   ← feuille de partage native
│  [ Voir l'Historique ]        │   ← accès direct page Historique
│  [ Terminer ]                 │
└───────────────────────────────┘
```

### 2.4.3 États du parcours (toutes les issues possibles)

| État | Représentation | Action utilisateur |
|------|----------------|--------------------|
| `PENDING` | spinner + « Transaction en cours… ne fermez pas » | attendre (polling BFF) |
| `TIMEOUT` | « Statut en cours de vérification » + référence | le reçu arrivera via notification/réconciliation |
| `FAILED` | message clair + motif + référence | « Réessayer » (réutilise l'`Idempotency-Key`) |
| `SUCCEEDED` | reçu + statut vert | télécharger / partager |
| Hors-ligne | bannière « Hors connexion » ; actions désactivées, données en cache | reprise auto à la reconnexion |

---

## 2.5 Carrousel publicitaire & zone « À la Une »

### 2.5.1 Carrousel de publicité
- **Source dynamique** : `GET /v1/content/banners` (visuels, ordre, CTA, lien profond ou URL externe).
- **Rendu** : `PageView` auto-défilant (intervalle ~5 s), pause au toucher, pagination (points), swipe manuel.
- **Règles** :
  - Liens **externes** ouverts en navigateur in-app (WebView sandboxée) ; liens **internes** en navigation profonde.
  - Fallback si image absente (placeholder) ; préchargement et mise en cache (offline).
  - Tracking d'impression et de clic (anonymisé) pour le back-office.

### 2.5.2 Zone « À la Une »
- Cartes horizontales (`FeaturedOfferCard`) : visuel + titre + sous-titre + CTA.
- Types : bonus agent, temps forts sportifs, nouvelles offres, alertes.
- Tap → écran de détail (ou page Promotion filtrée).

---

## 2.6 Page Promotion

```
┌───────────────────────────────┐
│  🎁 Promotions                │
│  [ Toutes │ Bonus │ Temps fort ] ← filtres par onglet/chip
├───────────────────────────────┤
│  ┌───────────────────────────┐│
│  │ [img] +100% premier dépôt ││   ← carte offre active
│  │ Conditions · jusqu'au 31/12││
│  │ [ Profiter ]              ││
│  └───────────────────────────┘│
│  ┌───────────────────────────┐│
│  │ [img] Cashback retraits   ││
│  │ ... [ Voir conditions ]   ││
│  └───────────────────────────┘│
│  ...                          │
└───────────────────────────────┘
```
- Liste structurée des offres **actives**, avec **conditions complètes** (éligibilité, validité, plafond) en détail dépliable.
- CTA contextuel : « Profiter » (déclenche un dépôt pré-rempli) ou « Voir conditions ».

---

## 2.7 Page Coupons

```
┌───────────────────────────────┐
│  🎫 Coupons          [ + ]    │   ← ajouter/gérer
│  [ Mes coupons │ Vérifier ]   │   ← segments
├───────────────────────────────┤
│  ┌───────────────────────────┐│
│  │ 💳 Code : 1XB-2026-XYZ    ││   ← coupon card
│  │ Statut : Actif · Exp 31/12││
│  │ [ Afficher QR ] [ Partager ]│
│  └───────────────────────────┘│
│  ┌───────────────────────────┐│
│  │ 🔍 Vérification coupon     ││
│  │ [ scanner / saisir code ] ││
│  └───────────────────────────┘│
└───────────────────────────────┘
```
- **Consultation** : liste des coupons de l'agent (statut, validité).
- **Gestion** : ajout/enregistrement selon les règles du back-office Mobcash (émetteur : agent).
- **Vérification** : scan QR ou saisie du code → le BFF valide auprès de Mobcash et renvoie le résultat (valide/expiré/déjà utilisé).
- **Partage** : feuille de partage native (QR + lien + texte).

---

## 2.8 Page Business

```
┌───────────────────────────────┐
│  💼 Business                  │
│  ┌───────────────────────────┐│
│  │ 🤝 Programme affiliation   ││   ← apporteurs / sous-agents
│  │ Gagnez en parrainant …     ││
│  │ [ En savoir plus ]         ││
│  └───────────────────────────┘│
│  ┌───────────────────────────┐│
│  │ 📈 Mon réseau  (12 actifs) ││   ← revendeurs/clients réguliers
│  │ Revenus / statistiques     ││
│  └───────────────────────────┘│
│  ┌───────────────────────────┐│
│  │ 🛎 Services dédiés         ││   ← clients réguliers/revendeurs
│  └───────────────────────────┘│
└───────────────────────────────┘
```
- Espace partenaires/affiliation/apporteurs et services pour clients réguliers/revendeurs.
- Contenu et éligibilité pilotés par le back-office (Mobcash/BFF) ; aucun montant d'argent manipulé directement ici — redirection vers Dépôt/Retrait.

---

## 2.9 Page Historique

```
┌───────────────────────────────┐
│  🕘 Historique                │
│  [ Tous │ Dépôt │ Retrait ]    │   ← filtres par type
│  [ 📅 Période ] [ 🔎 Recherche ]│  ← filtre date + recherche
│  [ Flooz ] [ Tmoney ] [ Pispi ] │  ← filtre par moyen de paiement
├───────────────────────────────┤
│  Dépôt  Flooz      25 000  ✓   │
│  02/12/2026 14:32 · TX-…000123│
│  Retrait Tmoney    10 000  ⏳  │
│  02/12/2026 13:05 · TX-…000122│
│  Dépôt  Pispi       5 000  ✗   │
│  01/12/2026 09:11 · TX-…000120│
└───────────────────────────────┘
```
- **Filtres** : type (Tous/Dépôt/Retrait), période (aujourd'hui, 7 j, 30 j, personnalisée), recherche (référence / numéro / montant), **moyen de paiement** (Flooz / Tmoney / Pispi).
- **Statuts en temps réel** : `✓ validé` (vert), `⏳ en attente` (ambre), `✗ échoué` (rouge), `⟳ en vérification` (gris).
- Chaque ligne : date/heure, montant, référence, moyen. Tap → **détail + reçu**.
- **Reçu** : vue PDF/image avec toutes les données, boutons **Télécharger** et **Partager** (feuille de partage native).
- Pagination infinie + pull-to-refresh ; états vide/erreur dédiés.

---

## 2.10 Multilingue / i18n

- **Français par défaut**, **Anglais** inclus, extensible sans code.

### 2.10.1 Fichiers de traduction (Flutter — format `arb`)

```
lib/l10n/
  app_fr.arb        ← français (défaut)
  app_en.arb        ← anglais
  app_es.arb        ← ajout futur : suffit d'ajouter ce fichier + une ligne de config
```

`app_fr.arb` :
```json
{
  "@@locale": "fr",
  "home_deposit": "Dépôt",
  "home_withdraw": "Retrait",
  "tx_status_succeeded": "Validé",
  "tx_status_pending": "En attente",
  "receipt_net_credited": "Net crédité",
  "currency_xof": "FCFA"
}
```

`app_en.arb` :
```json
{
  "@@locale": "en",
  "home_deposit": "Deposit",
  "home_withdraw": "Withdrawal",
  "tx_status_succeeded": "Succeeded",
  "tx_status_pending": "Pending",
  "receipt_net_credited": "Net credited",
  "currency_xof": "XOF"
}
```

### 2.10.2 Comportement du sélecteur

- Sélecteur dans le header de l'Accueil (`🌐 FR ▾`) : bottom-sheet listant les langues disponibles.
- La sélection déclenche un **rebuild immédiat** de toute l'UI via le `Locale` de `MaterialApp` (aucun redémarrage).
- Persistance locale (`SharedPreferences`/`flutter_secure_storage`), et le **serveur** reçoit la locale pour les messages transactionnels (SMS/notifications) dans la bonne langue.
- **Formatage** : montants/devises/dates localisés (ex. `25 000 FCFA` vs `25,000 XOF`).
- *L'implémentation Flutter complète du sélecteur sera fournie en Section 5 (exemples de code).*

---

## 2.11 États d'interface & accessibilité

| État | Écran | Comportement |
|------|-------|--------------|
| **Chargement** | tous | squelettes (`SkeletonLoader`) — jamais de blocage plein écran |
| **Vide** | Historique/Coupons/Promo | illustration + message + CTA |
| **Erreur** | tous | message clair + bouton « Réessayer » |
| **Hors-ligne** | tous | bannière persistante + cache local |
| **Maintenance moyen** | Étape 3 | moyen grisé + motif |

**Accessibilité (AA) :** cibles tactiles ≥ 48 px, contraste ≥ 4.5:1, libellés texte (pas d'icône seule), prise en charge lecteur d'écran, réduction du mouvement, zoom texte.

**Sécurité UX :** masquage du solde, PIN saisi en champ sécurisé, aucune donnée sensible dans les captures d'écran (masquage du contenu en arrière-plan dans le sélecteur d'apps récentes).

---

*Fin de la Section 2 — la Section 3 (Sécurité, fiabilité transactionnelle & gestion d'erreurs) sera traitée à l'étape suivante.*