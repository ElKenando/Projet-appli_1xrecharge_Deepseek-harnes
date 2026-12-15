# Section 4 — Stack technique recommandée & arborescence du projet

> Version 1.0 · Étape 2/3 · Application mobile de guichet numérique 1xBet (Mobcash)

---

## 4.1 Choix de stack (vue d'ensemble)

| Couche | Technologie | Justification |
|--------|-------------|---------------|
| **Frontend mobile** | **Flutter** (Dart) | Cross-platform iOS/Android avec un seul codebase, UI native performante, écosystème sécurité mature (Keystore/Keychain, `local_auth`, `flutter_secure_storage`). |
| **State management** | **Riverpod** (+ `freezed`) | Type-safe, testable, gestion des états asynchrones (`AsyncValue`) idéale pour les flux transactionnels. |
| **Réseau** | **Dio** | Intercepteurs (auth, idempotence, retry), intégration `SecurityContext` pour le pinning, timeouts par requête. |
| **Navigation** | **go_router** | Deep links (liens depuis les bannières), navigation déclarative. |
| **i18n** | `flutter_localizations` + `intl` (fichiers `.arb`) | Multilingue extensible, formatage devises/dates. |
| **Backend (BFF)** | **NestJS** (TypeScript/Node.js) | Architecture modulaire, DI, guards/interceptors, adapté aux services financiers transactionnels. |
| **ORM** | **Prisma** | Schéma typé, migrations, transactions, contrainte `UNIQUE` pour l'idempotence. |
| **Base principale** | **PostgreSQL 16** | Transactions ACID, contraintes d'unicité, JSONB pour `raw`. |
| **Cache / verrous** | **Redis 7** | Idempotence (`SET NX EX`), rate limiting, listes noires, cache de session. |
| **File d'attente** | **BullMQ** (sur Redis) | Jobs de réconciliation, retries, DLQ. |
| **Auth** | `passport-jwt` + `otplib` (TOTP) + SMS provider | JWT + OTP |
| **Observabilité** | OpenTelemetry + Prometheus/Grafana + Sentry | Traces distribuées, métriques, crash reporting. |
| **Secrets** | HashiCorp **Vault** / cloud KMS | Clés passerelles & Mobcash, jamais en clair. |
| **Infra** | Docker + Kubernetes (ou PaaS) + Nginx/Ingress | Isolation des environnements, scalabilité. |
| **CI/CD** | GitHub Actions + Fastlane | Builds signés, tests, publication stores (Section 6). |

---

## 4.2 Justifications clés

1. **Flutter vs React Native** : un seul codebase pour iOS/Android, rendu 60/120 fps stable pour les carrousels et animations, accès natif mature au Keystore/Keychain et à la biométrie, ce qui est critique pour une app FinTech.
2. **BFF obligatoire** (P1, Section 1) : NestJS permet d'isoler proprement chaque adaptateur passerelle et le connecteur Mobcash dans des modules, avec `guards` (auth), `interceptors` (idempotence, audit), `filters` (gestion d'erreurs).
3. **PostgreSQL + Redis** : ACID pour l'argent, unicité pour l'idempotence, Redis pour les verrous/cache haute vélocité.
4. **BullMQ** : les jobs de réconciliation et les retries bénéficient de la persistance, du retry avec backoff et de la DLQ.

---

## 4.3 Arborescence complète du projet (monorepo)

