# Section 6 — Mise en production & publication Play Store / App Store

> Version 1.0 · Étape 3/3 · Application mobile de guichet numérique 1xBet (Mobcash)

---

## 6.1 Vue d'ensemble du pipeline

```
dev → staging (sandbox) → recette/QA → production (builds signés) → revue store → rollout progressif
```

| Environnement | Objectif | Backend | Passerelles / Mobcash |
|---------------|----------|---------|------------------------|
| **dev** | développement local | local / docker-compose | sandbox |
| **staging** | tests de bout en bout | préprod | sandbox (ou prod lecture seule) |
| **prod** | production | prod | production |

---

## 6.2 Checklist certificats & signatures

### 6.2.1 Android

| Élément | Action |
|---------|--------|
| **Keystore de release** | Générer un keystore dédié (jamais partagé), `keytool -genkey`. Conserver le mot de passe + alias en **secrets CI** (jamais dans le repo). |
| **Play App Signing** | Activer : Google gère la **clé de signature d'app** ; toi tu détiens la **clé d'upload** (`upload key`). Conserver la clé d'upload + le certificat exporté en lieu sûr. |
| **Sauvegarde** | Chiffrer et sauvegarder keystore + mots de passe hors-ligne (perte = impossible de mettre à jour l'app). |
| **Signature** | Build release signé via `./gradlew assembleRelease` ou `flutter build appbundle` (AAB). Publier l'**AAB** (pas l'APK) sur Play. |

### 6.2.2 iOS

| Élément | Action |
|---------|--------|
| **Compte Apple Developer** | Compte d'organisation (pas personnel), au nom de l'entité licenciée. |
| **Certificats** | Certificat **Apple Distribution** (via Xcode / App Store Connect). |
| **Provisioning** | Profil **App Store** ; activer le provisioning automatique. |
| **Identifiant d'app** | Bundle ID unique, capabilities déclarées (Face ID, Push, App Attest). |
| **Signature** | Build via Xcode Cloud / Fastlane ; export IPA pour App Store Connect. |

---

## 6.3 Environnements & variables (staging/prod)

- **Build flavors Flutter** : `flutter build apk --flavor prod` / `--flavor staging` + `--dart-define=API_BASE_URL=...` et `--dart-define=ENV=...`.
- L'app ne reçoit **que** l'URL du BFF et le nom d'environnement ; **aucune clé** (principe P1).
- **Backend** : variables d'env (`DATABASE_URL`, `REDIS_URL`, `VAULT_ADDR`, `*_BASE_URL`) injectées par la CI/orchestrateur, secrets en **Vault/KMS**.
- **Séparation stricte** : bases, coffres, clés passerelles et comptes Mobcash distincts entre staging et prod.
- **Migrations** : `prisma migrate deploy` automatisé, avec rollback testé en staging d'abord.

---

## 6.4 Politique de confidentialité & conformité données

| Élément | Exigence |
|---------|----------|
| **URL de confidentialité** | Obligatoire sur **Google Play** (page « App content → Privacy policy ») et **App Store Connect** (« App Privacy »). |
| **Contenu requis** | Données collectées (identité, numéro mobile, transactions), finalités, base légale, durée de conservation, droits de l'utilisateur (accès, rectification, effacement), contact DPO. |
| **Réglementation** | RGPD si applicable + **loi togolaise** (Loi n° 2019-014 sur la protection des données à caractère personnel, APDP) ; cadre **UEMOA/BCEAO** pour les services de paiement. |
| **Déclaration Play « Data safety »** | Déclarer chaque type de données et leur usage (les transactions = données financières). |
| **Déclaration App Store « App Privacy »** | Détail des données collectées, liées à l'utilisateur ou non. |
| **Consentement** | Écran de consentement + option de suppression de compte et des données. |

---

## 6.5 Gestion des permissions (minimales)

**Règle : demander uniquement ce qui est indispensable, avec justification dans le store.**

| Permission | Pourquoi | Plateforme |
|------------|----------|------------|
| `CAMERA` | Scanner les QR codes de coupons | Android `uses-permission` + iOS `NSCameraUsageDescription` |
| Biométrie | Déverrouillage par empreinte/visage | `USE_BIOMETRIC` (Android) + `NSFaceIDUsageDescription` (iOS) |
| `INTERNET` | réseau (implicite) | Android |
| Notifications | statuts de transaction | Push, avec opt-in |

- **Android** : ne pas demander `READ_PHONE_STATE`, localisation, contacts, etc. (inutiles ici → motif de rejet si injustifié).
- **iOS** : toute permission sans `*UsageDescription` claire = rejet.
- **Refus de permission** : l'app doit fonctionner en mode dégradé (saisie manuelle du code coupon si caméra refusée).

---

## 6.6 Conformité réglementaire locale (Togo / UEMOA / BCEAO)

