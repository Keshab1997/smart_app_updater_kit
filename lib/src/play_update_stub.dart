import 'play_update_models.dart';

Future<PlayUpdateAvailability> platformCheckPlayUpdate() async =>
    const PlayUpdateAvailability.none();

Future<String?> platformStartFlexiblePlayUpdate() async =>
    'play_in_app_update_unsupported_on_web';

Future<String?> platformCompletePlayUpdate() async =>
    'play_in_app_update_unsupported_on_web';
