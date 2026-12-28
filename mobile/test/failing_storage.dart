import 'package:flutter/services.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

// A phone whose storage can be neither read nor written.
base class FailingStorage extends InMemorySharedPreferencesAsync {
  FailingStorage() : super.empty();

  @override
  Future<String?> getString(String key, SharedPreferencesOptions options) =>
      throw PlatformException(code: 'read');

  @override
  Future<bool?> getBool(String key, SharedPreferencesOptions options) =>
      throw PlatformException(code: 'read');

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) => throw PlatformException(code: 'write');

  @override
  Future<bool> setBool(
    String key,
    bool value,
    SharedPreferencesOptions options,
  ) => throw PlatformException(code: 'write');
}

void useFailingStorage() =>
    SharedPreferencesAsyncPlatform.instance = FailingStorage();
