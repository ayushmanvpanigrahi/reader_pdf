import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_theme_cubit.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Appearance',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          BlocBuilder<AppThemeCubit, ThemeMode>(
            builder: (context, themeMode) {
              return Card(
                child: RadioGroup<ThemeMode>(
                  groupValue: themeMode,
                  onChanged: (mode) {
                    if (mode != null) {
                      context.read<AppThemeCubit>().setThemeMode(mode);
                    }
                  },
                  child: const Column(
                    children: [
                      RadioListTile<ThemeMode>(
                        title: Text('System Default'),
                        subtitle: Text('Match system appearance'),
                        value: ThemeMode.system,
                      ),
                      Divider(height: 1),
                      RadioListTile<ThemeMode>(
                        title: Text('Light'),
                        subtitle: Text('Light theme for bright environments'),
                        value: ThemeMode.light,
                      ),
                      Divider(height: 1),
                      RadioListTile<ThemeMode>(
                        title: Text('Dark'),
                        subtitle: Text(
                          'Dark theme for comfortable night reading',
                        ),
                        value: ThemeMode.dark,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          Text(
            'AI Providers & Architecture',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          const Card(
            child: ListTile(
              leading: Icon(Icons.hub_outlined),
              title: Text('Configured Providers'),
              subtitle: Text(
                'OpenAI-compatible AI endpoints will be configured in P3.',
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Card(
            child: ListTile(
              leading: Icon(Icons.security_outlined),
              title: Text('Credential Security'),
              subtitle: Text(
                'Secure platform storage is enabled for API keys.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