| Domaine | Points de vigilance |
|---------|---------------------|
| **Jeux d'argent / paris** | Opérer **sous la licence 1xBet** et l'agrément de l'agent ; l'app de caisse doit être publiée par (ou avec l'autorisation de) l'entité licenciée. |
| **Services de paiement / monnaie électronique** | Flooz, Tmoney, Pispi sont des services réglementés ; respecter leurs conditions marchand, plafonds et obligations KYC. |
| **LBC/FT (lutte anti-blanchiment)** | KYC agent + clients, seuils de déclaration, conservation des preuves de transaction (les journaux d'audit §3.7 y contribuent). |
| **Données personnelles** | Conformité loi togolaise + principes UEMOA. |
| **Plafonds BCEAO** | Respecter les plafonds de transaction imposés par la BCEAO/opérateurs, reflétés dans `getLimits()` Mobcash. |
| **Géo-restriction** | Restreindre la disponibilité aux territoires autorisés (cf. §6.7). |

> ⚠️ Consulter un juriste local + l'équipe conformité 1xBet avant la publication : la catégorie « paris » est très encadrée.

---

## 6.7 Règles des stores (services financiers & paris)

### 6.7.1 Google Play

| Politique | Implication pour cette app |
|-----------|----------------------------|
| **Real-Money Gambling** | Les apps qui **facilitent** les jeux d'argent réels (dont le dépôt/retrait vers un opérateur de paris) relèvent de cette politique : **licence requise**, restriction géographique, classification adaptée. |
| **Financial Services** | Les apps manipulant de l'argent doivent **déclarer la nature du service** et se conformer aux règles locales de paiement. |
| **Data safety / permissions** | Déclarations complètes et exactes (§6.4, §6.5). |
| **Cible d'audience** | Exclure les mineurs ; classification d'âge conforme. |

### 6.7.2 Apple App Store

| Règle | Implication pour cette app |
|-------|----------------------------|
| **Guideline 5.3 (Gambling)** | Apps de paris/jeux d'argent réels : **licence requise**, soumission par l'opérateur licencié, géo-restriction obligatoire, pas de jeu réel là où c'est interdit. |
| **Guideline 3.2.1 / Financial services** | App de transfert d'argent : l'entité doit être habilitée ; Apple peut exiger des justificatifs de licence. |
| **Guideline 3.1.5** | Les paiements de biens/services physiques n'utilisent **pas** l'IAP Apple (le dépôt vers un compte de paris relève des services financiers, pas d'un achat in-app) — à confirmer au cas par cas avec Apple. |
| **App Privacy / Permissions** | Déclarations exactes, justifications des permissions. |

### 6.7.3 Recommandations communes

1. **Publier sous le compte développeur de l'entité licenciée** (pas un compte personnel).
2. **Géo-restreindre** aux pays où 1xBet et l'agent sont autorisés.
3. Préparer un **dossier de conformité** : licence 1xBet, agrément agent, conditions marchand Flooz/Tmoney/Pispi, politique de confidentialité, description des mesures de sécurité.
4. Anticiper les **questions de review** : capture du parcours Dépôt/Retrait, démonstration, justificatifs.

---

## 6.8 Processus de publication pas à pas

### 6.8.1 Google Play

1. Créer la fiche : nom, description, captures, icône, catégorie, classification.
2. Remplir « App content » : politique de confidentialité, data safety, publicités (le carrousel), cible d'audience.
3. Uploader l'**AAB** signé (avec la clé d'upload).
4. Configurer la **géo-disponibilité** et les tarifs (gratuite).
5. **Internal testing → Closed testing → Open testing → Production**.
6. Demander la revue ; répondre aux questions ; prévoir plusieurs jours.

### 6.8.2 Apple App Store

1. App Store Connect : créer l'app, métadonnées, captures, icône.
2. Remplir « App Privacy », âge, disponibilité (géo).
3. Uploader l'**IPA** (via Xcode/Transporter/Fastlane).
4. Soumettre à la revue avec les justificatifs de licence/jeu d'argent.
5. **TestFlight** pour la bêta avant la release.
6. Répondre aux éventuels rejets (souvent : 5.3 gambling, permissions, politique de confidentialité).

---

## 6.9 Tests & gestion de release

- **CI/CD** : GitHub Actions → lint, tests unitaires, build signés, upload automatique (Play Publisher / Fastlane match + deliver).
- **Rollout progressif** : Play (pourcentage d'utilisateurs) et App Store (mise à disposition progressive) pour limiter le risque.
- **Versioning sémantique** : `major.minor.patch` ; `versionCode`/`buildNumber` incrémentés à chaque release.
- **Force upgrade** : mécanisme côté BFF (version minimale) pour imposer une mise à jour avant l'expiration des pins ou en cas de correctif sécurité.
- **Monitoring post-release** : Sentry (crashs), métriques de taux d'échec par moyen de paiement, alertes sur files de réconciliation non vides.

---

## 6.10 Checklist finale récapitulative

- [ ] Keystore Android + clé d'upload sauvegardés et chiffrés ; Play App Signing activé.
- [ ] Certificat Apple Distribution + profil App Store configurés.
- [ ] Builds staging/prod séparés (`--flavor`, `--dart-define`), aucune clé embarquée.
- [ ] Secrets serveur en Vault/KMS ; environnements cloisonnés.
- [ ] Politique de confidentialité publiée (URL) + déclarations Data safety / App Privacy remplies.
- [ ] Permissions minimales + justifications (`*UsageDescription`).
- [ ] Licence 1xBet + agrément agent + conformité locale (Togo/UEMOA/BCEAO, LBC/FT) documentés.
- [ ] Politiques « paris / services financiers » des deux stores respectées ; géo-restriction.
- [ ] TLS + certificate pinning + idempotence + réconciliation + audit actifs en prod.
- [ ] TestFlight / bêta Play validés avant rollout.
- [ ] Monitoring + plan de rollback + force upgrade opérationnels.

---

*Fin des Sections 5 et 6 — spécification complète livrée (Sections 1 à 6).*
