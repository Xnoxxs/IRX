/// Build-time configuration. Values can be overridden with
/// `--dart-define=SUPABASE_URL=...` and `--dart-define=SUPABASE_PUBLISHABLE_KEY=...`.
///
/// The publishable key is a public, client-side key. Authorization is enforced
/// by PostgreSQL Row-Level Security, never by keeping this value secret.
/// Never place service-role or secret keys here.
class AppConfig {
  const AppConfig._();

  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://ntfahosojgyyhkikjoow.supabase.co',
  );

  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_vyVQCUaSQQBvOe4ZoiLmQA_m59UaQCN',
  );

  static const partImagesBucket = 'part-images';

  /// Reference point for distances shown in the marketplace.
  static const distanceOrigin = 'Barcelona (Pl. Catalunya)';
}