```
mobcash-app/
├── apps/
│   ├── mobile/                       # ── Frontend Flutter ──────────────────
│   │   ├── lib/
│   │   │   ├── main.dart
│   │   │   ├── app/
│   │   │   │   ├── app.dart                    # MaterialApp, thème, locale
│   │   │   │   ├── router.dart                 # go_router (deep links)
│   │   │   │   ├── di.dart                     # injection de dépendances
│   │   │   │   └── theme/
│   │   │   │       ├── colors.dart
│   │   │   │       ├── typography.dart
│   │   │   │       ├── spacing.dart
│   │   │   │       └── theme.dart
│   │   │   ├── core/
│   │   │   │   ├── config/                     # env (--dart-define), constantes
│   │   │   │   ├── network/
│   │   │   │   │   ├── dio_client.dart         # Dio + pinning + intercepteurs
│   │   │   │   │   ├── auth_interceptor.dart
│   │   │   │   │   └── idempotency_interceptor.dart
│   │   │   │   ├── security/
│   │   │   │   │   ├── secure_storage.dart     # Keychain/Keystore
│   │   │   │   │   ├── biometrics.dart
│   │   │   │   │   ├── pin_service.dart
│   │   │   │   │   ├── integrity.dart          # root/jailbreak + attestation
│   │   │   │   │   └── cert_pinning.dart
│   │   │   │   ├── storage/
│   │   │   │   │   └── local_db.dart           # SQLCipher
│   │   │   │   ├── errors/
│   │   │   │   │   └── app_exception.dart
│   │   │   │   ├── utils/
│   │   │   │   └── constants/
│   │   │   ├── features/
│   │   │   │   ├── auth/
│   │   │   │   │   ├── presentation/           # écrans PIN/OTP/biométrie
│   │   │   │   │   ├── application/            # providers/controllers
│   │   │   │   │   ├── domain/                 # entités, use cases
│   │   │   │   │   └── data/                   # repositories
│   │   │   │   ├── home/
│   │   │   │   │   └── ... (presentation/application/domain/data)
│   │   │   │   ├── deposit/
│   │   │   │   ├── withdrawal/
│   │   │   │   ├── promotion/
│   │   │   │   ├── coupons/
│   │   │   │   ├── business/
│   │   │   │   ├── history/
│   │   │   │   └── settings/
│   │   │   ├── shared/
│   │   │   │   ├── widgets/                    # composants Design System
│   │   │   │   │   ├── amount_card.dart
│   │   │   │   │   ├── status_chip.dart
│   │   │   │   │   ├── carousel_banner.dart
│   │   │   │   │   ├── transaction_row.dart
│   │   │   │   │   └── ...
│   │   │   │   └── models/
│   │   │   └── l10n/
│   │   │       ├── app_fr.arb                  # français (défaut)
│   │   │       └── app_en.arb
│   │   ├── assets/
│   │   │   ├── images/
│   │   │   └── fonts/
│   │   ├── android/
│   │   │   └── app/src/main/res/xml/network_security_config.xml
│   │   ├── ios/
│   │   │   └── Runner/Info.plist               # ATS + TrustKit
│   │   ├── test/                               # unit + widget + integration
│   │   └── pubspec.yaml
│   │
│   └── backend/                      # ── Backend BFF (NestJS) ──────────────
│       ├── src/
│       │   ├── main.ts
│       │   ├── app.module.ts
│       │   ├── config/
│       │   │   ├── configuration.ts           # env validé (zod)
│       │   │   └── secrets.service.ts          # Vault/KMS
│       │   ├── common/
│       │   │   ├── guards/                     # JwtAuthGuard, RateLimitGuard
│       │   │   ├── interceptors/               # IdempotencyInterceptor, AuditInterceptor
│       │   │   ├── filters/                    # HttpExceptionFilter
│       │   │   ├── decorators/
│       │   │   └── pipes/
│       │   ├── modules/
│       │   │   ├── auth/                       # login, OTP, refresh, revocation
│       │   │   ├── agents/                     # profil agent, solde caisse
│       │   │   ├── players/                    # vérification playerId
│       │   │   ├── transactions/               # dépôt/retrait, machine à états
│       │   │   ├── payments/
│       │   │   │   ├── gateway.interface.ts
│       │   │   │   ├── gateway.registry.ts
│       │   │   │   ├── orchestrator/
│       │   │   │   │   ├── payment-orchestrator.service.ts
│       │   │   │   │   └── idempotency.service.ts
│       │   │   │   ├── webhooks/
│       │   │   │   │   └── webhook.controller.ts  # POST /webhooks/:gatewayId
│       │   │   │   └── providers/
│       │   │   │       ├── flooz/
│       │   │   │       │   ├── flooz.gateway.ts
│       │   │   │       │   ├── flooz.client.ts
│       │   │   │       │   └── flooz.types.ts
│       │   │   │       ├── tmoney/
│       │   │   │       └── pispi/
│       │   │   ├── mobcash/                    # connecteur workflow caisse
│       │   │   │   ├── mobcash.connector.ts
│       │   │   │   └── mobcash.types.ts
│       │   │   ├── reconciliation/
│       │   │   │   ├── reconciliation.service.ts
│       │   │   │   ├── reconciliation.processor.ts  # BullMQ worker
│       │   │   │   └── reconciliation.jobs.ts        # cron horaire/quotidien
│       │   │   ├── audit/
│       │   │   │   └── audit.service.ts
│       │   │   ├── notifications/              # SMS/push/email
│       │   │   └── content/                    # bannières, offres, coupons
│       │   ├── prisma/
│       │   │   ├── schema.prisma
│       │   │   └── migrations/
│       │   └── ...
│       ├── prisma/schema.prisma
│       ├── test/
│       ├── Dockerfile
│       └── package.json
│
├── packages/                         # (optionnel) code partagé
├── infra/
│   ├── docker-compose.yml            # postgres, redis, BFF (dev local)
│   ├── k8s/                          # manifests prod
│   └── terraform/                    # IaC (optionnel)
├── docs/
│   ├── 01-architecture.md
│   ├── 02-ux-ui-ecrans.md
│   ├── 03-securite-fiabilite.md
│   ├── 04-stack-technique.md
│   ├── 05-exemples-code.md           # (étape suivante)
│   └── 06-deploiement-stores.md      # (étape suivante)
├── .github/workflows/
│   ├── ci.yml                        # lint, test, build
│   └── deploy.yml                    # staging/prod
├── .env.example
└── README.md
```

