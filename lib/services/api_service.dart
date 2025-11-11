//
// import 'package:dio/dio.dart';
// import '../features/onboarding/models/experience_model.dart';
//
// class ApiService {
//   static const String baseUrl = 'https://staging.chamberofsecrets.8club.co/v1';
//
//   final Dio _dio;
//
//   ApiService() : _dio = Dio(BaseOptions(
//     baseUrl: baseUrl,
//     connectTimeout: const Duration(seconds: 10),
//     receiveTimeout: const Duration(seconds: 10),
//   )) {
//     // Add interceptors for logging (optional)
//     _dio.interceptors.add(LogInterceptor(
//       requestBody: true,
//       responseBody: true,
//     ));
//   }
//
//   Future<ExperienceResponse> getExperiences() async {
//     try {
//       final response = await _dio.get('/experiences?active=true');
//
//       if (response.statusCode == 200) {
//         return ExperienceResponse.fromJson(response.data);
//       } else {
//         throw DioException(
//           requestOptions: response.requestOptions,
//           response: response,
//           error: 'Failed to load experiences with status: ${response.statusCode}',
//         );
//       }
//     } on DioException catch (e) {
//       // Handle Dio-specific errors
//       if (e.response != null) {
//         throw Exception('Server error: ${e.response?.statusCode} - ${e.response?.statusMessage}');
//       } else {
//         throw Exception('Network error: ${e.message}');
//       }
//     } catch (e) {
//       throw Exception('Unexpected error: $e');
//     }
//   }
// }
import 'package:dio/dio.dart';
import '../features/onboarding/models/experience_model.dart';

class ApiService {
  static const String baseUrl = 'https://staging.chamberofsecrets.8club.co/v1';

  final Dio _dio;

  ApiService() : _dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  )) {
    _dio.interceptors.add(LogInterceptor(
      requestBody: true,
      responseBody: true,
    ));
  }

  Future<ExperienceResponse> getExperiences() async {
    try {
      final response = await _dio.get('/experiences?active=true');

      if (response.statusCode == 200) {
        return ExperienceResponse.fromJson(response.data);
      } else {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          error: 'Failed to load experiences with status: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      if (e.response != null) {
        throw Exception('Server error: ${e.response?.statusCode} - ${e.response?.statusMessage}');
      } else {
        throw Exception('Network error: ${e.message}');
      }
    } catch (e) {
      throw Exception('Unexpected error: $e');
    }
  }
}