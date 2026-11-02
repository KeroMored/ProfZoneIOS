import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/settings_model.dart';

abstract class SettingsRemoteDataSource {
  Future<SettingsModel> getSettings(String userId);
  Future<void> updateSettings(SettingsModel settings);
  Future<void> deleteUserAccount(String userId);
  Future<List<DeviceInfo>> getDevices(String userId);
  Future<void> removeDevice(String userId, String deviceId);
  Future<void> regenerateQRCode(String userId);
}

class SettingsRemoteDataSourceImpl implements SettingsRemoteDataSource {
  final FirebaseFirestore firestore;
  final FirebaseAuth firebaseAuth;

  SettingsRemoteDataSourceImpl({
    required this.firestore,
    required this.firebaseAuth,
  });

  @override
  Future<SettingsModel> getSettings(String userId) async {
    try {
      final doc = await firestore.collection('settings').doc(userId).get();

      if (doc.exists && doc.data() != null) {
        return SettingsModel.fromJson(doc.data()!);
      }

      final initialSettings = SettingsModel.initial(userId);
      await updateSettings(initialSettings);
      return initialSettings;
    } catch (e) {
      throw Exception('Failed to get settings: $e');
    }
  }

  @override
  Future<void> updateSettings(SettingsModel settings) async {
    try {
      await firestore
          .collection('settings')
          .doc(settings.userId)
          .set(settings.toJson(), SetOptions(merge: true));
    } catch (e) {
      throw Exception('Failed to update settings: $e');
    }
  }

  @override
  Future<void> deleteUserAccount(String userId) async {
    try {
      final batch = firestore.batch();

      batch.delete(firestore.collection('settings').doc(userId));
      batch.delete(firestore.collection('users').doc(userId));

      await batch.commit();
      await firebaseAuth.currentUser?.delete();
    } catch (e) {
      throw Exception('Failed to delete account: $e');
    }
  }

  @override
  Future<List<DeviceInfo>> getDevices(String userId) async {
    try {
      final snapshot = await firestore
          .collection('users')
          .doc(userId)
          .collection('devices')
          .orderBy('lastActive', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => DeviceInfo.fromJson(doc.data()))
          .toList();
    } catch (e) {
      throw Exception('Failed to get devices: $e');
    }
  }

  @override
  Future<void> removeDevice(String userId, String deviceId) async {
    try {
      await firestore
          .collection('users')
          .doc(userId)
          .collection('devices')
          .doc(deviceId)
          .delete();
    } catch (e) {
      throw Exception('Failed to remove device: $e');
    }
  }

  @override
  Future<void> regenerateQRCode(String userId) async {
    try {
      await firestore.collection('users').doc(userId).update({
        'qrCodeVersion': FieldValue.increment(1),
        'qrRegeneratedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to regenerate QR code: $e');
    }
  }
}
