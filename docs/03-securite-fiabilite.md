# Section 3 — Sécurité de niveau bancaire & fiabilité transactionnelle

> Version 1.0 · Étape 2/3 · Application mobile de guichet numérique 1xBet (Mobcash)
> Flooz · Tmoney · Pispi

---

## 3.1 Posture de sécurité (défense en profondeur)

La sécurité est appliquée en **couches indépendantes** : la compromission d'une couche ne compromet pas les autres.

```
┌─────────────────────────────────────────────────────────────┐
│ Couche 1 — Appareil : PIN · biométrie · Keystore/Keychain    │
│            anti root/jailbreak · anti-tampering · obfuscation│
├─────────────────────────────────────────────────────────────┤
│ Couche 2 — Application : session courte · token rotatif ·     │
│            cert pinning · TLS 1.2/1.3 · durcissement UI       │
├─────────────────────────────────────────────────────────────┤
│ Couche 3 — Réseau : API Gateway · WAF · rate limiting · mTLS  │
├─────────────────────────────────────────────────────────────┤
│ Couche 4 — BFF : auth forte · idempotence · autorisation ·    │
│            réconciliation · audit immuable                    │
├─────────────────────────────────────────────────────────────┤
│ Couche 5 — Données : chiffrement au repos · secrets en coffre │
│            · sauvegardes chiffrées · cloisonnement env         │
└─────────────────────────────────────────────────────────────┘
```

---

## 3.2 Authentification forte

Trois facteurs combinables selon le niveau de risque de l'action :

| Facteur | Type | Usage |
|---------|------|-------|
| **PIN applicatif** | connaissance (local) | Déverrouillage app + confirmation des opérations d'argent |
| **OTP** | possession (TOTP/SMS) | Connexion initiale, re-pairing d'appareil, opérations > seuil |
| **Biométrie** | inhérence (OS) | Alternative rapide au PIN, jamais seule pour les gros montants |

