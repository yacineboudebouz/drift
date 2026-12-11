import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../services/media_store.dart';

part 'media_providers.g.dart';

/// Owns the app's copies of picked media.
///
/// Keep-alive so the picker instance is reused; the plugin holds platform state.
@Riverpod(keepAlive: true)
MediaStore mediaStore(Ref ref) => MediaStore();
