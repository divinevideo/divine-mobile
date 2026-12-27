// ABOUTME: Fallback for targets without browser or native OAuth support.
// ABOUTME: Keep browser interop out of the native build.

import 'package:openvine/repositories/hosted_sign_in_repository.dart';

SignInWindow openSignInWindow() => throw UnsupportedError('Unsupported target');
