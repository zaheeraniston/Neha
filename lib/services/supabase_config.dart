class SupabaseConfig {
  static const String url = 'https://cyeydcwmodfodrazozee.supabase.co';
  static const String publishableKey =
      'sb_publishable_SQ9qFlHkQk6uFw499pqInQ_62uC1wb3';
  static const String mediaBucket = 'neha-media';

  static Map<String, String> get headers => {
        'apikey': publishableKey,
        'Authorization': 'Bearer $publishableKey',
        'Content-Type': 'application/json',
      };
}
