class MonthlyEarningsItem {
  final String month;
  final double amount;

  MonthlyEarningsItem({required this.month, required this.amount});

  factory MonthlyEarningsItem.fromJson(Map<String, dynamic> json) {
    return MonthlyEarningsItem(
      month: json['month']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'month': month,
        'amount': amount,
      };
}

class EarningsTransactionItem {
  final String id;
  final String title;
  final String type; // 'credit', 'debit'
  final double amount;
  final String date;
  final String status;
  final String? razorpayPayoutId;
  final String? utr;

  EarningsTransactionItem({
    required this.id,
    required this.title,
    required this.type,
    required this.amount,
    required this.date,
    required this.status,
    this.razorpayPayoutId,
    this.utr,
  });

  factory EarningsTransactionItem.fromJson(Map<String, dynamic> json) {
    return EarningsTransactionItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      type: json['type']?.toString() ?? 'credit',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      date: json['date']?.toString() ?? '',
      status: json['status']?.toString() ?? 'completed',
      razorpayPayoutId: json['razorpayPayoutId']?.toString(),
      utr: json['utr']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'type': type,
        'amount': amount,
        'date': date,
        'status': status,
        if (razorpayPayoutId != null) 'razorpayPayoutId': razorpayPayoutId,
        if (utr != null) 'utr': utr,
      };
}

class ExpertEarningsData {
  final double availableBalance;
  final double totalEarned;
  final double withdrawnAmount;
  final double pendingPayout;
  final double avgSessionValue;
  final String currency;
  final List<MonthlyEarningsItem> monthlyEarnings;
  final List<EarningsTransactionItem> recentTransactions;

  ExpertEarningsData({
    required this.availableBalance,
    required this.totalEarned,
    this.withdrawnAmount = 0.0,
    required this.pendingPayout,
    required this.avgSessionValue,
    required this.currency,
    required this.monthlyEarnings,
    required this.recentTransactions,
  });