### 3.2.1 PIN applicatif
- PIN 4–6 chiffres **saisi et validé localement** : le PIN n'est **jamais transmis** au serveur.
- Stockage : hash dérivé par **PBKDF2/Argon2id** (sel unique par appareil), conservé dans le **Keystore/Keychain** (jamais en clair, jamais dans `SharedPreferences`).
- Vérification déléguée au *Secure Enclave* (iOS) / *Android Keystore* (opération crypto à l'intérieur du composant sécurisé).
- Politique : verrouillage après **5 échecs** (cooldown exponentiel 30 s → 5 min → réinitialisation), anti-épauler (masquage du clavier, pas de visuel du PIN).

### 3.2.2 OTP
- **TOTP** (RFC 6238) via application de type *time-based* pour la connexion et le re-pairing.
- **SMS OTP** en secours, à usage unique, expiration **5 min**, **max 3 tentatives**, numéro lié à l'agent.
- Vérification **côté BFF** ; l'app ne fait que transmettre. En cas d'échec répété : verrouillage du compte + alerte.
- Transport de l'OTP en TLS ; le code n'est jamais journalisé.

### 3.2.3 Biométrie
- Délégation au système : **BiometricPrompt** (Android) / **LocalAuthentication** (iOS), via `local_auth`.
- La biométrie est une **clé locale** déverrouillant un secret stocké en Keystore/Keychain — elle ne remplace jamais le PIN pour les montants > `T_seuil_biometrie` (configurable).
- Fallback obligatoire vers PIN/OTP si la biométrie est indisponible ou révoquée.

### 3.2.4 Session & tokens
- **JWT access** : durée courte **5–15 min**, signé (RS256/ES256), avec `sub`, `agent_id`, `scope`, `jti`.
- **Refresh token** : durée 30–90 j, **rotation à chaque usage** (token famille), révocation à distance, **détection de réutilisation** (si un refresh déjà utilisé est rejoué → révocation de toute la famille).
- Tokens stockés dans **Keystore/Keychain** (jamais dans du stockage non sécurisé), transmis uniquement en header `Authorization: Bearer`.
- `jti` + liste noire en Redis pour la révocation immédiate.

---

## 3.3 Chiffrement en transit

### 3.3.1 TLS
- **TLS 1.3 par défaut**, **TLS 1.2 minimum** (interdit : TLS 1.0/1.1, SSLv3, suites faibles).
- Suites fortes uniquement : ECDHE + AES-GCM / ChaCha20-Poly1305, pas de CBC/SHA1.
- **App Transport Security (iOS)** : `NSAllowsArbitraryLoads=false`, exception stricte limitée au domaine du BFF.
- **HSTS** côté API Gateway ; les appels sortants BFF→passerelles utilisent TLS 1.2+ et, si le fournisseur le supporte, **mTLS**.

### 3.3.2 Certificate Pinning
Pinning des **clés publiques** (SPKI) du certificat du BFF, **pas** du certificat feuille (pour survivre à une rotation du certificat) :

| Plateforme | Mécanisme recommandé |
|------------|----------------------|
| **iOS** | `TrustKit` (pinning SPKI, config `Info.plist`) |
| **Android** | `Network Security Configuration` (`network_security_config.xml`) — pins déclarés |
| **Flutter (HTTP)** | `dio` + `SecurityContext` chargé depuis un bundle de CA épinglées, ou package dédié (`trust_fall`) |

```xml
<!-- Android: res/xml/network_security_config.xml -->
<network-security-config>
  <domain-config cleartextTrafficPermitted="false">
    <domain includeSubdomains="false">api.mobcash.example</domain>
    <pin-set expiration="2027-01-01">
      <pin digest="SHA-256">BASE64_SHA256_SPKI_PIN_1</pin>
      <pin digest="SHA-256">BASE64_SHA256_SPKI_PIN_2</pin>  <!-- pin de secours -->
    </pin-set>
  </domain-config>
</network-security-config>
```

- **Deux pins** (principal + secours) pour permettre la rotation sans casser l'app.
- En cas de mismatch → échec de connexion explicite (ne jamais « fail open »).
- Une version de l'app **force l'upgrade** avant expiration des pins.

---

## 3.4 Chiffrement au repos

| Donnée | Où | Comment |
|--------|----|---------|
| Refresh token / access token | Keychain / Keystore | via `flutter_secure_storage` (Keychain iOS, Keystore+EncryptedSharedPreferences Android) |
| PIN (hash) | Keychain / Keystore | hash Argon2id, stocké dans le composant sécurisé |
| Secrets biométrie | Secure Enclave / Keystore | clé non exportable (`KeyGenParameterSpec` / `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`) |
| Cache local / transactions | base SQLite locale | chiffrée via `sqflite` + **SQLCipher** (ou coffre Hive chiffré) |
| Preuves/reçus téléchargés | stockage de l'app | zone chiffrée, purge automatique |
| Secrets serveur | coffre | Vault / KMS, jamais en dur dans le code ou l'image |

- **Android** : `KeyGenParameterSpec` avec `setUserAuthenticationRequired(true)` pour lier la clé à la biométrie/PIN, `AES-256-GCM`.
- **iOS** : `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`, `SecAccessControl` + `.biometryCurrentSet`/`.userPresence`.
- Aucune donnée sensible dans les journaux, le presse-papiers (purge automatique du presse-papiers après collage), ni les captures d'écran (masquage du contenu en arrière-plan dans le sélecteur d'apps).

---

## 3.5 Protection anti-reverse-engineering & détection root/jailbreak

### 3.5.1 Obfuscation & anti-tampering
- **Flutter** : compilation release avec `--obfuscate --split-debug-info=build/symbols` (supprime les symboles, renomme les identifiants).
- **Android** : **R8/ProGuard** actif en release ; **minification** des ressources.
- **iOS** : compilation optimisée `-O`, *Symbol Stripping* activé.
- **Attestation d'intégrité** :
  - Android → **Play Integrity API** (vérifie appareil *MEETS_DEVICE_INTEGRITY* + signature app légitime).
  - iOS → **App Attest** (`DCAppAttestService`) + **DeviceCheck**.
- Le BFF refuse les demandes dont l'attestation échoue (score d'intégrité faible → dégradation des droits).

### 3.5.2 Détection root/jailbreak
| Plateforme | Technique |
|------------|-----------|
| **Android** | détection `su` binaire, build tags `test-keys`, packs de root (Magisk/SuperSU), chemins suspects, `SafetyNet`/Play Integrity |
| **iOS** | `IOSSecuritySuite` (fichiers Cydia/Sileo, sandbox échappée, `fork()` interdit, can_open_url `cydia://`) |

