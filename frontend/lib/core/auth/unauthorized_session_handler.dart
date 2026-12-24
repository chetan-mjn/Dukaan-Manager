import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_exception.dart';
import 'auth_controller.dart';

void handleUnauthorizedSession(WidgetRef ref, Object error) {
  if (error is ApiException && error.statusCode == 401) {
    unawaited(ref.read(authControllerProvider.notifier).logout());
  }
}
