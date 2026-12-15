# Section 1 — Architecture globale & intégration workflow Mobcash + Paiements

> Version 1.0 · Étape 1/3 · Application mobile de guichet numérique 1xBet (Mobcash)
> Moyens de paiement : Flooz (Togocom), Tmoney (Moov Africa Togo), Pispi (PI-SPI)

---

## 1.1 Principes d'architecture (règles non négociables)

Ces règles gouvernent toutes les décisions techniques qui suivent :

| # | Principe | Justification métier / sécurité |
|---|----------|---------------------------------|
| P1 | **Jamais de secret côté mobile.** Les clés API, tokens fournisseurs et identifiants Mobcash vivent exclusivement dans le BFF. L'app ne détient que son propre token de session (courte durée). | Élimine l'exfiltration par reverse-engineering. |
| P2 | **Un seul point d'entrée réseau pour l'app.** L'app ne parle qu'au BFF, jamais directement à Flooz/Tmoney/Pispi ni à Mobcash. | Simplifie la sécurité, le contrôle et l'audit. |
| P3 | **Chaque passerelle = un adaptateur interchangeable.** La logique métier ne dépend jamais d'un fournisseur précis. | Permet d'ajouter/désactiver un moyen sans toucher au cœur. |
| P4 | **Design-for-failure.** Chaque opération d'argent est idempotente, journalisée et réconciliable. | Évite les doubles débits/crédits et les écarts de caisse. |
| P5 | **Statut fournisseur ≠ statut métier.** Le statut affiché au client découle de la réconciliation, pas du seul webhook. | Cohérence caisse/Mobcash. |

---

## 1.2 Vue d'ensemble & topologie

```
┌──────────────────────────────────────────────────────────────────────────────┐
│  COUCHE CLIENT — App mobile Flutter (iOS + Android)                          │
│  UI (écrans) · State (Riverpod) · i18n (arb) · Secure Storage                │
│  TLS 1.2/1.3 + Certificate Pinning · Biometrie/PIN · Anti root/jailbreak      │
└───────────────────────────────────┬──────────────────────────────────────────┘
                                    │  HTTPS + Certificate Pinning
                                    │  Authorization: Bearer <access JWT>
                                    │  Idempotency-Key (opérations d'argent)
┌───────────────────────────────────▼──────────────────────────────────────────┐
│  API GATEWAY / INGRESS                                                    │
│  Rate limiting · WAF · DDoS · Terminaison TLS · Observabilité (logs/metrics)  │
└───────────────────────────────────┬──────────────────────────────────────────┘
                                    │
┌───────────────────────────────────▼──────────────────────────────────────────┐
│  BFF SÉCURISÉ (Backend For Frontend) — le SEUL backend visible de l'app       │
│                                                                               │
│  ┌──────────────┐  ┌──────────────────┐  ┌────────────────┐  ┌─────────────┐ │
│  │ Auth Service │  │ Orchestrateur    │  │ Mobcash        │  │ Réconcil.   │ │
│  │ OTP/PIN/Bio  │  │ de Paiement      │  │ Connector      │  │ & Audit     │ │
│  └──────┬───────┘  └────────┬─────────┘  └───────┬────────┘  └──────┬──────┘ │
│         │                   │                    │                   │        │
│         │     ┌─────────────▼────────────────────▼───────┐           │        │
│         │     │   PAYMENT GATEWAY ABSTRACTION LAYER       │           │        │
│         │     │   ┌────────┐  ┌────────┐  ┌────────┐     │           │        │
│         │     │   │ Flooz  │  │ Tmoney │  │ Pispi  │     │           │        │
│         │     │   └───┬────┘  └───┬────┘  └───┬────┘     │           │        │
└─────────┼───────────┼─────────────┼───────────┼───────────┼───────────┼───────┘
          │           │             │           │           │           │
     ┌────▼────┐ ┌────▼────────┐ ┌──▼─────────┐┌▼─────────┐ ┌▼─────────┐ ┌▼──────────────┐
     │ Auth DB │ │ Flooz API   │ │ Tmoney API ││ Pispi API│ │ Mobcash  │ │ PostgreSQL    │
     │ (users) │ │ (merchant)  │ │ (merchant) ││(merchant)│ │  API     │ │ Redis · Queue │
     └─────────┘ └─────────────┘ └────────────┘└──────────┘ └──────────┘ └──────────────┘
```

