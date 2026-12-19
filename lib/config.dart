/// Datos del proyecto de Supabase. La "publishable key" es pública por
/// diseño: la seguridad la dan las reglas (RLS) de la base de datos.
/// Si están vacíos, la app funciona solo en local, sin cuentas.
abstract final class AppConfig {
  static const supabaseUrl = 'https://jqlwtibebdpcrcgxwjwm.supabase.co';
  static const supabaseKey = 'sb_publishable_PEzzA6dRm_oTZQghT4BZdA_6IW4QuhL';
}
