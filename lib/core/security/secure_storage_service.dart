import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../errors/app_exception.dart';
import '../utils/app_logger.dart';

abstract class ISecureStorageService {
  Future<void> write({required String key, required String value});
  Future<String?> read({required String key});
  Future<void> delete({required String key});
  Future<bool> containsKey({required String key});
  Future<void> deleteAll();
  Future<void> saveApiKey(String providerId, String apiKey);
  Future<String?> getApiKey(String providerId);
  Future<void> deleteApiKey(String providerId);
}

class SecureStorageService implements ISecureStorageService {
  final FlutterSecureStorage _storage;

  SecureStorageService({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(resetOnError: true),
            wOptions: WindowsOptions(useBackwardCompatibility: true),
          );

  static String _providerKey(String providerId) =>
      'ai_provider_key_$providerId';

  @override
  Future<void> write({required String key, required String value}) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (e, stack) {
      AppLogger.error(
        'Failed to write to secure storage for key: $key',
        error: e,
        stackTrace: stack,
      );
      throw StorageException('Could not securely write key: $key', details: e);
    }
  }

  @override
  Future<String?> read({required String key}) async {
    try {
      return await _storage.read(key: key);
    } catch (e, stack) {
      AppLogger.error(
        'Failed to read from secure storage for key: $key',
        error: e,
        stackTrace: stack,
      );
      throw StorageException(
        'Could not read key from secure storage: $key',
        details: e,
      );
    }
  }

  @override
  Future<void> delete({required String key}) async {
    try {
      await _storage.delete(key: key);
    } catch (e, stack) {
      AppLogger.error(
        'Failed to delete key from secure storage: $key',
        error: e,
        stackTrace: stack,
      );
      throw StorageException(
        'Could not delete key from secure storage: $key',
        details: e,
      );
    }
  }

  @override
  Future<bool> containsKey({required String key}) async {
    try {
      return await _storage.containsKey(key: key);
    } catch (e, stack) {
      AppLogger.error(
        'Failed to check key existence in secure storage: $key',
        error: e,
        stackTrace: stack,
      );
      throw StorageException(
        'Could not verify key existence in secure storage: $key',
        details: e,
      );
    }
  }

  @override
  Future<void> deleteAll() async {
    try {
      await _storage.deleteAll();
    } catch (e, stack) {
      AppLogger.error(
        'Failed to clear secure storage',
        error: e,
        stackTrace: stack,
      );
      throw StorageException('Could not clear secure storage', details: e);
    }
  }

  @override
  Future<void> saveApiKey(String providerId, String apiKey) async {
    await write(key: _providerKey(providerId), value: apiKey);
  }

  @override
  Future<String?> getApiKey(String providerId) async {
    return await read(key: _providerKey(providerId));
  }

  @override
  Future<void> deleteApiKey(String providerId) async {
    await delete(key: _providerKey(providerId));
  }
}
