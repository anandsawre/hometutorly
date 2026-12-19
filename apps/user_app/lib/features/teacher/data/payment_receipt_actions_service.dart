import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/teacher_payment_models.dart';

/// Abstraction for sharing, printing, and saving verified payment receipts.
abstract interface class PaymentReceiptActionsService {
  /// Shares a backend-verified payment receipt summary.
  Future<ReceiptActionOutcome> shareReceipt(TeacherPaymentRecord record);

  /// Generates and prepares a print-ready PDF copy of a verified receipt.
  Future<ReceiptActionOutcome> printReceipt(TeacherPaymentRecord record);

  /// Generates and saves a verified receipt as a PDF document.
  Future<ReceiptActionOutcome> savePdfReceipt(TeacherPaymentRecord record);
}

/// Default implementation using pure-Dart `%PDF-1.4` generation, clipboard
/// formatting, and `package:file_picker` cross-platform save dialogs without
/// adding extra binary dependencies.
class DefaultPaymentReceiptActionsService
    implements PaymentReceiptActionsService {
  /// Creates a [DefaultPaymentReceiptActionsService].
  const DefaultPaymentReceiptActionsService();

  @override
  Future<ReceiptActionOutcome> shareReceipt(TeacherPaymentRecord record) async {
    final text = ReceiptDocumentBuilder.buildPlainTextReceipt(record);
    await Clipboard.setData(ClipboardData(text: text));
    return ReceiptActionOutcome(
      message:
          'Verified receipt summary (${record.receiptReference}) copied to clipboard for sharing.',
    );
  }

  @override
  Future<ReceiptActionOutcome> printReceipt(TeacherPaymentRecord record) async {
    return _exportPdf(
      record,
      dialogTitle: 'Export Print-Ready Receipt PDF',
      successPrefix: 'Print-ready receipt PDF exported',
      cancelMessage: 'Print receipt export cancelled.',
    );
  }

  @override
  Future<ReceiptActionOutcome> savePdfReceipt(
    TeacherPaymentRecord record,
  ) async {
    return _exportPdf(
      record,
      dialogTitle: 'Save Payment Receipt PDF',
      successPrefix: 'Receipt PDF saved',
      cancelMessage: 'Receipt PDF download cancelled.',
    );
  }

  Future<ReceiptActionOutcome> _exportPdf(
    TeacherPaymentRecord record, {
    required String dialogTitle,
    required String successPrefix,
    required String cancelMessage,
  }) async {
    final bytes = ReceiptDocumentBuilder.buildPdfBytes(record);
    final fileName = '${record.receiptReference}.pdf';
    final savedUri = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: 'application/pdf',
      dialogTitle: dialogTitle,
    );

    if (savedUri == null) {
      return ReceiptActionOutcome(
        message: cancelMessage,
        cancelled: true,
      );
    }

    return ReceiptActionOutcome(
      message: '$successPrefix ($fileName).',
      savedPathOrUri: savedUri.toString(),
    );
  }
}

/// Provides [PaymentReceiptActionsService] for receipt Share/Print/PDF flows.
final paymentReceiptActionsProvider = Provider<PaymentReceiptActionsService>(
  (ref) => const DefaultPaymentReceiptActionsService(),
);
