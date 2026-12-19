/// API client and Supabase initialization foundation for Home Tutorly.
library;

export 'package:dio/dio.dart' show Dio, DioException, Response;
export 'package:supabase_flutter/supabase_flutter.dart'
    show
        AuthState,
        FunctionException,
        FunctionResponse,
        GoTrueClient,
        OtpType,
        PostgrestException,
        Session,
        Supabase,
        SupabaseClient,
        User;

export 'src/http/dio_client_factory.dart';
export 'src/supabase/supabase_initializer.dart';
