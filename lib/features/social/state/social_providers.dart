import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'social_store.dart';

final socialStoreProvider = ChangeNotifierProvider<SocialStore>((ref) {
  throw StateError('SocialStore must be provided at the app root');
});
