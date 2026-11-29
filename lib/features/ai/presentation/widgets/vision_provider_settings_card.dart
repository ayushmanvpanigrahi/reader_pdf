import 'package:material_ui/material_ui.dart';

import '../../../../app/di/injection.dart';
import '../../../../core/design_system/design_system.dart';
import '../../../../core/security/secure_storage_service.dart';
import '../../../ocr/domain/services/enhanced_ocr_settings.dart';
import '../../domain/models/ai_provider_config.dart';
import '../../domain/repositories/ai_provider_settings_repository.dart';

/// Reusable provider card for Settings. It configures the shared AI/vision
/// foundation, not an OCR-only config: P3 chat can add providers here too.
class VisionProviderSettingsCard extends StatefulWidget {
  const VisionProviderSettingsCard({
    super.key,
    this.providerSettings,
    this.secureStorage,
    this.consentSettings,
  });

  final IAiProviderSettingsRepository? providerSettings;
  final ISecureStorageService? secureStorage;
  final EnhancedOcrSettings? consentSettings;

  @override
  State<VisionProviderSettingsCard> createState() =>
      _VisionProviderSettingsCardState();
}

class _VisionProviderSettingsCardState
    extends State<VisionProviderSettingsCard> {
  late final IAiProviderSettingsRepository _settings =
      widget.providerSettings ?? getIt<IAiProviderSettingsRepository>();
  late final ISecureStorageService _secure =
      widget.secureStorage ?? getIt<ISecureStorageService>();
  late final EnhancedOcrSettings _consentSettings =
      widget.consentSettings ?? getIt<EnhancedOcrSettings>();

  AiProviderConfig? _config;
  EnhancedOcrConsent _consent = EnhancedOcrConsent.askEveryTime;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final config = await _settings.getVisionProvider();
    if (!mounted) return;
    setState(() {
      _config = config;
      _consent = _consentSettings.consent;
      _loading = false;
    });
  }

  String get _consentSummary => switch (_consent) {
    EnhancedOcrConsent.disabled => 'Enhanced OCR is off',
    EnhancedOcrConsent.rememberForProvider =>
      'Remembered for ${_config?.displayName ?? 'one provider'}',
    EnhancedOcrConsent.askEveryTime => 'Ask before every provider request',
  };

  Future<void> _openEditor() async {
    final existing = _config;
    final nameController = TextEditingController(
      text: existing?.displayName ?? 'Vision provider',
    );
    final urlController = TextEditingController(text: existing?.baseUrl ?? '');
    final modelController = TextEditingController(
      text: existing?.preferredVisionModelId ?? '',
    );
    final keyController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var obscureKey = true;

    final saved = await showFolioDialog<bool>(
      context: context,
      semanticLabel: 'Configure vision provider',
      title: const Text('Configure vision provider'),
      content: StatefulBuilder(
        builder: (context, setDialogState) {
          return Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Display name'),
                  textInputAction: TextInputAction.next,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a display name.'
                      : null,
                ),
                const SizedBox(height: Space.sm),
                TextFormField(
                  controller: urlController,
                  decoration: const InputDecoration(
                    labelText: 'Base URL',
                    hintText: 'https://api.example.com/v1',
                  ),
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.next,
                  validator: (value) =>
                      AiProviderConfig.validateBaseUrl(value ?? ''),
                ),
                const SizedBox(height: Space.sm),
                TextFormField(
                  controller: modelController,
                  decoration: const InputDecoration(
                    labelText: 'Vision model ID',
                    hintText: 'model-name',
                  ),
                  textInputAction: TextInputAction.next,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a vision-capable model ID.'
                      : null,
                ),
                const SizedBox(height: Space.sm),
                TextFormField(
                  controller: keyController,
                  decoration: InputDecoration(
                    labelText: existing == null
                        ? 'API key'
                        : 'API key (leave blank to keep current)',
                    suffixIcon: IconButton(
                      tooltip: obscureKey ? 'Show API key' : 'Hide API key',
                      icon: Icon(
                        obscureKey
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () =>
                          setDialogState(() => obscureKey = !obscureKey),
                    ),
                  ),
                  obscureText: obscureKey,
                  validator: existing == null
                      ? (value) => value == null || value.trim().isEmpty
                            ? 'Enter an API key.'
                            : null
                      : null,
                ),
                const SizedBox(height: Space.sm),
                Text(
                  'The name, URL and model are stored in app preferences. The '
                  'key is stored in secure platform storage. Images are only '
                  'sent after a separate consent prompt.',
                  style: AppText.labelSm.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!(formKey.currentState?.validate() ?? false)) return;
            Navigator.of(context).pop(true);
          },
          child: const Text('Save'),
        ),
      ],
    );

    if (saved != true) return;
    final id = existing?.id ?? 'custom_vision_provider';
    final key = keyController.text.trim();
    if (key.isNotEmpty || existing == null) {
      await _secure.saveApiKey(id, key);
    }
    final config = AiProviderConfig(
      id: id,
      displayName: nameController.text.trim(),
      baseUrl: urlController.text.trim(),
      adapterType: AiAdapterType.openAiCompatible,
      preferredVisionModelId: modelController.text.trim(),
      visionEnabled: true,
      visionCertainty: AiCapabilityCertainty.userConfigured,
    );
    await _settings.saveVisionProvider(config);
    await _load();
  }

  Future<void> _removeProvider() async {
    final config = _config;
    if (config == null) return;
    final confirmed = await showFolioDialog<bool>(
      context: context,
      semanticLabel: 'Remove vision provider',
      title: const Text('Remove vision provider?'),
      content: const Text(
        'This deletes the saved API key and revokes any remembered consent.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Remove'),
        ),
      ],
    );
    if (confirmed != true) return;
    await _settings.clearVisionProvider();
    await _secure.deleteApiKey(config.id);
    await _consentSettings.revoke();
    await _load();
  }

  Future<void> _forgetRememberedConsent() async {
    await _consentSettings.revoke();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final config = _config;
    final isReady = config?.isVisionReady ?? false;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.cloud_outlined,
                color: isReady ? colors.primary : colors.onSurfaceVariant,
              ),
              title: const Text('Enhanced OCR provider'),
              subtitle: Text(
                _loading
                    ? 'Loading…'
                    : isReady
                    ? '${config!.displayName} · ${config.preferredVisionModelId}'
                    : 'Not configured. Enhanced OCR stays off until you opt in.',
              ),
            ),
            if (_loading) const LinearProgressIndicator(minHeight: 2),
            Wrap(
              spacing: Space.sm,
              children: [
                OutlinedButton.icon(
                  onPressed: _openEditor,
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(config == null ? 'Configure' : 'Edit'),
                ),
                if (config != null)
                  OutlinedButton.icon(
                    onPressed: _removeProvider,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Remove'),
                  ),
                if (_consent == EnhancedOcrConsent.rememberForProvider)
                  OutlinedButton.icon(
                    onPressed: _forgetRememberedConsent,
                    icon: const Icon(Icons.lock_reset_outlined),
                    label: const Text('Forget approval'),
                  ),
              ],
            ),
            const SizedBox(height: Space.sm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Allow Enhanced OCR prompts'),
              subtitle: Text(_consentSummary),
              value: _consent != EnhancedOcrConsent.disabled,
              onChanged: (enabled) async {
                if (enabled) {
                  await _consentSettings.revoke();
                } else {
                  await _consentSettings.disable();
                }
                await _load();
              },
            ),
          ],
        ),
      ),
    );
  }
}
