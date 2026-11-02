import 'package:flutter/material.dart';

import 'src/presentation/update_banner.dart';
import 'src/presentation/myhealth_auth_screen.dart';
import 'src/presentation/myhealth_home_screen.dart';
import 'src/services/myhealth_local_store.dart';
import 'src/services/myhealth_service.dart';
import 'src/services/myhealth_vault_path.dart';
import 'src/theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final store = MyHealthLocalStore.openFile(await getMyHealthVaultPath());
  final service = MyHealthService(store: store);

  runApp(MyHealthApp(service: service));
}

class MyHealthApp extends StatefulWidget {
  final MyHealthService service;
  final bool initialAuthenticated;
  final bool checkForUpdates;

  const MyHealthApp({
    super.key,
    required this.service,
    this.initialAuthenticated = false,
    this.checkForUpdates = true,
  });

  @override
  State<MyHealthApp> createState() => _MyHealthAppState();
}

class _MyHealthAppState extends State<MyHealthApp> {
  late bool _isAuthenticated;

  @override
  void initState() {
    super.initState();
    _isAuthenticated = widget.initialAuthenticated;
    ThemeController.initWithService(widget.service);
  }

  Widget _wrap(Widget child) => widget.checkForUpdates ? UpdateBanner(child: child) : child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController.notifier,
      builder: (context, _) {
        return MaterialApp(
          title: 'myHealth',
          debugShowCheckedModeBanner: false,
          theme: ThemeController.instance.themeData,
          home: _wrap(_isAuthenticated
              ? MyHealthHomeScreen(service: widget.service)
              : MyHealthAuthScreen(
                  service: widget.service,
                  onAuthenticated: () {
                    setState(() => _isAuthenticated = true);
                  },
                )),
        );
      },
    );
  }
}
