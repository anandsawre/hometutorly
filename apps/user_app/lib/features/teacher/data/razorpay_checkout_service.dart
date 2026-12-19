import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

/// Request parameters passed into Razorpay Standard Checkout.
///
/// Only public `keyId` and server-created order details are accepted.
/// Secret keys must NEVER enter Flutter application code.
@immutable
class RazorpayCheckoutRequest {
  /// Creates a [RazorpayCheckoutRequest].
  const RazorpayCheckoutRequest({
    required this.keyId,
    required this.localOrderId,
    required this.gatewayOrderId,
    required this.matchId,
    required this.amountMinor,
    required this.currency,
    required this.description,
    this.prefillEmail,
    this.prefillPhone,
  });

  /// Public Razorpay Key ID (`rzp_test_...` / `rzp_live_...`) from server.
  final String keyId;

  /// Local `payment_orders.id` UUID.
  final String localOrderId;

  /// Gateway `order_...` ID created by `create-payment-order`.
  final String gatewayOrderId;

  /// Match UUID being unlocked.
  final String matchId;

  /// Server-authoritative payable amount in minor units (paise).
  final int amountMinor;

  /// Currency code (`INR`).
  final String currency;

  /// Checkout sheet description.
  final String description;

  /// Optional teacher email prefill.
  final String? prefillEmail;

  /// Optional teacher phone prefill.
  final String? prefillPhone;
}

/// Outcome emitted by [RazorpayCheckoutService.openCheckout].
sealed class CheckoutOutcome {
  /// Base constructor for [CheckoutOutcome].
  const CheckoutOutcome();
}

/// Native SDK reported payment completion callback (still unverified until backend checks).
final class CheckoutSuccess extends CheckoutOutcome {
  /// Creates a [CheckoutSuccess].
  const CheckoutSuccess({
    required this.gatewayPaymentId,
    required this.gatewayOrderId,
    required this.gatewaySignature,
  });

  /// Razorpay payment ID (`pay_...`).
  final String gatewayPaymentId;

  /// Razorpay order ID (`order_...`).
  final String gatewayOrderId;

  /// Checkout HMAC signature verified later by `verify-payment`.
  final String gatewaySignature;
}

/// User dismissed or cancelled Razorpay checkout before completing payment.
final class CheckoutCancelled extends CheckoutOutcome {
  /// Creates a [CheckoutCancelled].
  const CheckoutCancelled({required this.message});

  /// Cancellation reason message.
  final String message;
}

/// Checkout failed due to card/UPI failure, invalid callback, network error, or unsupported platform.
final class CheckoutFailure extends CheckoutOutcome {
  /// Creates a [CheckoutFailure].
  const CheckoutFailure({
    required this.code,
    required this.message,
    this.isUnsupportedPlatform = false,
  });

  /// Razorpay SDK or client error code.
  final int code;

  /// User-facing failure reason.
  final String message;

  /// Whether the current platform (e.g. Windows/Web) cannot launch native `razorpay_flutter`.
  final bool isUnsupportedPlatform;
}

/// User selected an external wallet flow inside Razorpay checkout.
final class CheckoutExternalWallet extends CheckoutOutcome {
  /// Creates a [CheckoutExternalWallet].
  const CheckoutExternalWallet({required this.walletName});

  /// Selected external wallet name.
  final String walletName;
}

/// Contract abstracting Razorpay SDK checkout for native execution and deterministic testing.
abstract interface class RazorpayCheckoutService {
  /// Whether native Razorpay checkout can execute on the active platform.
  bool get isSupportedOnCurrentPlatform;

  /// Opens Razorpay Checkout for [request] and awaits the SDK callback outcome.
  Future<CheckoutOutcome> openCheckout(RazorpayCheckoutRequest request);
}

/// Production Razorpay SDK wrapper backed by `package:razorpay_flutter/razorpay_flutter.dart`.
class FlutterRazorpayCheckoutService implements RazorpayCheckoutService {
  /// Creates a [FlutterRazorpayCheckoutService].
  FlutterRazorpayCheckoutService({
    Razorpay Function()? razorpayFactory,
    bool Function()? platformSupportedCheck,
  })  : _razorpayFactory = razorpayFactory ?? Razorpay.new,
        _platformSupportedCheck =
            platformSupportedCheck ?? _defaultPlatformSupport;

  final Razorpay Function() _razorpayFactory;
  final bool Function() _platformSupportedCheck;

  Completer<CheckoutOutcome>? _inFlightCompleter;

