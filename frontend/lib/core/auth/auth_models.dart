class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.shopId,
    required this.role,
  });

  final int id;
  final String name;
  final String email;
  final int shopId;
  final String role;

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
    id: _requiredInt(json, 'id'),
    name: _requiredString(json, 'name'),
    email: _requiredString(json, 'email'),
    shopId: _requiredInt(json, 'shop_id'),
    role: _requiredString(json, 'role'),
  );
}

class ShopProfile {
  const ShopProfile({
    required this.id,
    required this.name,
    required this.createdAt,
  });

  final int id;
  final String name;
  final DateTime createdAt;

  factory ShopProfile.fromJson(Map<String, dynamic> json) => ShopProfile(
    id: _requiredInt(json, 'id'),
    name: _requiredString(json, 'name'),
    createdAt: DateTime.parse(_requiredString(json, 'created_at')),
  );
}

class AuthSession {
  const AuthSession({required this.user, required this.shop});

  final AuthUser user;
  final ShopProfile shop;
}

int _requiredInt(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is int) return value;
  throw FormatException('Expected integer field: $key');
}

String _requiredString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String) return value;
  throw FormatException('Expected string field: $key');
}

Map<String, dynamic> jsonObject(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, value) {
      if (key is! String) {
        throw const FormatException('Invalid response object');
      }
      return MapEntry(key, value);
    });
  }
  throw const FormatException('Invalid response from server');
}
