import 'dart:convert';

import 'package:copei_coffee/core/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('ApiClient GET', () {
    test('decodes a successful envelope and returns data', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.queryParameters['action'], 'menu');
        return http.Response(
          jsonEncode({
            'ok': true,
            'data': [
              {'itemId': 'i1', 'name': 'Latte'},
            ],
          }),
          200,
        );
      });
      final api = ApiClient(client: client);
      final menu = await api.getMenu();
      expect(menu, hasLength(1));
      expect((menu.first as Map)['name'], 'Latte');
    });

    test('sends apiKey on every GET, including memberId-scoped reads', () async {
      final client = MockClient((request) async {
        expect(request.url.queryParameters['apiKey'], isNotEmpty);
        expect(request.url.queryParameters['memberId'], 'member-1');
        return http.Response(jsonEncode({'ok': true, 'data': []}), 200);
      });
      final api = ApiClient(client: client);
      await api.getMemberOrders('member-1');
    });

    test('throws ApiException with the server error message on ok:false', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'ok': false, 'error': 'Order not found: CP123'}),
          200,
        );
      });
      final api = ApiClient(client: client);
      await expectLater(
        () => api.getOrderStatus('CP123'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Order not found: CP123',
          ),
        ),
      );
    });

    test('throws a generic ApiException on an unrecognized response shape', () async {
      final client = MockClient((request) async {
        return http.Response(jsonEncode({'unexpected': true}), 200);
      });
      final api = ApiClient(client: client);
      await expectLater(
        () => api.getMenu(),
        throwsA(isA<ApiException>()),
      );
    });

    test('throws when the body is not valid JSON (e.g. an HTML error page)', () async {
      final client = MockClient((request) async {
        return http.Response('<!DOCTYPE html><html>Not Found</html>', 404);
      });
      final api = ApiClient(client: client);
      await expectLater(() => api.getMenu(), throwsFormatException);
    });
  });

  group('ApiClient POST', () {
    test('sends apiKey and action, decodes data', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        final sentBody = jsonDecode(request.body) as Map<String, dynamic>;
        expect(sentBody['action'], 'createOrder');
        expect(sentBody['apiKey'], isNotEmpty);
        expect(sentBody['items'], isA<List>());
        return http.Response(
          jsonEncode({
            'ok': true,
            'data': {'orderId': 'CP999', 'total': 12.5},
          }),
          200,
        );
      });
      final api = ApiClient(client: client);
      final result = await api.createOrder(
        items: [
          {'itemId': 'i1', 'quantity': 1},
        ],
        pickupTime: 'ASAP',
        guestName: 'Alice',
        guestPhone: '+60123456789',
      );
      expect(result['orderId'], 'CP999');
      expect(result['total'], 12.5);
    });

    test('propagates the server error message on refund failure', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'ok': false, 'error': 'Not authorized: not staff.'}),
          200,
        );
      });
      final api = ApiClient(client: client);
      await expectLater(
        () => api.refundOrder('CP123'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Not authorized: not staff.',
          ),
        ),
      );
    });

    test('omits optional fields that were not provided', () async {
      final client = MockClient((request) async {
        final sentBody = jsonDecode(request.body) as Map<String, dynamic>;
        expect(sentBody.containsKey('memberId'), isFalse);
        expect(sentBody.containsKey('voucherCode'), isFalse);
        return http.Response(jsonEncode({'ok': true, 'data': {}}), 200);
      });
      final api = ApiClient(client: client);
      await api.createOrder(items: const [], pickupTime: 'ASAP');
    });
  });

  group('ApiClient admin methods', () {
    test('createNotification sends staffEmail and the message fields', () async {
      final client = MockClient((request) async {
        final sentBody = jsonDecode(request.body) as Map<String, dynamic>;
        expect(sentBody['action'], 'createNotification');
        expect(sentBody['staffEmail'], 'staff@example.com');
        expect(sentBody['title'], 'Hello');
        expect(sentBody['body'], 'World');
        expect(sentBody.containsKey('memberId'), isFalse);
        return http.Response(
          jsonEncode({
            'ok': true,
            'data': {'notificationId': 'ntf1', 'targetAudience': 'all'},
          }),
          200,
        );
      });
      final api = ApiClient(client: client);
      final result = await api.createNotification(
        staffEmail: 'staff@example.com',
        title: 'Hello',
        body: 'World',
      );
      expect(result['targetAudience'], 'all');
    });

    test('getAllOrders sends staffEmail as a query param', () async {
      final client = MockClient((request) async {
        expect(request.url.queryParameters['action'], 'adminOrders');
        expect(request.url.queryParameters['staffEmail'], 'staff@example.com');
        return http.Response(jsonEncode({'ok': true, 'data': []}), 200);
      });
      final api = ApiClient(client: client);
      final orders = await api.getAllOrders('staff@example.com');
      expect(orders, isEmpty);
    });
  });
}
