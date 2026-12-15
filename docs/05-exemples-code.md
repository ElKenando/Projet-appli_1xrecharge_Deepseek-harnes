# Section 5 — Exemples de code clés (propres, modulaires, commentés)

> Version 1.0 · Étape 3/3 · Application mobile de guichet numérique 1xBet (Mobcash)
> Flutter (frontend) + NestJS (BFF)

---

## 5.1 Sélecteur de langue instantané (i18n)

### 5.1.1 Fichiers de traduction (déjà vus en Section 2)

```
lib/l10n/
  app_fr.arb   ← langue par défaut (template)
  app_en.arb
```

```json
// app_fr.arb
{
  "@@locale": "fr",
  "home_deposit": "Dépôt",
  "home_withdraw": "Retrait",
  "settingsLanguage": "Langue",
  "txFailed": "Échec de la transaction",
  "receiptNetCredited": "Net crédité"
}
```

```json
// app_en.arb
{
  "@@locale": "en",
  "home_deposit": "Deposit",
  "home_withdraw": "Withdrawal",
  "settingsLanguage": "Language",
  "txFailed": "Transaction failed",
  "receiptNetCredited": "Net credited"
}
```

```yaml
# l10n.yaml — configuration de flutter gen-l10n
arb-dir: lib/l10n
template-arb-file: app_fr.arb
output-localization-file: app_localizations.dart
```

> Ajouter une langue = ajouter `app_xx.arb` + déclarer `Locale('xx')` dans `supportedAppLocales`. Aucun autre code à modifier.

### 5.1.2 État de la langue (Riverpod)

```dart
// lib/core/config/language_provider.dart
import 'dart:ui' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Locales supportées. Extensible : ajouter un fichier .arb puis déclarer ici.
const supportedAppLocales = [Locale('fr'), Locale('en')];

/// Prefs chargées dans main() avant runApp (voir plus bas).
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('overriden dans main()'),
);

class LanguageController extends Notifier<Locale> {
  static const _storageKey = 'app_locale';

  @override
  Locale build() {
    // Lecture synchrone depuis des prefs déjà chargées (aucun await ici).
    final prefs = ref.read(sharedPreferencesProvider);
    final code = prefs.getString(_storageKey);
    return code == null ? const Locale('fr') : Locale(code);
  }

  /// Change la langue : met à jour l'état (rebuild immédiat de toute l'UI)
  /// puis persiste pour les prochains lancements.
  Future<void> setLocale(Locale locale) async {
    state = locale; // ← déclenche le rebuild de MaterialApp et de tout l'arbre
    await ref.read(sharedPreferencesProvider)
        .setString(_storageKey, locale.languageCode);
  }
}

final languageProvider =
    NotifierProvider<LanguageController, Locale>(LanguageController.new);
```

### 5.1.3 Point d'entrée & racine de l'app

```dart
// lib/main.dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance(); // charge avant runApp
  runApp(ProviderScope(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    child: const App(),
  ));
}
```

```dart
// lib/app/app.dart
class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(languageProvider);   // ← bascule ici = rebuild global
    return MaterialApp.router(
      title: 'Mobcash Agent',
      locale: locale,
      supportedLocales: supportedAppLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: ref.watch(routerProvider),
      theme: AppTheme.light,
    );
  }
}
```

### 5.1.4 Widget sélecteur (header de l'Accueil)

```dart
// lib/features/settings/language_selector.dart
class LanguageSelector extends ConsumerWidget {
  const LanguageSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(languageProvider);
    final tr = AppLocalizations.of(context)!;
    return PopupMenuButton<Locale>(
      icon: const Icon(Icons.language),
      tooltip: tr.settingsLanguage,
      onSelected: (locale) =>
          ref.read(languageProvider.notifier).setLocale(locale),
      itemBuilder: (context) => supportedAppLocales
          .map((l) => PopupMenuItem(
                value: l,
                child: Row(children: [
                  Text(l.languageCode.toUpperCase()),
                  if (l == current) const Icon(Icons.check, size: 18),
                ]),
              ))
          .toList(),
    );
  }
}
```

---

## 5.2 Flux Dépôt/Retrait — gestion d'état & clé d'idempotence

### 5.2.1 Génération de la clé + intercepteur réseau (Dart)

```dart
// lib/core/network/idempotency.dart
import 'package:uuid/uuid.dart';

/// Clé d'idempotence : identifie UNE intention d'opération d'argent.
/// Le retry réutilise la même clé → le serveur ne rejoue pas l'effet.
class Idempotency {
  static String generate() => const Uuid().v4();
}
```

