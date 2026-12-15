import 'package:uuid/uuid.dart';

class Idempotency {
  static String generate() => const Uuid().v4();
}