**Politique graduée (jamais de blocage binaire brutal sans contexte) :**
1. Appareil compromis détecté → **score de risque** élevé.
2. Conséquences : blocage de la biométrie, exigence OTP à chaque opération, plafonds réduits, puis **refus des opérations d'argent** (lecture seule) si le risque persiste.
3. Log d'audit dédié (événement `DEVICE_INTEGRITY_FAIL`), sans bloquer la consultation pour un simple appareil « modifié » (cas légitimes de ROM custom).

### 3.5.3 Durcissement UI
- Blocage des **captures d'écran** (`FLAG_SECURE` Android / `UIScreen` protection iOS) sur les écrans de saisie et reçus.
- **Anti-tapjacking** : refus des overlays (`filterTouchesWhenObscured` Android).
- **Anti-débogage** : détection de l'attachement d'un débogueur/`ptrace` en production.
- Détection d'**émulateur** (heuristics de matériel) pour limiter l'inscription automatisée.

---

## 3.6 Fiabilité transactionnelle

### 3.6.1 Idempotence des transactions (anti-double dépôt/retrait)

Objectif : **une action d'argent produit exactement un effet**, même si l'app rejoue la requête après une coupure réseau, un timeout ou un crash.

**Mécanisme :**

1. **Clé d'idempotence** générée côté app (UUID v4) **avant** l'envoi, conservée jusqu'à confirmation définitive.
2. En-tête `Idempotency-Key: <uuid>` sur chaque `POST /v1/transactions/deposit|withdraw`.
3. Le BFF utilise la clé comme **verrou distribué + cache de réponse** :

```sql
-- Contrainte d'unicité : la défense ultime, au niveau base
CREATE UNIQUE INDEX ux_transactions_idempotency
  ON transactions (agent_id, idempotency_key);
```

```typescript
// Pseudo-code orchestrateur (détail complet Section 5)
async function handlePayment(req: PaymentRequest) {
  const cached = await redis.get(`idem:${req.idempotencyKey}`);
  if (cached) return cached;                       // 1. rejeu → même réponse
  const lock = await redis.set(`lock:${req.idempotencyKey}`, '1', 'NX', 'EX', 30);
  if (!lock) throw new Conflict('opération en cours'); // 2. pas de doublon concurrent
  try {
    const result = await doWorkflow(req);           // 3. exécute UNE fois
    await redis.set(`idem:${req.idempotencyKey}`, result, 'EX', 86400); // 24 h
    return result;
  } finally { await redis.del(`lock:${req.idempotencyKey}`); }
}
```

