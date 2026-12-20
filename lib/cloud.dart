import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

/// Starts Firebase and signs the device in anonymously.
/// If this fails (no internet, not configured), the app keeps working offline
/// with its local data, so errors are swallowed on purpose.
Future<void> initFirebase() async {
  try {
    await Firebase.initializeApp().timeout(const Duration(seconds: 8));
    await FirebaseAuth.instance.signInAnonymously().timeout(const Duration(seconds: 8));
  } catch (_) {
    // Offline or not set up yet. Local mode continues.
  }
}
