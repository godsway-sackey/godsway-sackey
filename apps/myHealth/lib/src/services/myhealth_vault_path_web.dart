/// Browser storage uses this value as its localStorage key, not a filesystem
/// path. Keeping the existing key preserves current web data.
Future<String> getMyHealthVaultPath() async => 'myhealth-vault.db';