**Règles :**
- Le **cache idempotence** (Redis) a un TTL (24 h) ; au-delà, c'est la **contrainte d'unicité SQL** qui garantit qu'un doublon est rejeté (`UNIQUE`).
- Un retry **réutilise la même clé** et renvoie la même réponse (statut + référence), il ne recrée **jamais** une transaction.
- Une **nouvelle** intention (l'utilisateur refait volontairement un dépôt) = **nouvelle** clé → nouvelle transaction légitime.
- L'idempotence couvre **chaque appel** : passerelle **et** Mobcash (clés distinctes pour la compensation partielle).

### 3.6.2 Réconciliation des statuts

Le statut vu par le client doit toujours refléter la **réalité comptable**, en croisant trois sources :

| Source | Rôle | Fraîcheur |
|--------|------|-----------|
| **Webhook fournisseur + `queryStatus`** | statut temps réel | secondes |
| **Journaux/solde Mobcash** | vérité de caisse | secondes/minutes |
| **Relevés fournisseurs** (journaliers) | vérité externe finale | heures/jours |

```
                ┌─────────────────────────────────────────────┐
 webhook ──────▶│                                             │
 queryStatus ─▶│   Moteur de rapprochement (BullMQ/cron)      │──▶ MATCHED
 journaux      │   - rapproche par clientReference            │──▶ MISMATCH
 Mobcash ─────▶│   - compare montant, statut, frais           │──▶ UNMATCHED
 relevés ─────▶│   - horodate et journalise chaque écart       │──▶ DUPLICATE
                └─────────────────────────────────────────────┘
```

- **Temps réel** : le webhook met à jour la transaction ; si aucun webhook sous `T_poll` (60 s), le BFF interroge `queryStatus`.
- **Planifié** : jobs horaires + clôture quotidienne qui rapprochent toutes les transactions `PROCESSING`/`TIMEOUT` avec les relevés.
- **États de rapprochement** : `MATCHED` (confirmé), `MISMATCH` (montant/statut divergent → alerte + file manuelle), `UNMATCHED` (orpheline), `DUPLICATE` (compensation).
- **Compensation** : si un crédit Mobcash a été fait sans encaissement réel (ou l'inverse), l'orchestrateur déclenche `reverse(...)` de façon **idempotente**.
- Toute divergence ouvre un ticket dans la **file de résolution** avec le `raw` webhook et l'historique complet.

### 3.6.3 Gestion d'erreurs (taxonomie & reprise)

| Catégorie | Exemples | Stratégie |
|-----------|----------|-----------|
| **Erreur client (4xx)** | montant hors limites, joueur introuvable | message clair + correction guidée ; pas de retry auto |
| **Erreur fournisseur (passerelle down, 5xx)** | timeout, refus | retry idempotent (backoff + jitter), circuit breaker |
| **Erreur temporaire** | coupure réseau, `PROCESSING` sans statut | polling + réconciliation ; jamais d'abandon silencieux |
| **Erreur fatale** | rejet définitif, fonds insuffisants | statut `FAILED` + motif + référence |
| **Indéterminé** | webhook perdu, timeout total | statut `TIMEOUT` → réconciliation décide |

**Mécanismes transverses :**
- **Retry** : exponential backoff + jitter, plafonné (ex. 5 essais), **toujours idempotent**.
- **Circuit breaker** : après N échecs consécutifs d'un moyen → `DEGRADED` puis `OFF` (le moyen est masqué dans l'app avec un motif).
- **Dead Letter Queue (DLQ)** : les messages/events non traitables après retries sont isolés pour analyse manuelle, jamais perdus.
- **Expérience utilisateur** : chaque erreur produit un message **en langue de l'agent**, avec référence de transaction et action de reprise (« Réessayer » réutilise l'`Idempotency-Key`).

---

## 3.7 Journaux d'audit (immutables)

- **Append-only** : chaque événement est inséré, jamais modifié ni supprimé.
- **Champ par événement** : `id`, `timestamp`, `actor` (agent/appareil), `action`, `resource`, `before/after`, `ip`, `trace-id`, `device_integrity`, `idempotency_key`.
- **Événements couverts** : connexion/déconnexion, échecs OTP/PIN, tentative d'appareil compromis, création de transaction, chaque appel passerelle (avec `raw`), chaque appel Mobcash, compensation, accès aux reçus.
- **Hachage en chaîne** (hash du log précédent inclus) ou écriture en *append-only storage* pour détecter toute altération.
- **Rétention** : conforme à la réglementation locale (ex. 5–10 ans), exportable pour la conformité.
- L'accès aux logs est lui-même **audité** et restreint (RBAC).

---

## 3.8 Limites anti-fraude

| Mécanisme | Détail |
|-----------|--------|
| **Rate limiting** | par agent, par IP, par appareil : `N req/s` sur les endpoints sensibles (auth, transactions) |
| **Plafonds métier** | min/max dépôt/retrait par agent et par client, remontés par Mobcash, validés **côté BFF** |
| **Limites de vélocité** | nombre/montant cumulé par fenêtre glissante (1 h, 24 h, 7 j) par agent, client, appareil |
| **Détection d'anomalies** | écart par rapport à l'historique (montants atypiques, rafale de transactions, heures inhabituelles) |
| **Scoring de risque** | score agrégé (intégrité appareil + vélocité + géolocalisation + réputation) → exige OTP/biométrie ou bloque |
| **Listes** | listes noires (numéros/appareils/IP), listes blanches de clients réguliers, blocage des comptes joueurs signalés |
| **Seuil de step-up** | au-dessus de `T_step_up`, la transaction exige **PIN + OTP** (2 facteurs) |
| **Anti-rejeu** | les requêtes signées sont horodatées (fenêtre ≤ 5 min) pour neutraliser le rejeu réseau |

> Tous les seuils (`T_seuil_biometrie`, `T_step_up`, plafonds, vélocité) sont **configurables sans déploiement** (config de runtime), et leurs dépassements sont journalisés dans l'audit.

---

*Fin de la Section 3 — la Section 4 (Stack technique & arborescence) suit.*
