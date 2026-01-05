import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static Future<void> initialize() async {
    // TODO: Load from environment variables
    const supabaseUrl = 'https://cimzwptnfspczbaiqctp.supabase.co';
    const supabaseAnonKey =
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImNpbXp3cHRuZnNwY3piYWlxY3RwIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjU2MTI3NDIsImV4cCI6MjA4MTE4ODc0Mn0.57Wt6uIGElhBTAvn7ZlAdLIlimasHIE5eDqQeR9pTAs';

    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
}

