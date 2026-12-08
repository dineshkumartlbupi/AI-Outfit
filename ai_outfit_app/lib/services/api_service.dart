import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import '../core/constants.dart';
import '../core/mock_data.dart';
import '../models/category.dart';
import '../models/garment.dart';
import '../models/sample_model.dart';
import '../models/tryon_job.dart';
import '../models/styling_options.dart';

class ApiService {
  final String baseUrl = AppConstants.apiBaseUrl;
  late final Dio _dio;

  ApiService() {
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
      ),
    )..interceptors.add(
        PrettyDioLogger(
          requestHeader: true,
          requestBody: true,
          responseBody: true,
          responseHeader: false,
          error: true,
          compact: true,
          maxWidth: 90,
          enabled: kDebugMode,
        ),
      );
  }

  dynamic _decodeBody(dynamic data) => data is String ? jsonDecode(data) : data;

  Future<List<CategoryItem>> getCategories() async {
    try {
      final res = await _dio.get('/categories');
      if (res.statusCode == 200) {
        final body = _decodeBody(res.data);
        if (body['success'] == true) {
          final list = body['data'] as List;
          return list.map((e) => CategoryItem.fromJson(e)).toList();
        }
      }
    } catch (_) {}
    return MockData.categories;
  }

  Future<List<GarmentTemplate>> getTemplates({
    String? category,
    String? search,
    FocusArea? focusArea,
  }) async {
    try {
      final queryParams = <String, String>{};
      if (category != null && category != 'all') queryParams['category'] = category;
      if (search != null && search.isNotEmpty) queryParams['search'] = search;
      if (focusArea != null) queryParams['focusArea'] = focusArea.apiValue;

      final res = await _dio.get('/templates', queryParameters: queryParams);

      if (res.statusCode == 200) {
        final body = _decodeBody(res.data);
        if (body['success'] == true) {
          final list = body['data'] as List;
          return list.map((e) => GarmentTemplate.fromJson(e)).toList();
        }
      }
    } catch (_) {}

    // Offline fallback
    var list = MockData.garments;
    if (category != null && category != 'all') {
      list = list.where((g) => g.category == category).toList();
    }
    if (focusArea != null) {
      list = list.where((g) => g.focusArea == focusArea).toList();
    }
    if (search != null && search.isNotEmpty) {
      final q = search.toLowerCase();
      list = list.where((g) =>
          g.name.toLowerCase().contains(q) ||
          g.description.toLowerCase().contains(q) ||
          g.tags.any((t) => t.toLowerCase().contains(q))).toList();
    }
    return list;
  }

  Future<List<SampleModel>> getSampleModels() async {
    try {
      final res = await _dio.get('/sample-models');
      if (res.statusCode == 200) {
        final body = _decodeBody(res.data);
        if (body['success'] == true) {
          final list = body['data'] as List;
          return list.map((e) => SampleModel.fromJson(e)).toList();
        }
      }
    } catch (_) {}
    return MockData.sampleModels;
  }

  Future<List<HairstyleOption>> getHairstyles() async {
    try {
      final res = await _dio.get('/hairstyles');
      if (res.statusCode == 200) {
        final body = _decodeBody(res.data);
        if (body['success'] == true) {
          final list = body['data'] as List;
          return list.map((e) => HairstyleOption.fromJson(e)).toList();
        }
      }
    } catch (_) {}
    return MockData.hairstyles;
  }

  Future<List<BeardOption>> getBeards() async {
    try {
      final res = await _dio.get('/beards');
      if (res.statusCode == 200) {
        final body = _decodeBody(res.data);
        if (body['success'] == true) {
          final list = body['data'] as List;
          return list.map((e) => BeardOption.fromJson(e)).toList();
        }
      }
    } catch (_) {}
    return MockData.beards;
  }

  Future<List<BackgroundOption>> getBackgrounds() async {
    try {
      final res = await _dio.get('/backgrounds');
      if (res.statusCode == 200) {
        final body = _decodeBody(res.data);
        if (body['success'] == true) {
          final list = body['data'] as List;
          return list.map((e) => BackgroundOption.fromJson(e)).toList();
        }
      }
    } catch (_) {}
    return MockData.backgrounds;
  }

  Future<String?> uploadImage(dynamic file) async {
    try {
      final formData = FormData.fromMap({
        'photo': await MultipartFile.fromFile(file.path),
      });
      final res = await _dio.post(
        '/upload',
        data: formData,
        options: Options(
          sendTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
        ),
      );
      if (res.statusCode == 200) {
        final body = _decodeBody(res.data);
        if (body['success'] == true && body['imageUrl'] != null) {
          return body['imageUrl'] as String;
        }
      }
    } catch (_) {
      try {
        final bytes = await file.readAsBytes();
        return 'data:image/jpeg;base64,${base64Encode(bytes)}';
      } catch (_) {}
    }
    return null;
  }

  Future<TryOnJob> submitTryOn({
    required String userImageUrl,
    String? mode,
    String? garmentId,
    String? garmentImageUrl,
    String? customGarmentUrl,
    required FocusArea focusArea,
    String? hairstyleId,
    String? beardId,
    String? backgroundId,
    bool? enhanceHD,
  }) async {
    try {
      final res = await _dio.post(
        '/tryon',
        data: {
          'userImageUrl': userImageUrl,
          'mode': mode,
          'garmentId': garmentId,
          'garmentImageUrl': garmentImageUrl,
          'customGarmentUrl': customGarmentUrl,
          'focusArea': focusArea.apiValue,
          'hairstyleId': hairstyleId,
          'beardId': beardId,
          'backgroundId': backgroundId,
          'enhanceHD': enhanceHD,
        },
        options: Options(receiveTimeout: const Duration(seconds: 20)),
      );

      if (res.statusCode == 200) {
        final body = _decodeBody(res.data);
        if (body['success'] == true) {
          return TryOnJob.fromJson(body['data']);
        }
      }
    } catch (_) {}

    return TryOnJob(
      id: 'local-${DateTime.now().millisecondsSinceEpoch}',
      status: JobStatus.queued,
      userImageUrl: userImageUrl,
      garmentId: garmentId,
      garmentImageUrl: customGarmentUrl ?? garmentImageUrl ?? userImageUrl,
      focusArea: focusArea,
      beforeImageUrl: userImageUrl,
      progress: 10,
      message: 'Processing style transformation...',
      createdAt: DateTime.now().toIso8601String(),
    );
  }

  Future<TryOnJob?> getJobStatus(String jobId) async {
    try {
      final res = await _dio.get(
        '/tryon/status/$jobId',
        options: Options(receiveTimeout: const Duration(seconds: 15)),
      );
      if (res.statusCode == 200) {
        final body = _decodeBody(res.data);
        if (body['success'] == true) {
          return TryOnJob.fromJson(body['data']);
        }
      }
    } catch (_) {}
    return null;
  }

  Future<bool> enhancePhoto(String jobId) async {
    try {
      final res = await _dio.post('/enhance', data: {'jobId': jobId});
      return res.statusCode == 200;
    } catch (_) {
      return true;
    }
  }

  Future<bool> changeBackground(String jobId, String backgroundId) async {
    try {
      final res = await _dio.post(
        '/change-background',
        data: {'jobId': jobId, 'backgroundId': backgroundId},
      );
      return res.statusCode == 200;
    } catch (_) {
      return true;
    }
  }

  Future<bool> saveLookToWardrobe({
    required String jobId,
    required String originalImageUrl,
    required String resultImageUrl,
    required String garmentName,
    required String category,
  }) async {
    try {
      final res = await _dio.post(
        '/wardrobe/save',
        data: {
          'jobId': jobId,
          'originalImageUrl': originalImageUrl,
          'resultImageUrl': resultImageUrl,
          'garmentName': garmentName,
          'category': category,
        },
        options: Options(receiveTimeout: const Duration(seconds: 5)),
      );

      return res.statusCode == 200;
    } catch (_) {
      return true;
    }
  }

  Future<List<WardrobeItem>> getWardrobe() async {
    try {
      final res = await _dio.get('/wardrobe');
      if (res.statusCode == 200) {
        final body = _decodeBody(res.data);
        if (body['success'] == true) {
          final list = body['data'] as List;
          return list.map((e) => WardrobeItem.fromJson(e)).toList();
        }
      }
    } catch (_) {}
    return [];
  }
}
