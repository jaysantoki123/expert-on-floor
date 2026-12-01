import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/repositories/expert_earnings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('ExpertEarningsRepository Tests', () {
    test('getEarnings parses financial balances and monthly chart items', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.path, contains('/experts/earnings'));
        final responseBody = {
          'success': true,
          'data': {
            'availableBalance': 2450.0,
            'totalEarned': 18500.0,
            'pendingPayout': 500.0,
            'avgSessionValue': 95.0,
            'currency': 'INR',
            'monthlyEarnings': [
              {'month': 'Oct', 'amount': 6500.0}
            ],
            'recentTransactions': [],
          }
        };
        return http.Response(jsonEncode(responseBody), 200, headers: {'content-type': 'application/json'});
      });

      final repo = ExpertEarningsRepository(apiClient: ApiClient.withClient(mockClient));
      final earnings = await repo.getEarnings();

      expect(earnings.availableBalance, 2450.0);
      expect(earnings.totalEarned, 18500.0);
      expect(earnings.monthlyEarnings, hasLength(1));
    });

    test('getPayoutMethods returns list of bank and UPI payout accounts', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.path, contains('/experts/payout-methods'));
        final responseBody = {
          'success': true,
          'data': [
            {
              'id': 'p_1',
              'type': 'bank',
              'accountHolder': 'Rahul Sharma',
              'bankName': 'HDFC Bank',
              'accountNumberMasked': '•••• 4829',
              'ifscCode': 'HDFC0001234',
              'isPrimary': true,
            }
          ]
        };
        return http.Response(jsonEncode(responseBody), 200, headers: {'content-type': 'application/json'});
      });

      final repo = ExpertEarningsRepository(apiClient: ApiClient.withClient(mockClient));
      final methods = await repo.getPayoutMethods();

      expect(methods, hasLength(1));
      expect(methods.first.bankName, 'HDFC Bank');
      expect(methods.first.isPrimary, isTrue);
    });

    test('requestWithdrawal requests payout and returns WithdrawalResult', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, contains('/experts/withdraw'));
        final body = jsonDecode(request.body);
        expect(body['amount'], 1000.0);
        expect(body['payoutMethodId'], 'p_1');

        final responseBody = {
          'success': true,
          'data': {
            'withdrawalId': 'wd_123',
            'amount': 1000.0,
            'fee': 0.0,
            'netAmount': 1000.0,
            'status': 'PROCESSING',
            'destination': 'HDFC Bank •••• 4829',
            'requestedAt': '2026-11-19T10:00:00.000Z',
          }
        };
        return http.Response(jsonEncode(responseBody), 201, headers: {'content-type': 'application/json'});
      });

      final repo = ExpertEarningsRepository(apiClient: ApiClient.withClient(mockClient));
      final result = await repo.requestWithdrawal(1000.0, 'p_1');

      expect(result.withdrawalId, 'wd_123');
      expect(result.amount, 1000.0);
      expect(result.status, 'PROCESSING');
    });

    test('setDefaultPayoutMethod sends PATCH request successfully', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(request.url.path, contains('/experts/payout-methods/p_1/default'));
        return http.Response(jsonEncode({'success': true}), 200, headers: {'content-type': 'application/json'});
      });

      final repo = ExpertEarningsRepository(apiClient: ApiClient.withClient(mockClient));

      await expectLater(repo.setDefaultPayoutMethod('p_1'), completes);
    });
  });
}
