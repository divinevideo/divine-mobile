// ABOUTME: Shares pending-verification storage ordering across account containers
// ABOUTME: DeviceScope supplies the one queue for the native keychain keyspace

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/services/pending_verification_service.dart';

final pendingVerificationStorageQueueProvider =
    Provider<PendingVerificationStorageQueue>(
      (_) => PendingVerificationStorageQueue(),
    );
