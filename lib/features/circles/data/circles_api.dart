import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api_config.dart';
import '../../../core/dio_provider.dart';
import '../domain/models.dart';

class CirclesApi {
  final Dio _dio;
  CirclesApi(this._dio);

  Future<List<Circle>> getCircles() async {
    final response = await _dio.get('${ApiConfig.baseUrl}/circles/');
    return (response.data as List).map((j) => Circle.fromJson(j)).toList();
  }

  Future<List<CircleMessage>> getMessages(int circleId) async {
    final response = await _dio.get('${ApiConfig.baseUrl}/circles/$circleId/messages');
    return (response.data as List).map((j) => CircleMessage.fromJson(j)).toList();
  }

  Future<CircleMessage> sendMessage(int circleId, String content) async {
    final response = await _dio.post(
      '${ApiConfig.baseUrl}/circles/$circleId/messages',
      data: {'content': content},
    );
    return CircleMessage.fromJson(response.data);
  }
}

final circlesApiProvider = Provider<CirclesApi>((ref) => CirclesApi(ref.watch(dioProvider)));

final circlesProvider = FutureProvider<List<Circle>>((ref) => ref.watch(circlesApiProvider).getCircles());

final circleMessagesProvider = FutureProvider.family<List<CircleMessage>, int>((ref, id) {
  return ref.watch(circlesApiProvider).getMessages(id);
});
