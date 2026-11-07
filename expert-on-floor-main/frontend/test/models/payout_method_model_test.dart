import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/models/expert_earnings_model.dart';

void main() {
  group('PayoutMethodItem Model Tests', () {
    test('fromJson parses bank account correctly', () {
      final json = {
        'id': 'p_1',
        'type': 'bank',
        'accountHolder': 'Rahul Sharma',
        'bankName': 'HDFC Bank',
        'accountNumberMasked': '•••• 4829',
        'ifscCode': 'HDFC0001234',
        'isPrimary': true,
      };

      final method = PayoutMethodItem.fromJson(json);

      expect(method.id, 'p_1');
      expect(method.type, 'bank');
      expect(method.accountHolder, 'Rahul Sharma');
      expect(method.bankName, 'HDFC Bank');
      expect(method.accountNumberMasked, '•••• 4829');
      expect(method.ifscCode, 'HDFC0001234');
      expect(method.isPrimary, isTrue);
    });

    test('fromJson parses UPI ID correctly', () {
      final json = {
        'id': 'p_2',
        'type': 'upi',
        'upiId': 'expert@okaxis',
        'isPrimary': false,
      };

      final method = PayoutMethodItem.fromJson(json);

      expect(method.id, 'p_2');
      expect(method.type, 'upi');
      expect(method.upiId, 'expert@okaxis');
      expect(method.isPrimary, isFalse);
    });

    test('toJson serializes payout method accurately', () {
      final method = PayoutMethodItem(
        id: 'p_upi_1',
        type: 'upi',
        upiId: 'mentor@upi',
        isPrimary: true,
      );

      final map = method.toJson();
      expect(map['id'], 'p_upi_1');
      expect(map['type'], 'upi');
      expect(map['upiId'], 'mentor@upi');
      expect(map['isPrimary'], isTrue);
    });
  });
}