---

## 4.4 Détail des modules clés

### 4.4.1 Frontend — principe « Feature-First »
Chaque fonctionnalité (auth, deposit, withdrawal, history…) est autonome en **4 couches** :
`presentation` (widgets/écrans) → `application` (providers Riverpod, états) → `domain` (entités/use cases) → `data` (repositories, appels réseau).

Cela isole les flux transactionnels et permet de tester chaque couche indépendamment.

### 4.4.2 Backend — modules NestJS
- `payments/` est le point central de l'abstraction : `gateway.interface.ts` (contrat), `gateway.registry.ts` (registre), `providers/*` (adaptateurs Flooz/Tmoney/Pispi).
- `transactions/` porte la machine à états et l'orchestration (avec `payments/orchestrator`).
- `mobcash/` isole tout le workflow caisse ; aucun autre module ne parle directement à Mobcash.
- `reconciliation/` porte les workers BullMQ et les cron.
- `audit/` écrit les journaux append-only via un intercepteur global.

### 4.4.3 Sécurité (rappel)
- `IdempotencyInterceptor` applique la logique `redis.set NX EX` + contrainte SQL `UNIQUE`.
- `SecretsService` charge les clés depuis Vault/KMS ; aucune clé en clair dans le repo.
- Chaque appel sortant BFF→gateway est loggé (avec `raw`) par `AuditInterceptor`.

---

## 4.5 Configuration d'environnement

```bash
# .env.example (backend)
NODE_ENV=development
DATABASE_URL=postgresql://...
REDIS_URL=redis://...
JWT_PUBLIC_KEY_PATH=/run/secrets/jwt_public.pem
VAULT_ADDR=https://vault.internal
FLOOZ_BASE_URL=https://sandbox.flooz.example
TMOONEY_BASE_URL=https://sandbox.tmoney.example
PISPI_BASE_URL=https://sandbox.pispi.example
MOBCASH_BASE_URL=https://mobcash-sandbox.example
MOBCASH_AGENT_ID=...
```

```bash
# Variables injectées au build mobile (aucune clé, seulement l'URL du BFF)
flutter build apk --release \
  --dart-define=API_BASE_URL=https://api.mobcash.example \
  --dart-define=ENV=production \
  --obfuscate --split-debug-info=build/symbols
```

- L'app ne connaît que `API_BASE_URL` et `ENV` ; toutes les clés restent côté serveur (P1).
- Les variables de build sont injectées par la CI (GitHub Actions secrets), jamais commitées.

---

## 4.6 Dépendances principales (versions indicative)

**Flutter (`pubspec.yaml`) :**
```yaml
dependencies:
  flutter_riverpod: ^2.5.0
  riverpod_annotation: ^2.3.0
  freezed_annotation: ^2.4.0
  dio: ^5.4.0
  go_router: ^14.0.0
  flutter_secure_storage: ^9.0.0
  local_auth: ^2.2.0
  flutter_localizations: { sdk: flutter }
  intl: ^0.19.0
  sqflite_sqlcipher: ^3.0.0
  otp_auth: ^1.0.0            # (facultatif, OTP local)
  trust_fall: ^1.0.0          # cert pinning
  flutter_jailbreak_detection: ^1.10.0
  screen_protector: ^1.2.0
  device_info_plus: ^10.0.0
  path_provider: ^2.1.0
```

**Backend (`package.json`) :**
```json
{
  "dependencies": {
    "@nestjs/common": "^10",
    "@nestjs/core": "^10",
    "@nestjs/jwt": "^10",
    "@nestjs/passport": "^10",
    "@nestjs/config": "^3",
    "@prisma/client": "^5",
    "bullmq": "^5",
    "ioredis": "^5",
    "otplib": "^12",
    "passport": "^0.7",
    "passport-jwt": "^4",
    "zod": "^3",
    "class-validator": "^0.14",
    "class-transformer": "^0.5",
    "helmet": "^7",
    "express-rate-limit": "^7",
    "winston": "^3",
    "@opentelemetry/sdk-node": "^0.52"
  }
}
```

> Les versions exactes seront figées via lockfiles (`pubspec.lock`, `pnpm-lock.yaml`) ; le build mobile est **reproductible** (hash de dépendances).

---

*Fin de la Section 4 — les Sections 5 (exemples de code) et 6 (déploiement/stores) seront traitées à l'étape suivante.*
