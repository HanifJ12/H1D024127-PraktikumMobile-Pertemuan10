import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:tokokita/helpers/app_exception.dart';
import 'package:tokokita/helpers/user_info.dart';

class Api {
  final http.Client? client;

  Api({this.client});

  Uri _parseUri(dynamic url) {
    return url is Uri ? url : Uri.parse(url.toString());
  }

  Map<String, String> _buildHeaders(String? token) {
    return {
      if (token != null) HttpHeaders.authorizationHeader: 'Bearer $token',
    };
  }

  Future<dynamic> post(dynamic url, dynamic data) async {
    final token = await UserInfo().getToken();
    dynamic responseJson;
    try {
      final uri = _parseUri(url);
      final headers = _buildHeaders(token);
      final response = client != null
          ? await client!.post(uri, body: data, headers: headers)
          : await http.post(uri, body: data, headers: headers);
      responseJson = _returnResponse(response);
    } on SocketException {
      throw FetchDataException('No Internet connection');
    }
    return responseJson;
  }

  Future<dynamic> get(dynamic url) async {
    final token = await UserInfo().getToken();
    dynamic responseJson;
    try {
      final uri = _parseUri(url);
      final headers = _buildHeaders(token);
      final response = client != null
          ? await client!.get(uri, headers: headers)
          : await http.get(uri, headers: headers);
      responseJson = _returnResponse(response);
    } on SocketException {
      throw FetchDataException('No Internet connection');
    }
    return responseJson;
  }

  Future<dynamic> put(dynamic url, dynamic data) async {
    final token = await UserInfo().getToken();
    dynamic responseJson;
    try {
      final uri = _parseUri(url);
      final headers = _buildHeaders(token);
      final response = client != null
          ? await client!.put(uri, body: data, headers: headers)
          : await http.put(uri, body: data, headers: headers);
      responseJson = _returnResponse(response);
    } on SocketException {
      throw FetchDataException('No Internet connection');
    }
    return responseJson;
  }

  Future<dynamic> delete(dynamic url) async {
    final token = await UserInfo().getToken();
    dynamic responseJson;
    try {
      final uri = _parseUri(url);
      final headers = _buildHeaders(token);
      final response = client != null
          ? await client!.delete(uri, headers: headers)
          : await http.delete(uri, headers: headers);
      responseJson = _returnResponse(response);
    } on SocketException {
      throw FetchDataException('No Internet connection');
    }
    return responseJson;
  }

  dynamic _returnResponse(http.Response response) {
    switch (response.statusCode) {
      case 200:
      case 201:
        return response;
      case 400:
        throw BadRequestException(response.body.toString());
      case 401:
      case 403:
        throw UnauthorisedException(response.body.toString());
      case 422:
        throw InvalidInputException(response.body.toString());
      case 500:
      default:
        throw FetchDataException(
          'Error occured while Communication with Server with StatusCode : ${response.statusCode}',
        );
    }
  }
}
