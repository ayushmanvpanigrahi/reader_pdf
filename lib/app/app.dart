import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'di/injection.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';
import 'theme/app_theme_cubit.dart';

class ReaderApp extends StatefulWidget {
  final GoRouter? customRouter;
  final AppThemeCubit? customThemeCubit;

  const ReaderApp({super.key, this.customRouter, this.customThemeCubit});

  @override
  State<ReaderApp> createState() => _ReaderAppState();
}

class _ReaderAppState extends State<ReaderApp> {
  late final GoRouter _router;
  late final AppThemeCubit _themeCubit;

  @override
  void initState() {
    super.initState();
    _router = widget.customRouter ?? AppRouter.createRouter();
    _themeCubit = widget.customThemeCubit ?? getIt<AppThemeCubit>();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _themeCubit,
      child: BlocBuilder<AppThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return MaterialApp.router(
            title: 'AI PDF Reader',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            routerConfig: _router,
          );
        },
      ),
    );
  }
}
