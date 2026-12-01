import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:heritage_lens/firebase_options.dart';
import 'package:timeago/timeago.dart' as timeago;

/// Initializes bindings, date formatting and Firebase.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  timeago.setLocaleMessages('fr', timeago.FrMessages());
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}