**Points clés :**
- L'app mobile n'a qu'**une** dépendance réseau : le BFF.
- Le BFF orchestre : Mobcash (opérations caisse / compte joueur) **et** les passerelles mobile money **et** la réconciliation.
- Les secrets des passerelles et de Mobcash sont injectés côté serveur (coffre de secrets), jamais dans l'app.

---

## 1.3 Frontière de confiance & répartition des responsabilités

| Zone | Confiance | Ce qu'elle fait | Ce qu'elle ne fait **jamais** |
|------|-----------|------------------|-------------------------------|
| **App mobile** | Non fiable | Saisie/affichage, biométrie locale, PIN applicatif, stockage du refresh token en Keychain/Keystore, génération de l'`Idempotency-Key`. | Détenir une clé API fournisseur, signer un appel passerelle, décider seule d'un statut final. |
| **BFF** | Fiable | Authentification, autorisation, orchestration, idempotence, appels aux passerelles, appels Mobcash, réconciliation, audit. | Exposer des secrets, contourner les limites, accepter un montant sans validation. |
| **Passerelles** | Fiable (externe) | Exécuter le paiement, notifier via webhook, fournir les relevés de réconciliation. | — |
| **Mobcash** | Fiable (externe) | Vérifier le compte joueur, créditer/débiter la caisse agent, remonter les soldes/limites. | — |

---

## 1.4 Backend For Frontend (BFF) — services internes

Le BFF est découpé en **modules faiblement couplés**, chacun avec sa propre API interne et sa propre table :

