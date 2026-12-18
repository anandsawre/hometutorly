import 'package:json_annotation/json_annotation.dart';

/// Account lifecycle states matching PostgreSQL `public.account_status`.
@JsonEnum(fieldRename: FieldRename.snake)
enum AccountStatus {
  /// Normal active account allowed to perform authorized actions.
  active,

  /// Account blocked by an administrator.
  suspended,

  /// Account awaiting initial identity or verification steps.
  pendingVerification,

  /// Self-deactivated or closed account.
  deactivated,
}
