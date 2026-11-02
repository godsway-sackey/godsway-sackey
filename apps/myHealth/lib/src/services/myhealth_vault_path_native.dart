import 'package:path_provider/path_provider.dart';

/// Resolves the native SQLite vault inside the app sandbox.
///
/// SQLite cannot create a database from a relative filename on iOS. The
/// application-documents directory is durable and private to this app.
Future<String> getMyHealthVaultPath() async {
  final directory = await getApplicationDocumentsDirectory();
  return '${directory.path}/myhealth-vault.db';
}
