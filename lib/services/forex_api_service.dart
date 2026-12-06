import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/foundation.dart';

class ForexApiService {
  late final Dio dio;

  ForexApiService() {
    dio = Dio(
      BaseOptions(
        baseUrl: 'https://forex-api2.p.rapidapi.com',
        headers: {
          'X-RapidAPI-Key': dotenv.env['RAPIDAPI_KEY'] ?? '',
          'X-RapidAPI-Host': 'forex-api2.p.rapidapi.com',
        },
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 30),
      ),
    );
  }

  // GET Trader Sentiment
  Future<dynamic> getTraderSentiment() async {
    try {
      final response = await dio.get('/v2/sentiment/trader');

      return response.data;
    } on DioException catch (e) {
      throw Exception(
        e.response?.data ?? e.message ?? 'Trader sentiment request failed',
      );
    }
  }

  // GET Technical Sentiment
  Future<dynamic> getTechnicalSentiment() async {
    try {
      final response = await dio.get('/v2/sentiment/technical');

      return response.data;
    } on DioException catch (e) {
      throw Exception(
        e.response?.data ?? e.message ?? 'Technical sentiment request failed',
      );
    }
  }

  void dispose() {
    dio.close();
  }
}
