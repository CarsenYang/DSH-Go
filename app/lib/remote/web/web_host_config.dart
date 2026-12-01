import 'dart:math' as math;

/// One saved Web host: a DSH that already runs behind an HTTP login gateway,
/// reached by address and username/password over HTTPS instead of an SSH
/// tunnel. The gateway's session cookie lives in the SecretStore, never here.
class WebHostConfig {
  const WebHostConfig({
    required this.id,
    required this.name,
    required this.baseUrl,
    this.username = '',
  });

  /// Stable id (`web-<hex>`); also the secret-store namespace.
  final String id;

  /// What the person calls it ("家里的 NAS").
  final String name;

  /// Origin only (`https://dsh.fieldhub.cn`): no path, query or trailing slash.
  final String baseUrl;

  /// Gateway username. The password is never stored; it is only used to mint
  /// the session cookie when the person signs in.
  final String username;

  Uri get uri => Uri.parse(baseUrl);

  /// What the row shows under the name.
  String get address => baseUrl;

  /// Fields that need a new session when they change (the name doesn't).
  String get connectionKey => baseUrl;

  WebHostConfig copyWith({String? name, String? baseUrl, String? username}) => WebHostConfig(
    id: id,
    name: name ?? this.name,
    baseUrl: baseUrl ?? this.baseUrl,
    username: username ?? this.username,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'baseUrl': baseUrl,
    'username': username,
  };

  static WebHostConfig? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final name = raw['name'];
    final baseUrl = raw['baseUrl'];
    if (id is! String || id.isEmpty || name is! String || name.isEmpty || baseUrl is! String) return null;
    final username = raw['username'];
    return WebHostConfig(
      id: id,
      name: name,
      baseUrl: baseUrl,
      username: username is String ? username : '',
    );
  }

  static String newId() {
    final random = math.Random.secure();
    final hex = List.generate(8, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    return 'web-$hex';
  }

  /// Normalizes what a person typed into an origin: adds a scheme when it is
  /// missing, drops a trailing slash, and refuses anything that is not an
  /// http(s) origin. Null when the input cannot be an address.
  static String? normalizeBaseUrl(String raw) {
    var text = raw.trim();
    if (text.isEmpty) return null;
    if (!text.contains('://')) text = 'https://$text';
    final uri = Uri.tryParse(text);
    if (uri == null || uri.host.isEmpty) return null;
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;
    if (uri.hasQuery || uri.hasFragment) return null;
    if (uri.path.isNotEmpty && uri.path != '/') return null;
    if (uri.userInfo.isNotEmpty) return null;
    final origin = Uri(scheme: uri.scheme, host: uri.host, port: uri.hasPort ? uri.port : null);
    return origin.toString();
  }
}

/// Secret-store keys for one Web host.
class WebHostSecrets {
  const WebHostSecrets._();

  /// The gateway session cookie value (`dsh_login=<id>`); a bearer credential.
  static String cookieKey(String id) => 'web.$id.cookie';
}
