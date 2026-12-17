import 'package:material_ui/material_ui.dart';

import '../core/theme/irx_theme.dart';
import 'app_scope.dart';
import 'router.dart';

class IrxApp extends StatefulWidget {
  const IrxApp({super.key, required this.services});
  final AppServices services;

  @override
  State<IrxApp> createState() => _IrxAppState();
}

class _IrxAppState extends State<IrxApp> {
  late final router = buildRouter(widget.services.session);
  final theme = buildIrxTheme();

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: widget.services,
      child: MaterialApp.router(
        title: 'IRX · Industrial Resource Exchange',
        debugShowCheckedModeBanner: false,
        theme: theme,
        routerConfig: router,
      ),
    );
  }
}