```dart
// lib/core/network/idempotency_interceptor.dart
import 'package:dio/dio.dart';

class IdempotencyInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final isMoneyOp =
        options.method == 'POST' && options.path.startsWith('/v1/transactions');
    if (isMoneyOp) {
      final key = options.extra['idempotencyKey'] as String?;
      if (key != null) options.headers['Idempotency-Key'] = key;
    }
    handler.next(options);
  }
}
```

### 5.2.2 Contrôleur de dépôt (Riverpod `AsyncNotifier`)

```dart
// lib/features/deposit/application/deposit_controller.dart
class DepositController extends AsyncNotifier<DepositReceipt> {
  DepositRepository get _repo => ref.read(depositRepositoryProvider);

  // Générée UNE SEULE FOIS au début du parcours : tous les retries la réutilisent.
  final String _idempotencyKey = Idempotency.generate();

  String? _playerId;
  int? _amount;
  String? _methodId;

  @override
  Future<DepositReceipt> build() async => const DepositReceipt.empty();

  // Étapes 1→3 du parcours guidé.
  void selectPlayer(String playerId) => _playerId = playerId;
  void selectAmount(int amount) => _amount = amount;
  void selectMethod(String methodId) => _methodId = methodId;

  /// Exécute le dépôt. Peut être rappelé (retry) : la même clé assure l'idempotence.
  Future<void> confirm() async {
    final playerId = _playerId, amount = _amount, methodId = _methodId;
    if (playerId == null || amount == null || methodId == null) {
      state = AsyncValue.error(AppException.invalidStep());
      return;
    }
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _repo.deposit(
        playerId: playerId,
        amount: amount,
        methodId: methodId,
        idempotencyKey: _idempotencyKey,
      ),
    );
  }

  /// Bouton « Réessayer » après échec réseau : réutilise la clé existante.
  Future<void> retry() => confirm();
}

final depositControllerProvider =
    AsyncNotifierProvider<DepositController, DepositReceipt>(DepositController.new);
```

### 5.2.3 Repository (appel réseau)

```dart
// lib/features/deposit/data/deposit_repository.dart
class DepositRepository {
  DepositRepository(this._dio);
  final Dio _dio;

  Future<DepositReceipt> deposit({
    required String playerId,
    required int amount,
    required String methodId,
    required String idempotencyKey,
  }) async {
    final res = await _dio.post(
      '/v1/transactions/deposit',
      data: {'playerId': playerId, 'amount': amount, 'methodId': methodId},
      options: Options(extra: {'idempotencyKey': idempotencyKey}),
    );
    return DepositReceipt.fromJson(res.data as Map<String, dynamic>);
  }
}
```

### 5.2.4 Écran de confirmation (consomme l'état)

```dart
// lib/features/deposit/presentation/deposit_confirm_screen.dart
class DepositConfirmScreen extends ConsumerWidget {
  const DepositConfirmScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(depositControllerProvider);
    final tr = AppLocalizations.of(context)!;

    return switch (state) {
      AsyncData(:final value) when value.isSuccess => ReceiptView(receipt: value),
      AsyncError(:final error) => ErrorView(
          message: tr.txFailed,
          onRetry: () =>
              ref.read(depositControllerProvider.notifier).retry()),
      AsyncLoading() => const ProcessingView(),
      _ => const SizedBox.shrink(),
    };
  }
}
```

> **Le retrait** est identique : un `WithdrawalController` avec sa propre clé, le même intercepteur, et un endpoint `/v1/transactions/withdraw`.

### 5.2.5 Idempotence côté serveur (NestJS)

```typescript
// src/common/interceptors/idempotency.interceptor.ts
@Injectable()
export class IdempotencyInterceptor implements NestInterceptor {
  constructor(private readonly idempotency: IdempotencyService) {}

  async intercept(ctx: ExecutionContext, next: CallHandler): Promise<Observable<unknown>> {
    const req = ctx.switchToHttp().getRequest<Request>();
    const key = req.headers['idempotency-key'] as string;
    if (!key) throw new BadRequestException('Idempotency-Key manquant');

    // 1. Rejeu ? on renvoie la réponse déjà produite, sans ré-exécuter.
    const cached = await this.idempotency.get(key);
    if (cached) return of(cached);

    // 2. Verrou : évite deux exécutions concurrentes sur la même clé.
    const acquired = await this.idempotency.acquireLock(key);
    if (!acquired) throw new ConflictException('Opération déjà en cours');

    return next.handle().pipe(
      tap((body) => this.idempotency.save(key, body)), // 3. mémorise la réponse
      finalize(() => this.idempotency.releaseLock(key)),
    );
  }
}
```

