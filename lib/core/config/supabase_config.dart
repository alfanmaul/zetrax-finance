/// Konfigurasi koneksi proyek Supabase untuk Zetrax Finance.
/// Nilai dapat di-override saat build lewat `--dart-define`.
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://heqnundqluiztzplctnu.supabase.co',
  );

  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_WQGu3E6Rsh75sSzJjv5hbw_CmLroK7H',
  );

  static const String restBaseUrl = '$url/rest/v1';

  static String get projectHost => Uri.tryParse(url)?.host ?? url;
}
