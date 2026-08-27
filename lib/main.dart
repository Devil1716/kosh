import 'package:flutter/material.dart';

import 'app.dart';
import 'core/network/firebase_gateway.dart';
import 'features/social/data/firestore_remote_data_source.dart';
import 'features/social/data/social_remote_data_source.dart';
import 'features/social/state/social_store.dart';
import 'state/wallet_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final cloud = await FirebaseGateway.bootstrap();
  final store = WalletStore();
  final social = SocialStore(
    remote: cloud
        ? FirestoreRemoteDataSource()
        : const DisabledRemoteDataSource(),
  );
  runApp(
    KoshApp(store: store, social: social, autoGuestWhenCloudMissing: false),
  );
  try {
    await Future.wait([store.hydrate(), social.hydrate()]);
  } catch (error, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack),
    );
  }
}