```typescript
// src/modules/payments/orchestrator/idempotency.service.ts
@Injectable()
export class IdempotencyService {
  constructor(@Inject('REDIS') private readonly redis: Redis) {}

  async get<T>(key: string): Promise<T | null> {
    const raw = await this.redis.get(`idem:${key}`);
    return raw ? (JSON.parse(raw) as T) : null;
  }

  async acquireLock(key: string): Promise<boolean> {
    // SET NX EX : "OK" si la clé n'existait pas (verrou pris).
    const res = await this.redis.set(`lock:${key}`, '1', 'NX', 'EX', 30);
    return res === 'OK';
  }

  async save(key: string, body: unknown, ttlSec = 86400): Promise<void> {
    await this.redis.set(`idem:${key}`, JSON.stringify(body), 'EX', ttlSec);
  }

  async releaseLock(key: string): Promise<void> {
    await this.redis.del(`lock:${key}`);
  }
}
```

```prisma
// prisma/schema.prisma — la garantie définitive, au niveau base
model Transaction {
  id              String   @id @default(cuid())
  agentId         String
  idempotencyKey  String
  // ...
  @@unique([agentId, idempotencyKey])  // un doublon est rejeté par PostgreSQL
}
```

---

## 5.3 Couche d'abstraction modulaire des moyens de paiement

### 5.3.1 Contrat commun

```typescript
// src/modules/payments/gateway.interface.ts
export type PaymentStatus =
  | 'PENDING' | 'PROCESSING' | 'SUCCEEDED' | 'FAILED' | 'TIMEOUT' | 'REFUNDED';
export type GatewayCapability = 'COLLECT' | 'DISBURSE' | 'REFUND';

export interface PaymentRequest {
  amount: number;            // unité mineure (FCFA entier)
  currency: string;          // 'XOF'
  msisdn: string;            // numéro mobile money du client
  clientReference: string;   // référence métier unique (réconciliation)
  idempotencyKey: string;    // clé propagée au fournisseur
  description?: string;
  metadata?: Record<string, string>;
}

export interface PaymentResult {
  providerReference: string;
  status: PaymentStatus;
  raw?: unknown;             // jamais exposé à l'app
  fees?: number;
}

export interface WebhookResult {
  clientReference?: string;
  providerReference: string;
  status: PaymentStatus;
}

export interface ReconciliationRow {
  providerReference: string;
  amount: number;
  status: PaymentStatus;
  occurredAt: Date;
}

/** Contrat implémenté par Flooz, Tmoney, Pispi (et tout futur moyen). */
export interface PaymentGateway {
  readonly id: string;                  // 'flooz' | 'tmoney' | 'pispi'
  readonly displayName: string;
  readonly capabilities: GatewayCapability[];
  initiate(req: PaymentRequest): Promise<PaymentResult>;
  queryStatus(providerReference: string): Promise<PaymentResult>;
  processWebhook(payload: unknown, signature: string): Promise<WebhookResult>;
  reconcile(from: Date, to: Date): Promise<ReconciliationRow[]>;
  healthCheck(): Promise<boolean>;
}
```

### 5.3.2 Registre (ajout/désactivation dynamique)

```typescript
// src/modules/payments/gateway.registry.ts
@Injectable()
export class GatewayRegistry {
  private readonly providers = new Map<string, PaymentGateway>();

  register(gateway: PaymentGateway): void {
    this.providers.set(gateway.id, gateway);
  }

  get(id: string): PaymentGateway {
    const gateway = this.providers.get(id);
    if (!gateway) throw new NotFoundException(`Moyen inconnu: ${id}`);
    return gateway;
  }

  list(): PaymentGateway[] {
    return [...this.providers.values()];
  }
}
```

```typescript
// src/modules/payments/payments.module.ts — enregistrement au démarrage
@Module({})
export class PaymentsModule implements OnModuleInit {
  constructor(
    private readonly registry: GatewayRegistry,
    private readonly flooz: FloozGateway,
    private readonly tmoney: TmoneyGateway,
    private readonly pispi: PispiGateway,
  ) {}

  onModuleInit() {
    this.registry.register(this.flooz);
    this.registry.register(this.tmoney);
    this.registry.register(this.pispi);
    // Ajouter un nouveau moyen = écrire son adaptateur + une ligne ici.
  }
}
```

### 5.3.3 Adaptateur exemple (Flooz) — les autres suivent le même contrat

