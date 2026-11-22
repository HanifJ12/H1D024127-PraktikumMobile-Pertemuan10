class Login {
  int? code;
  bool? status;
  String? token;
  int? userID;
  String? userEmail;

  Login({this.code, this.status, this.token, this.userID, this.userEmail});

  factory Login.fromJson(Map<String, dynamic> obj) {
    final code = _parseInt(obj['code']);
    final status = _parseBool(obj['status']);
    final data = obj['data'];

    if (data is Map<String, dynamic>) {
      final user = data['user'];
      return Login(
        code: code,
        status: status,
        token: data['token']?.toString(),
        userID: user is Map<String, dynamic> ? _parseInt(user['id']) : null,
        userEmail: user is Map<String, dynamic>
            ? user['email']?.toString()
            : null,
      );
    }

    return Login(code: code, status: status);
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    return int.tryParse(value.toString());
  }

  static bool? _parseBool(dynamic value) {
    if (value == null) return null;
    if (value is bool) return value;
    if (value is int) return value != 0;
    final normalized = value.toString().toLowerCase();
    if (normalized == 'true' || normalized == '1') return true;
    if (normalized == 'false' || normalized == '0') return false;
    return null;
  }
}
