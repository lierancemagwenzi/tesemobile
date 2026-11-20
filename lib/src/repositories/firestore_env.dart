import 'package:global_configuration/global_configuration.dart';

// Dev and prod currently share the same Firebase project, so Firestore collections aren't
// isolated by environment the way MySQL is. When a dev-created video/event happens to share a
// numeric id with a real prod one (both DBs have independent auto-increment sequences), their
// comments/live-chat end up living under the exact same Firestore document — dev testing
// "leaks" onto prod content. Environment-prefixing the root collection names below prevents
// that: non-prod builds always write under dev_*, so a prod id collision can never matter.
//
// This only covers Firestore comment/live-chat collections — it is not a general dev/prod
// switch. See app_settings.json for how api_base_url is chosen at build time.
const String _prodApiBaseUrl = 'https://api.tese.africa/api';

bool get isProdFirebaseEnv =>
    GlobalConfiguration().getValue('api_base_url') == _prodApiBaseUrl;

/// Root collection for video/audio/shorts comments — use instead of the literal 'videos'.
String get videosCollectionName => isProdFirebaseEnv ? 'videos' : 'dev_videos';

/// Root collection for live-event chat — use instead of the literal 'live-events'.
String get liveEventsCollectionName =>
    isProdFirebaseEnv ? 'live-events' : 'dev_live-events';
