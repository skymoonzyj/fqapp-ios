import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fqapp/services/backend_transport.dart';
import 'package:fqapp/services/secure_key_provider.dart';

void main() {
  test(
    'existing iOS pool waits for the original key before initializing',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final temp = await Directory.systemTemp.createTemp('fqapp-local-pool');
      addTearDown(() => temp.delete(recursive: true));
      final file = File('${temp.path}/device_pool.json');
      await file.writeAsString('FQPOOL1fixture-ciphertext');
      final storage = InMemorySecureKeyStorage();
      final provider = SecureKeyProvider(storage: storage);
      Uint8List? provisioned;
      Future<void> open() => provisionDevicePoolKey(
        poolPath: file.path,
        keys: provider,
        provision: (key) async {
          provisioned = key;
        },
      );
      await expectLater(open(), throwsStateError);
      expect(await storage.read(SecureKeyProvider.devicePoolKeyName), isNull);
      expect(provisioned, isNull);
      final originalKey = Uint8List.fromList(List.generate(32, (i) => i));
      await storage.write(
        SecureKeyProvider.devicePoolKeyName,
        base64Encode(originalKey),
      );
      await open();
      expect(provisioned, originalKey);
      expect(await file.readAsString(), 'FQPOOL1fixture-ciphertext');
    },
  );
}
