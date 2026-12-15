import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobcash_agent/core/config/app_localizations.dart';

void main() {
  test('AppLocalizations FR/EN', () {
    expect(AppLocalizations(const Locale('fr')).homeDeposit, 'Dépôt');
    expect(AppLocalizations(const Locale('en')).homeDeposit, 'Deposit');
  });
}