  static bool _defaultPlatformSupport() {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  @override
  bool get isSupportedOnCurrentPlatform => _platformSupportedCheck();

  /// Normalizes a native [PaymentSuccessResponse] into [CheckoutOutcome].
  ///
  /// Rejects blank or missing callback fields before `verify-payment` can be
  /// tricked by malformed payloads.
  @visibleForTesting
  static CheckoutOutcome normalizeSuccessResponse(
    PaymentSuccessResponse response,
  ) {
    final paymentId = response.paymentId?.trim() ?? '';
    final orderId = response.orderId?.trim() ?? '';
    final signature = response.signature?.trim() ?? '';

    if (paymentId.isEmpty || orderId.isEmpty || signature.isEmpty) {
      return const CheckoutFailure(
        code: Razorpay.UNKNOWN_ERROR,
        message:
            'Incomplete checkout callback received from Razorpay. Verify payment status with the server.',
      );
    }

    return CheckoutSuccess(
      gatewayPaymentId: paymentId,
      gatewayOrderId: orderId,
      gatewaySignature: signature,
    );
  }

  /// Normalizes a native [PaymentFailureResponse] into [CheckoutOutcome].
  @visibleForTesting
  static CheckoutOutcome normalizeFailureResponse(
    PaymentFailureResponse response,
  ) {
    final code = response.code ?? Razorpay.UNKNOWN_ERROR;
    final rawMessage = response.message?.trim() ?? '';

    if (code == Razorpay.PAYMENT_CANCELLED) {
      return CheckoutCancelled(
        message: rawMessage.isEmpty
            ? 'Payment checkout was cancelled before completion.'
            : rawMessage,
      );
    }

    return CheckoutFailure(
      code: code,
      message: rawMessage.isEmpty
          ? 'Payment failed during checkout (code $code).'
          : rawMessage,
    );
  }

  /// Normalizes an [ExternalWalletResponse] into [CheckoutOutcome].
  @visibleForTesting
  static CheckoutOutcome normalizeExternalWalletResponse(
    ExternalWalletResponse response,
  ) {
    return CheckoutExternalWallet(
      walletName: response.walletName?.trim().isNotEmpty == true
          ? response.walletName!.trim()
          : 'external_wallet',
    );
  }

  @override
  Future<CheckoutOutcome> openCheckout(RazorpayCheckoutRequest request) async {
    if (!isSupportedOnCurrentPlatform) {
      return const CheckoutFailure(
        code: Razorpay.INCOMPATIBLE_PLUGIN,
        isUnsupportedPlatform: true,
        message:
            'Razorpay native checkout is supported on Android and iOS devices only. '
            'You can still check payment verification status if payment was completed elsewhere.',
      );
    }

    if (request.keyId.trim().isEmpty ||
        request.gatewayOrderId.trim().isEmpty ||
        request.amountMinor <= 0) {
      return const CheckoutFailure(
        code: Razorpay.INVALID_OPTIONS,
        message: 'Server payment order details are incomplete.',
      );
    }

    if (_inFlightCompleter != null && !_inFlightCompleter!.isCompleted) {
      return const CheckoutFailure(
        code: Razorpay.INVALID_OPTIONS,
        message: 'A Razorpay checkout session is already in progress.',
      );
    }

    final completer = Completer<CheckoutOutcome>();
    _inFlightCompleter = completer;

    final razorpay = _razorpayFactory();

    void completeOnce(CheckoutOutcome outcome) {
      if (!completer.isCompleted) {
        completer.complete(outcome);
      }
    }

    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (dynamic response) {
      if (response is PaymentSuccessResponse) {
        completeOnce(normalizeSuccessResponse(response));
      } else {
        completeOnce(
          const CheckoutFailure(
            code: Razorpay.UNKNOWN_ERROR,
            message: 'Unexpected Razorpay success callback format.',
          ),
        );
      }
    });

    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (dynamic response) {
      if (response is PaymentFailureResponse) {
        completeOnce(normalizeFailureResponse(response));
      } else {
        completeOnce(
          const CheckoutFailure(
            code: Razorpay.UNKNOWN_ERROR,
            message: 'Unexpected Razorpay failure callback format.',
          ),
        );
      }
    });

    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (dynamic response) {
      if (response is ExternalWalletResponse) {
        completeOnce(normalizeExternalWalletResponse(response));
      } else {
        completeOnce(
          const CheckoutExternalWallet(walletName: 'external_wallet'),
        );
      }
    });

    final prefill = <String, String>{
      if (request.prefillEmail != null &&
          request.prefillEmail!.trim().isNotEmpty)
        'email': request.prefillEmail!.trim(),
      if (request.prefillPhone != null &&
          request.prefillPhone!.trim().isNotEmpty)
        'contact': request.prefillPhone!.trim(),
    };

    final options = <String, Object?>{
      'key': request.keyId.trim(),
      'amount': request.amountMinor,
      'currency': request.currency,
      'order_id': request.gatewayOrderId.trim(),
      'name': 'Home Tutorly',
      'description': request.description,
      'notes': <String, String>{
        'order_id': request.localOrderId,
        'match_id': request.matchId,
      },
      if (prefill.isNotEmpty) 'prefill': prefill,
    };

    try {
      razorpay.open(options);
      return await completer.future;
    } on MissingPluginException {
      return const CheckoutFailure(
        code: Razorpay.INCOMPATIBLE_PLUGIN,
        isUnsupportedPlatform: true,
        message:
            'Razorpay native plugin is unavailable on this runtime platform.',
      );
    } on PlatformException catch (error) {
      return CheckoutFailure(
        code: Razorpay.UNKNOWN_ERROR,
        message: error.message ?? 'Unable to open Razorpay Checkout.',
      );
    } finally {
      razorpay.clear();
      if (identical(_inFlightCompleter, completer)) {
        _inFlightCompleter = null;
      }
    }
  }
}
