// Configuración pública del cliente (nunca incluir claves secretas aquí)
abstract final class AppEnv {
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://qlnskykyomywenkeimpq.supabase.co',
  );
  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_soJTrnYbYWR-k4wO1Cr3CQ_MfJmfZIG',
  );
  static const String stripePaymentLink = String.fromEnvironment(
    'STRIPE_PAYMENT_LINK',
    defaultValue: 'https://buy.stripe.com/4gM5kFfgMbbSdnh4121Nu00',
  );
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue:
        '849326374745-4cvahd75tnvooe1io5i829bgk3e18nrs.apps.googleusercontent.com',
  );
  static const int offlineGraceDays = 7;
}
