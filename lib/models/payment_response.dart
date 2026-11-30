class CashfreeSessionResponse {
  final bool success;
  final String? orderId;
  final String? paymentSessionId;
  final String? cfOrderId;
  final String? errorMessage;

  CashfreeSessionResponse({
    required this.success,
    this.orderId,
    this.paymentSessionId,
    this.cfOrderId,
    this.errorMessage,
  });

  factory CashfreeSessionResponse.success({
    required String orderId,
    required String paymentSessionId,
    String? cfOrderId,
  }) {
    return CashfreeSessionResponse(
      success: true,
      orderId: orderId,
      paymentSessionId: paymentSessionId,
      cfOrderId: cfOrderId,
    );
  }

  factory CashfreeSessionResponse.failure(String errorMessage) {
    return CashfreeSessionResponse(
      success: false,
      errorMessage: errorMessage,
    );
  }
}

class PaymentVerificationResponse {
  final bool success;
  final String orderId;
  final String status; // "PAID", "ACTIVE", "FAILED", "PENDING"
  final String? referenceId;
  final String? paymentMessage;

  PaymentVerificationResponse({
    required this.success,
    required this.orderId,
    required this.status,
    this.referenceId,
    this.paymentMessage,
  });

  bool get isPaid => status == 'PAID' || status == 'SUCCESS';
}
