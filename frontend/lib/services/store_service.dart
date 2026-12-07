import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

import '../config/api_client.dart';
import '../models/store_models.dart';

class StoreService {
  static Future<List<Product>> products() async {
    final response = await ApiClient.dio.get('/products');
    return asRecordList(response.data).map(Product.fromJson).toList();
  }

  static Future<Product> product(int id) async {
    final response = await ApiClient.dio.get('/products/$id');
    return Product.fromJson(asRecord(response.data));
  }

  static Future<List<Category>> categories() async {
    final response = await ApiClient.dio.get('/categories');
    return asRecordList(response.data).map(Category.fromJson).toList();
  }

  static Future<List<ApiRecord>> getList(String path) async {
    final response = await ApiClient.dio.get(path);
    return asRecordList(response.data);
  }

  static Future<ApiRecord> getRecord(String path) async {
    final response = await ApiClient.dio.get(path);
    return asRecord(response.data);
  }

  static Future<void> post(String path, Map<String, dynamic> data) async {
    await ApiClient.dio.post(path, data: data);
  }

  static Future<ApiRecord> postRecord(
    String path,
    Map<String, dynamic> data,
  ) async {
    final response = await ApiClient.dio.post(path, data: data);
    return asRecord(response.data);
  }

  static Future<void> put(String path, Map<String, dynamic> data) async {
    await ApiClient.dio.put(path, data: data);
  }

  static Future<void> delete(String path) async {
    await ApiClient.dio.delete(path);
  }

  static Future<void> saveProduct({
    int? id,
    required Map<String, dynamic> fields,
    XFile? image,
  }) async {
    final form = FormData.fromMap({
      ...fields,
      if (image != null)
        'gambar': MultipartFile.fromBytes(
          await image.readAsBytes(),
          filename: image.name,
        ),
    });
    final options = Options(contentType: 'multipart/form-data');
    if (id == null) {
      await ApiClient.dio.post('/products', data: form, options: options);
    } else {
      await ApiClient.dio.put('/products/$id', data: form, options: options);
    }
  }
}