```typescript
// src/modules/payments/providers/flooz/flooz.gateway.ts
@Injectable()
export class FloozGateway implements PaymentGateway {
  readonly id = 'flooz';
  readonly displayName = 'Flooz';
  readonly capabilities: GatewayCapability[] = ['COLLECT', 'DISBURSE'];

  constructor(
    private readonly client: FloozClient, // HTTP signé + secrets via Vault
  ) {}

  async initiate(req: PaymentRequest): Promise<PaymentResult> {
    const res = await this.client.post('/v1/collect', {
      amount: req.amount,
      currency: req.currency,
      msisdn: req.msisdn,
      reference: req.clientReference,
      idempotencyKey: req.idempotencyKey, // le fournisseur déduplique aussi
    });
    return this.map(res.data);
  }

  async queryStatus(providerReference: string): Promise<PaymentResult> {
    const res = await this.client.get(`/v1/transactions/${providerReference}`);
    return this.map(res.data);
  }

  async processWebhook(payload: unknown, signature: string): Promise<WebhookResult> {
    if (!this.client.verifySignature(payload, signature)) {
      throw new UnauthorizedException('Signature webhook invalide');
    }
    const data = payload as { reference: string; status: string };
    return {
      clientReference: data.reference,
      providerReference: data.reference,
      status: this.mapStatus(data.status),
    };
  }

  async reconcile(from: Date, to: Date): Promise<ReconciliationRow[]> {
    return this.client.downloadReport(from, to); // relevé journalier
  }

  async healthCheck(): Promise<boolean> {
    try { await this.client.get('/v1/health'); return true; }
    catch { return false; }
  }

  private map(data: Record<string, any>): PaymentResult { /* mapping fournisseur→contrat */ }
  private mapStatus(s: string): PaymentStatus { /* ... */ }
}
```

> `TmoneyGateway` et `PispiGateway` implémentent exactement la même interface ; seuls `client`, endpoints et mapping changent.

### 5.3.4 Orchestrateur (utilise le registre, indépendant des fournisseurs)

```typescript
// src/modules/payments/orchestrator/payment-orchestrator.service.ts
@Injectable()
export class PaymentOrchestrator {
  constructor(
    private readonly registry: GatewayRegistry,
    private readonly idempotency: IdempotencyService,
    private readonly mobcash: MobcashConnector,
    private readonly tx: TransactionService,
    private readonly audit: AuditService,
  ) {}

  async deposit(dto: DepositDto, agentId: string): Promise<ReceiptDto> {
    const gateway = this.registry.get(dto.methodId); // 'flooz' | 'tmoney' | 'pispi'

    // Tout le workflow est exécuté UNE seule fois, sous la clé d'idempotence.
    return this.idempotency.withIdempotency(dto.idempotencyKey, async () => {
      // 1. Vérifier joueur + limites via Mobcash.
      await this.mobcash.verifyPlayer(dto.playerId);
      const limits = await this.mobcash.getLimits(agentId);
      if (dto.amount < limits.min || dto.amount > limits.max) {
        throw new BadRequestException('Montant hors limites');
      }

      // 2. Encaisser via la passerelle (COLLECT).
      const result = await gateway.initiate({
        amount: dto.amount,
        currency: 'XOF',
        msisdn: dto.msisdn,
        clientReference: dto.clientReference,
        idempotencyKey: dto.idempotencyKey,
      });

      // 3. Créditer le compte joueur (Mobcash) uniquement si succès.
      if (result.status === 'SUCCEEDED') {
        await this.mobcash.creditPlayer(dto.playerId, dto.amount, dto.idempotencyKey);
      }

      // 4. Persister + audit.
      const transaction = await this.tx.create(dto, result, agentId);
      await this.audit.log('DEPOSIT', agentId, transaction.id, dto.idempotencyKey);

      return transaction.toReceipt();
    });
  }

  // async withdraw(...) : même logique, en DISBURSE + debitPlayer.
}
```

```typescript
// src/modules/payments/webhooks/webhook.controller.ts
@Controller('webhooks')
export class WebhookController {
  constructor(private readonly orchestrator: PaymentOrchestrator) {}

  @Post(':gatewayId')
  @HttpCode(200)
  async receive(
    @Param('gatewayId') gatewayId: string,
    @Body() payload: unknown,
    @Headers('x-signature') signature: string,
  ) {
    // Le registre route vers le bon adaptateur ; la signature est vérifiée dedans.
    return this.orchestrator.onWebhook(gatewayId, payload, signature);
  }
}
```

> **L'app mobile ne connaît aucun de ces détails** : elle appelle uniquement `GET /v1/payment-methods` (liste filtrée + frais + limites) et `POST /v1/transactions/*`. Toute la logique fournisseur reste dans le BFF.

---

*Fin de la Section 5 — la Section 6 (mise en production & publication stores) suit.*
