import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

String get defaultApiBaseUrl {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:8080';
  }
  return 'http://localhost:8080';
}

class Item {
  const Item({required this.id, required this.title});

  final int id;
  final String title;

  factory Item.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    if (id is! int || title is! String) {
      throw const FormatException('Respuesta inválida del backend.');
    }
    return Item(id: id, title: title);
  }
}

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ItemApi {
  ItemApi({http.Client? client, Uri? baseUri})
    : _client = client ?? http.Client(),
      _baseUri = baseUri ?? Uri.parse(defaultApiBaseUrl);

  final http.Client _client;
  final Uri _baseUri;

  Future<List<Item>> getAll() async {
    final response = await _client.get(_itemsUri);
    _checkResponse(response);
    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw const FormatException('El backend devolvió una lista inválida.');
    }
    return decoded.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('El backend devolvió una tarea inválida.');
      }
      return Item.fromJson(item);
    }).toList();
  }

  Future<Item> create(String title) async {
    final response = await _client.post(
      _itemsUri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'title': title}),
    );
    _checkResponse(response);
    return Item.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<Item> update(int id, String title) async {
    final response = await _client.put(
      _itemUri(id),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'title': title}),
    );
    _checkResponse(response);
    return Item.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<void> delete(int id) async {
    final response = await _client.delete(_itemUri(id));
    _checkResponse(response);
  }

  Uri get _itemsUri => _baseUri.resolve('/items');

  Uri _itemUri(int id) => _baseUri.resolve('/items/$id');

  void _checkResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    var message = 'Error del backend (${response.statusCode}).';
    try {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic> && body['error'] is String) {
        message = body['error'] as String;
      }
    } on FormatException {
      // Keep the HTTP status message when the server response is not JSON.
    }
    throw ApiException(message);
  }

  void dispose() => _client.close();
}