### 1.4.1 Auth Service
- Authentification forte : **PIN applicatif** (local, haché/validé par Secure Enclave/Keystore) + **OTP** (TOTP/SMS) + **biométrie** (optionnelle, délégation à l'OS).
- Émission de **JWT access (5–15 min)** + **refresh token rotatif** (30–90 j, révocation possible).
- Politique de sécurité : rotation du refresh à chaque usage, détection de réutilisation (families de tokens), blocage après N échecs OTP.

### 1.4.2 Orchestrateur de Paiement (Payment Orchestrator)
- Point d'entrée unique : `POST /v1/transactions/deposit` et `POST /v1/transactions/withdraw`.
- Responsabilités : validation des entrées, **idempotence**, calcul/affichage des **frais et limites**, sélection du moyen de paiement, coordination gateway → Mobcash, production du reçu.
- Machine à états transactionnelle (cf. §1.7).

### 1.4.3 Mobcash Connector
- Adapter du workflow/interface Mobcash de l'agent caissier.
- Opérations : `verifyPlayer`, `getAgentBalance`, `getLimits`, `creditPlayer`, `debitPlayer`, `reverse`.
- Gère la session agent Mobcash (token de session, reconnexion automatique) côté BFF.
- **Aucune donnée de connexion Mobcash ne transite par l'app.**

### 1.4.4 Reconciliation & Audit Service
- Rapprochement des statuts (webhook vs solde caisse vs relevés fournisseur).
- Journal d'audit immuable (append-only) de chaque action.
- Files de traitement pour les écarts (cf. §1.8).

---

## 1.5 Couche d'abstraction des moyens de paiement (Payment Gateway Abstraction Layer)

C'est le cœur de la modularité demandée. Elle garantit que Flooz, Tmoney et Pispi (et tout futur moyen) partagent le **même contrat**, ce qui permet d'**ajouter ou désactiver** un moyen sans toucher au reste du système.

### 1.5.1 Contrat commun (interface)

```typescript
// Contrat implémenté par CHAQUE adapter (Flooz / Tmoney / Pispi)
type PaymentStatus = 'PENDING' | 'PROCESSING' | 'SUCCEEDED' | 'FAILED' | 'TIMEOUT' | 'REFUNDED';

interface PaymentRequest {
  amount: number;            // en unité mineure (ex. FCFA entier)
  currency: string;          // 'XOF'
  msisdn: string;            // numéro mobile money du client
  clientReference: string;   // référence métier unique côté BFF
  idempotencyKey: string;    // clé d'idempotence
  description?: string;
  metadata?: Record<string, string>;
}

interface PaymentResult {
  providerReference: string; // référence transaction fournisseur
  status: PaymentStatus;
  raw?: unknown;             // réponse brute, jamais exposée à l'app
  fees?: number;
  providerFee?: number;
}

interface PaymentGateway {
  readonly id: string;                       // 'flooz' | 'tmoney' | 'pispi'
  readonly displayName: string;
  readonly isEnabled: boolean;               // piloté par config (feature flag)
  readonly supportedCurrencies: string[];
  readonly capabilities: GatewayCapability[]; // ['COLLECT','DISBURSE','REFUND']

  initiate(req: PaymentRequest): Promise<PaymentResult>;
  queryStatus(providerReference: string): Promise<PaymentResult>;
  processWebhook(payload: unknown, signature: string): Promise<WebhookResult>;
  reconcile(from: Date, to: Date): Promise<ReconciliationRow[]>;
  healthCheck(): Promise<GatewayHealth>;
}
```

### 1.5.2 Adapteurs par fournisseur

| | **Flooz** (Togocom) | **Tmoney** (Moov Africa Togo) | **Pispi** (PI-SPI) |
|---|---|---|---|
| `id` | `flooz` | `tmoney` | `pispi` |
| Collection (dépôt) | Push USSD / QR merchant, confirmation PIN client | Push USSD / QR merchant, confirmation PIN client | API wallet / agrégateur, selon doc officielle |
| Disbursement (retrait) | `cashout` / transfert wallet agent→client | `cashout` / transfert wallet agent→client | selon doc officielle |
| Statut | webhook + `queryStatus` | webhook + `queryStatus` | webhook + `queryStatus` |
| Réconciliation | relevé journalier (API/CSV) | relevé journalier (API/CSV) | relevé journalier (API/CSV) |

> ⚠️ **Hypothèse d'intégration** : les points de terminaison exacts, formats et modes d'authentification (clé API, HMAC, OAuth2 client_credentials, certificat mTLS) de Flooz, Tmoney et Pispi doivent être confirmés par leur **documentation marchand officielle** et validés en **sandbox**. L'architecture ci-dessus est volontairement indépendante de ces détails : chaque adaptateur encapsule ses spécificités derrière le contrat commun.

### 1.5.3 Registre & configuration dynamique

```typescript
class GatewayRegistry {
  private providers = new Map<string, PaymentGateway>();

  register(gateway: PaymentGateway): void { this.providers.set(gateway.id, gateway); }
  get(id: string): PaymentGateway { /* throw si absent ou désactivé */ }
  listEnabled(): PaymentGateway[] { /* filtre isEnabled */ }
}
```

- Le BFF charge les adaptateurs au démarrage ; `isEnabled` provient d'une **config de runtime** (base/Redis/feature-flag) — un moyen peut donc être **coupé en production sans déploiement** (ex. maintenance Pispi, incident Tmoney).
- L'app découvre les moyens disponibles via `GET /v1/payment-methods` (liste déjà filtrée + limites + frais), jamais en dur.

### 1.5.4 Webhooks / callbacks, timeouts et retries

| Mécanisme | Règle |
|-----------|-------|
| **Webhook entrant** | Endpoint unique `POST /v1/webhooks/:gatewayId`. Le BFF vérifie la **signature/HMAC** avant tout traitement ; `raw` est stocké tel quel pour audit. |
| **Polling de secours** | Si aucun webhook reçu sous `T_poll` (ex. 60 s), le BFF appelle `queryStatus`. Jamais d'état `PROCESSING` laissé sans échéance. |
| **Timeout par appel** | `T_conn` (connexion, ex. 5 s) et `T_total` (global, ex. 30 s) configurables **par adaptateur**. |
| **Retry avec backoff** | Exponential backoff + jitter, plafonné (ex. 5 essais). **Idempotent** : un retry renvoie la même `clientReference` + `idempotencyKey`, jamais un nouveau débit. |
| **Circuit breaker** | Après N échecs consécutifs, le moyen passe en `DEGRADED` puis `OFF` ; l'interface mobile masque le moyen et affiche un message de maintenance. |

---

## 1.6 Connecteur Mobcash — articulation avec le workflow caisse

Le BFF réifie le workflow de l'agent caissier :

```
Session agent Mobcash (BFF uniquement)
        │
        ├─ verifyPlayer(playerId)  → validité + éligibilité du compte joueur
        ├─ getLimits()             → min/max dépôt & retrait de l'agent
        ├─ getAgentBalance()       → solde caisse disponible (affiché sur l'Accueil)
        ├─ creditPlayer(...)       → après dépôt confirmé (argent reçu du client)
        ├─ debitPlayer(...)        → pour un retrait validé (argent versé au client)
        └─ reverse(...)            → compensation en cas d'échec après crédit partiel
```

**Règles d'articulation :**
1. Un dépôt = **d'abord** encaisser via la passerelle mobile money, **ensuite** créditer le compte joueur dans Mobcash. L'ordre inverse exposerait la caisse.
2. Un retrait = **d'abord** vérifier le solde/limite Mobcash et débiter/réserver, **ensuite** disburser via la passerelle.
3. Chaque appel Mobcash est journalisé avec son idempotency-key propre ; en cas de coupure entre l'encaissement et le crédit Mobcash, l'orchestrateur **reprend/rejoue** l'opération manquante au lieu de la dupliquer.

---

## 1.7 Orchestration transactionnelle (séquences)

### 1.7.1 Dépôt (client verse de l'argent, compte joueur crédité)

```
App                BFF/Orchestrateur              Gateway (Flooz)            Mobcash
 │  POST /deposit     │                              │                         │
 │  (Idempotency-Key) │                              │                         │
 │───────────────────▶│ 1. Verrou idempotence (Redis)│                         │
 │                    │ 2. verifyPlayer(playerId) ────────────────────────────▶│
 │                    │ ◀────────────────────────────────── compte valide/OK   │
 │                    │ 3. getLimits + calcul frais ◀────── limites/plafonds   │
 │                    │ 4. initiate(collect) ─────────────▶│                     │
 │                    │ ◀────────── providerReference (PENDING)                 │
 │                    │ 5. persiste tx = PROCESSING                             │
 │  ◀── statut PENDING│                                                          │
 │  (polling client)  │ 6. webhook SUCCEEDED ◀─────────────│  (ou queryStatus)  │
 │                    │ 7. creditPlayer(montant net) ──────────────────────────▶│
 │                    │ 8. tx = SUCCEEDED + reçu signé                          │
 │  ◀── reçu + statut │                                                          │
```

### 1.7.2 Retrait (client reçoit de l'argent, compte joueur débité)

```
App                 BFF/Orchestrateur               Gateway (Tmoney)          Mobcash
 │  POST /withdraw    │                               │                        │
 │  (Idempotency-Key) │ 1. Verrou idempotence          │                        │
 │                    │ 2. verifyPlayer + getLimits ──────────────────────────▶│
 │                    │ 3. debitPlayer / réservation ─────────────────────────▶│
 │                    │ 4. initiate(disburse) ─────────▶│                        │
 │                    │ ◀── providerReference (PENDING)                          │
 │                    │ 5. webhook SUCCEEDED ◀──────────│                        │
 │                    │ 6. confirme débit Mobcash ─────────────────────────────▶│
 │                    │ 7. tx = SUCCEEDED + reçu                                 │
```

**Machine à états (cœur du BFF) :**

```
CREATED ──▶ PROCESSING ──▶ SUCCEEDED
   │            │  │
   │            │  ├──▶ FAILED      (refus fournisseur)
   │            │  └──▶ TIMEOUT     (pas de statut sous T_total)
   │            │         └──▶ (reconciliation décide: SUCCEEDED | FAILED | MANUAL)
   └────────────┴──▶ (idempotence: un retry retrouve la même tx, ne la recrée pas)
```

> **Détail complet idempotence + réconciliation + gestion d'erreurs → Section 3 (étape suivante).**

---

## 1.8 Réconciliation des statuts (aperçu)

La réconciliation garantit que **le statut vu par le client = la réalité comptable**, en croisant trois sources :

1. **Webhooks + `queryStatus`** (temps réel).
2. **Solde et journaux Mobcash** (source de vérité caisse).
3. **Relevés fournisseurs** (Flooz/Tmoney/Pispi, journaliers).

```
Source A (gateway)  ─┐
Source B (Mobcash)  ─┼──▶  Moteur de rapprochement  ──▶  MATCHED / MISMATCH / UNMATCHED / DUPLICATE
Source C (relevés)  ─┘              │
                                    ├─ MATCHED   → rien à faire (statut confirmé)
                                    ├─ MISMATCH  → alerte + file de résolution manuelle
                                    ├─ UNMATCHED → tx orpheline → investigation
                                    └─ DUPLICATE → doublon → annulation/compensation
```

- **Job planifié** (ex. toutes les heures + clôture quotidienne) pour le rapprochement volumineux.
- Les **écarts** sont isolés dans une file de résolution avec traces complètes (raw webhook, appels Mobcash, réponses passerelles).

---

## 1.9 Modèle de données (aperçu — détaillé en Section 3/4)

```
agents            (id, mobcash_session_ref, kyc_status, locale, ...)
players           (id, player_id_1xbet, msisdn, ...)
payment_methods   (id, provider, is_enabled, config_ref, ...)
transactions      (id, agent_id, player_id, method_id, kind DEPOSIT|WITHDRAW,
                   amount, currency, fees, status, provider_reference,
                   client_reference, idempotency_key UNIQUE, timestamps...)
transaction_events(id, transaction_id, type, payload, raw, created_at)  -- append-only
webhook_events    (id, gateway, payload, signature_ok, received_at)
reconciliation    (id, transaction_id, source, status, diff, resolved_at)
audit_logs        (id, actor, action, resource, before, after, ip, created_at)
```

---

## 1.10 Environnements, secrets & déploiement

| Environnement | Passerelles | Mobcash | Données |
|---------------|-------------|---------|---------|
| `dev` | sandbox Flooz/Tmoney/Pispi | bac à sable Mobcash | synthétiques |
| `staging` | sandbox (ou production en lecture seule) | préprod | anonymisées |
| `prod` | production | production | réelles |

- **Secrets** : coffre (Vault / KMS / Secret Manager). L'app reçoit uniquement une **URL de base du BFF** selon l'environnement (via build config `--dart-define`), jamais de clé.
- **Isolation** : les environnements ne partagent ni clés, ni coffre, ni base.
- **Observabilité** : traces distribuées (trace-id propagé App→BFF→gateway), métriques de latence/taux d'échec par moyen, alertes sur files de réconciliation non vides.

---

## 1.11 Hypothèses & dépendances externes (à valider)

1. Documentation officielle marchand de **Flooz, Tmoney et Pispi** (endpoints, auth, signature webhook, format de réconciliation) → nécessaire pour finaliser chaque adaptateur.
2. Périmètre exact de l'**API/interface Mobcash** mise à disposition par 1xBet (méthodes disponibles, format du `playerId`, unités de solde).
3. Cadre réglementaire local (Togo/UEMOA) : licence de l'agent, plafonds de transaction imposés par la BCEAO/opérateurs.
4. Accord des stores sur la catégorie « services financiers / paris » (détail en Section 6).

---

*Fin de la Section 1 — la Section 2 (Parcours UX/UI & structure des écrans) suit.*
