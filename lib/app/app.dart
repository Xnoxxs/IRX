import 'package:material_ui/material_ui.dart';

import '../core/theme/irx_theme.dart';
import '../core/theme/tokens.dart';
import 'app_scope.dart';
import 'router.dart';

class IrxApp extends StatefulWidget {
  const IrxApp({super.key, required this.services});
  final AppServices services;

  @override
  State<IrxApp> createState() => _IrxAppState();
}

class _IrxAppState extends State<IrxApp> with WidgetsBindingObserver {
  late final router = buildRouter(widget.services.session);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => setState(() {});

  bool get _dark => switch (widget.services.theme.mode) {
        ThemeMode.dark => true,
        ThemeMode.light => false,
        ThemeMode.system => WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark,
      };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.services.theme,
      builder: (context, _) {
        // Colour tokens are read during build, so the palette is switched
        // first and the app subtree is re-keyed to rebuild const widgets too.
        final dark = _dark;
        IrxColors.dark = dark;
        return AppScope(
          services: widget.services,
          child: MaterialApp.router(
            key: ValueKey(dark),
            title: 'IRX · Industrial Resource Exchange',
            debugShowCheckedModeBanner: false,
            theme: buildIrxTheme(),
            routerConfig: router,
          ),
        );
      },
    );
  }
}
