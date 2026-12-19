import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/teacher_models.dart';

/// Abstraction over platform document/image selection for verification uploads
/// and deterministic unit/widget testing.
abstract interface class TeacherFilePicker {
  /// Opens the platform picker restricted to PDF, JPEG, and PNG documents and
  /// returns `null` if cancelled by the user.
  Future<PickedUploadFile?> pickDocument();
}

/// Real `package:file_picker` implementation validating MIME extension, 5 MB
/// bucket limit, and loading file bytes safely for Supabase Storage upload.
class FilePickerTeacherDocumentPicker implements TeacherFilePicker {
  /// Creates a [FilePickerTeacherDocumentPicker].
  const FilePickerTeacherDocumentPicker();

  @override
  Future<PickedUploadFile?> pickDocument() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const <String>['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (file == null) {
      return null;
    }

    final mimeType = mimeTypeForFilename(file.name);
    if (mimeType == null) {
      throw const TeacherApiException(
        'Unsupported file type. Select a PDF, JPEG, or PNG document.',
        code: 'INVALID_MIME_TYPE',
      );
    }

    final knownLength = await file.length();
    if (knownLength != null &&
        knownLength > TeacherDocumentBucket.maxFileSizeBytes) {
      throw const TeacherApiException(
        'File exceeds the 5 MB bucket upload limit.',
        code: 'FILE_TOO_LARGE',
      );
    }

    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw const TeacherApiException(
        'Selected file could not be read or is empty.',
        code: 'EMPTY_FILE',
      );
    }
    if (bytes.length > TeacherDocumentBucket.maxFileSizeBytes) {
      throw const TeacherApiException(
        'File exceeds the 5 MB bucket upload limit.',
        code: 'FILE_TOO_LARGE',
      );
    }

    return PickedUploadFile(
      fileName: file.name,
      bytes: bytes,
      mimeType: mimeType,
    );
  }

  /// Derives strict bucket-approved MIME type from [fileName] extension.
  static String? mimeTypeForFilename(String fileName) {
    final lower = fileName.trim().toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.png')) return 'image/png';
    return null;
  }
}

/// Provides the active [TeacherFilePicker] used by upload workflows.
final teacherFilePickerProvider = Provider<TeacherFilePicker>(
  (ref) => const FilePickerTeacherDocumentPicker(),
);