  factory ExpertEarningsData.fromJson(Map<String, dynamic> json) {
    final months = json['monthlyEarnings'];
    final txs = json['recentTransactions'];

    return ExpertEarningsData(
      availableBalance: (json['availableBalance'] as num?)?.toDouble() ?? 0.0,
      totalEarned: (json['totalEarned'] as num?)?.toDouble() ?? 0.0,
      withdrawnAmount: (json['withdrawnAmount'] as num?)?.toDouble() ?? 0.0,
      pendingPayout: (json['pendingPayout'] as num?)?.toDouble() ?? 0.0,
      avgSessionValue: (json['avgSessionValue'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency']?.toString() ?? 'INR',
      monthlyEarnings: months is List
          ? months
              .whereType<Map<String, dynamic>>()
              .map((e) => MonthlyEarningsItem.fromJson(e))
              .toList()
          : [],
      recentTransactions: txs is List
          ? txs
              .whereType<Map<String, dynamic>>()
              .map((e) => EarningsTransactionItem.fromJson(e))
              .toList()
          : [],
    );
  }

  Map<String, dynamic> toJson() => {
        'availableBalance': availableBalance,
        'totalEarned': totalEarned,
        'withdrawnAmount': withdrawnAmount,
        'pendingPayout': pendingPayout,
        'avgSessionValue': avgSessionValue,
        'currency': currency,
        'monthlyEarnings': monthlyEarnings.map((e) => e.toJson()).toList(),
        'recentTransactions':
            recentTransactions.map((e) => e.toJson()).toList(),
      };
}

class PayoutMethodItem {
  final String id;
  final String type; // 'bank', 'upi'
  final String? accountHolder;
  final String? bankName;
  final String? accountNumberMasked;
  final String? ifscCode;
  final String? upiId;
  final bool isPrimary;
  final bool isVerified;

  PayoutMethodItem({
    required this.id,
    required this.type,
    this.accountHolder,
    this.bankName,
    this.accountNumberMasked,
    this.ifscCode,
    this.upiId,
    this.isPrimary = false,
    this.isVerified = true,
  });

  String get displayTitle => type == 'upi'
      ? (upiId?.isNotEmpty == true ? 'UPI ($upiId)' : 'UPI Virtual Address')
      : (bankName?.isNotEmpty == true ? bankName! : 'Bank Transfer');

  String get displaySubtitle => type == 'upi'
      ? (upiId ?? 'Instant UPI settlement')
      : '${accountNumberMasked ?? ''} ${ifscCode != null ? '• IFSC: $ifscCode' : ''}'.trim();

  factory PayoutMethodItem.fromJson(Map<String, dynamic> json) {
    return PayoutMethodItem(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? 'bank',
      accountHolder: json['accountHolder']?.toString(),
      bankName: json['bankName']?.toString(),
      accountNumberMasked: json['accountNumberMasked']?.toString(),
      ifscCode: json['ifscCode']?.toString(),
      upiId: json['upiId']?.toString(),
      isPrimary: json['isPrimary'] is bool ? json['isPrimary'] as bool : false,
      isVerified: json['isVerified'] is bool ? json['isVerified'] as bool : true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'accountHolder': accountHolder,
        'bankName': bankName,
        'accountNumberMasked': accountNumberMasked,
        'ifscCode': ifscCode,
        'upiId': upiId,
        'isPrimary': isPrimary,
        'isVerified': isVerified,
      };
}

class WithdrawalResult {
  final String withdrawalId;
  final String? receiptNumber;
  final double amount;
  final double fee;
  final double netAmount;
  final String status;
  final String destination;
  final String? razorpayPayoutId;
  final String? utr;
  final String? gatewayMode;
  final double? remainingBalance;
  final PayoutMethodItem? payoutMethod;
  final DateTime? requestedAt;

  WithdrawalResult({
    required this.withdrawalId,
    this.receiptNumber,
    required this.amount,
    required this.fee,
    required this.netAmount,
    required this.status,
    required this.destination,
    this.razorpayPayoutId,
    this.utr,
    this.gatewayMode,
    this.remainingBalance,
    this.payoutMethod,
    this.requestedAt,
  });

  factory WithdrawalResult.fromJson(Map<String, dynamic> json) {
    return WithdrawalResult(
      withdrawalId: json['withdrawalId']?.toString() ?? '',
      receiptNumber: json['receiptNumber']?.toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      fee: (json['fee'] as num?)?.toDouble() ?? 0.0,
      netAmount: (json['netAmount'] as num?)?.toDouble() ?? 0.0,
      status: json['status']?.toString() ?? 'processed',
      destination: json['destination']?.toString() ?? '',
      razorpayPayoutId: json['razorpayPayoutId']?.toString(),
      utr: json['utr']?.toString(),
      gatewayMode: json['gatewayMode']?.toString(),
      remainingBalance: (json['remainingBalance'] as num?)?.toDouble(),
      payoutMethod: json['payoutMethod'] is Map<String, dynamic>
          ? PayoutMethodItem.fromJson(
              json['payoutMethod'] as Map<String, dynamic>,
            )
          : null,
      requestedAt: json['requestedAt'] != null
          ? DateTime.tryParse(json['requestedAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'withdrawalId': withdrawalId,
        if (receiptNumber != null) 'receiptNumber': receiptNumber,
        'amount': amount,
        'fee': fee,
        'netAmount': netAmount,
        'status': status,
        'destination': destination,
        if (razorpayPayoutId != null) 'razorpayPayoutId': razorpayPayoutId,
        if (utr != null) 'utr': utr,
        if (gatewayMode != null) 'gatewayMode': gatewayMode,
        if (remainingBalance != null) 'remainingBalance': remainingBalance,
        if (payoutMethod != null) 'payoutMethod': payoutMethod!.toJson(),
        'requestedAt': requestedAt?.toIso8601String(),
      };
}

class PayoutReceiptData {
  final String receiptNumber;
  final String withdrawalId;
  final String status;
  final String currency;
  final double amount;
  final double fee;
  final double netAmount;
  final String destination;
  final String gateway;
  final String gatewayMode;
  final String? razorpayPayoutId;
  final String? utr;
  final String? expertName;
  final String? expertEmail;
  final String? expertPhone;
  final PayoutMethodItem? payoutMethod;
  final DateTime? requestedAt;
  final DateTime? issuedAt;

  const PayoutReceiptData({
    required this.receiptNumber,
    required this.withdrawalId,
    required this.status,
    required this.currency,
    required this.amount,
    required this.fee,
    required this.netAmount,
    required this.destination,
    required this.gateway,
    required this.gatewayMode,
    this.razorpayPayoutId,
    this.utr,
    this.expertName,
    this.expertEmail,
    this.expertPhone,
    this.payoutMethod,
    this.requestedAt,
    this.issuedAt,
  });

  factory PayoutReceiptData.fromJson(Map<String, dynamic> json) {
    final expertMap = json['expert'] is Map<String, dynamic>
        ? json['expert'] as Map<String, dynamic>
        : null;
    final methodMap = json['payoutMethod'] is Map<String, dynamic>
        ? json['payoutMethod'] as Map<String, dynamic>
        : null;

    return PayoutReceiptData(
      receiptNumber: json['receiptNumber']?.toString() ?? '',
      withdrawalId: json['withdrawalId']?.toString() ?? '',
      status: json['status']?.toString() ?? 'processed',
      currency: json['currency']?.toString() ?? 'INR',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      fee: (json['fee'] as num?)?.toDouble() ?? 0.0,
      netAmount: (json['netAmount'] as num?)?.toDouble() ?? 0.0,
      destination: json['destination']?.toString() ?? '',
      gateway: json['gateway']?.toString() ?? 'Razorpay',
      gatewayMode:
          json['gatewayMode']?.toString() ?? 'razorpay_test_sandbox',
      razorpayPayoutId: json['razorpayPayoutId']?.toString(),
      utr: json['utr']?.toString(),
      expertName: expertMap?['name']?.toString(),
      expertEmail: expertMap?['email']?.toString(),
      expertPhone: expertMap?['phone']?.toString(),
      payoutMethod: methodMap != null ? PayoutMethodItem.fromJson(methodMap) : null,
      requestedAt: json['requestedAt'] != null
          ? DateTime.tryParse(json['requestedAt'].toString())
          : null,
      issuedAt: json['issuedAt'] != null
          ? DateTime.tryParse(json['issuedAt'].toString())
          : null,
    );
  }

  String toFormattedProofText() {
    return '''
EXPERT ON FLOOR - OFFICIAL PAYOUT RECEIPT
-------------------------------------------
Receipt Number  : $receiptNumber
Withdrawal ID   : #$withdrawalId
Status          : ${status.toUpperCase()}
Net Amount      : ₹${netAmount.toStringAsFixed(2)} (Fee: ₹${fee.toStringAsFixed(2)})
Recipient       : ${expertName ?? 'Expert'} (${expertEmail ?? ''})
Destination     : $destination
Gateway         : $gateway ($gatewayMode)
Payout Ref ID   : ${razorpayPayoutId ?? 'N/A'}
UTR / Bank Ref  : ${utr ?? 'N/A'}
Date (UTC/ISO)  : ${requestedAt?.toIso8601String() ?? 'N/A'}
-------------------------------------------
Generated as settlement proof by Expert on Floor.
''';
  }
}
