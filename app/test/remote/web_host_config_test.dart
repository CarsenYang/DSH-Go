import 'package:dsh_app/remote/web/web_host_config.dart';
import 'package:dsh_app/remote/web/web_login.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WebHostConfig.normalizeBaseUrl', () {
    test('adds a scheme to a bare host and keeps the origin', () {
      expect(WebHostConfig.normalizeBaseUrl('dsh.fieldhub.cn'), 'https://dsh.fieldhub.cn');
      expect(WebHostConfig.normalizeBaseUrl(' https://dsh.fieldhub.cn/ '), 'https://dsh.fieldhub.cn');
      expect(WebHostConfig.normalizeBaseUrl('http://192.168.1.20:3081'), 'http://192.168.1.20:3081');
      expect(WebHostConfig.normalizeBaseUrl('https://example.com:8443/'), 'https://example.com:8443');
    });

    test('refuses anything that is not an http(s) origin', () {
      expect(WebHostConfig.normalizeBaseUrl(''), isNull);
      expect(WebHostConfig.normalizeBaseUrl('   '), isNull);
      expect(WebHostConfig.normalizeBaseUrl('ftp://example.com'), isNull);
      expect(WebHostConfig.normalizeBaseUrl('https://example.com/dsh'), isNull);
      expect(WebHostConfig.normalizeBaseUrl('https://example.com/?token=x'), isNull);
      expect(WebHostConfig.normalizeBaseUrl('https://user:pw@example.com'), isNull);
    });
  });

  group('WebHostConfig json', () {
    test('round-trips the fields the host list needs', () {
      const config = WebHostConfig(id: 'web-1', name: '家里的 NAS', baseUrl: 'https://dsh.fieldhub.cn', username: 'admin');
      final again = WebHostConfig.fromJson(config.toJson());
      expect(again, isNotNull);
      expect(again!.id, config.id);
      expect(again.name, config.name);
      expect(again.baseUrl, config.baseUrl);
      expect(again.username, config.username);
      expect(again.connectionKey, config.baseUrl);
    });

    test('drops entries without an id, name or address', () {
      expect(WebHostConfig.fromJson(null), isNull);
      expect(WebHostConfig.fromJson({'id': '', 'name': 'x', 'baseUrl': 'https://a'}), isNull);
      expect(WebHostConfig.fromJson({'id': 'web-1', 'name': '', 'baseUrl': 'https://a'}), isNull);
      expect(WebHostConfig.fromJson({'id': 'web-1', 'name': 'x'}), isNull);
    });
  });

  test('login form body encodes both fields and keeps the destination root', () {
    expect(
      loginFormBody(username: 'admin', password: 'p&ss word'),
      'username=admin&password=p%26ss+word&next=%2F',
    );
  });
}
