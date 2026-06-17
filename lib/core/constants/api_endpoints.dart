
import 'package:hisabwalla/core/constants/app_constants.dart';

abstract final class ApiEndpoints {
  // ── Base ────────────────────────────────────────────────────────────────────
  // Build-time override: --dart-define=BASE_URL=https://...
  static String get baseUrl => AppConstants.baseUrl;

  // ── Auth ────────────────────────────────────────────────────────────────────
  static const String sendOtp = '/api/v1/auth/send-otp/';
  static const String verifyOtp = '/api/v1/auth/verify-otp/';

  // ── Profile ─────────────────────────────────────────────────────────────────
  static const String profileSetup = '/api/v1/profile/setup';
  static const String pushToken = '/api/v1/profile/push-token';
  static const String profileMe = '/api/v1/profile/me';

  // ── Notifications ────────────────────────────────────────────────────────────
  static const String notifications = '/api/v1/notifications/';
  static const String notificationsReadAll = '/api/v1/notifications/read-all';

  // ── Chat ────────────────────────────────────────────────────────────────────
  static const String chat = '/api/v1/chat/';
  static const String chatTranscribe = '/api/v1/chat/transcribe/';
  static const String chatConfirmCustomer = '/api/v1/chat/confirm-customer/';
  static const String chatConfirmTransaction = '/api/v1/chat/confirm-transaction/';
  static const String chatAddToInventory = '/api/v1/chat/add-to-inventory/';
  static const String chatSkipProduct = '/api/v1/chat/skip-product/';

  // ── Home ────────────────────────────────────────────────────────────────────
  static const String home = '/api/v1/home/';
  static const String homeTransactions = '/api/v1/home/transactions';

  /// GET/DELETE a single transaction: append `/{id}`
  static String transactionById(int id) => '/api/v1/home/transactions/$id';

  // ── Customers ───────────────────────────────────────────────────────────────
  static const String customers = '/api/v1/customers/';

  /// GET transactions for a customer: append `/{customerId}/transactions`
  static String customerTransactions(int customerId) =>
      '/api/v1/customers/$customerId/transactions';

  /// POST send WhatsApp reminder to a customer
  static String sendWhatsappReminder(int customerId) =>
      '/api/v1/reminders/$customerId/send-whatsapp';

  // ── Reminders ───────────────────────────────────────────────────────────────
  static const String reminders = '/api/v1/reminders/';
  static const String reminderSettings = '/api/v1/reminders/settings';

  // ── Inventory ───────────────────────────────────────────────────────────────
  static const String inventory = '/api/v1/inventory/';
  static const String inventorySearch = '/api/v1/inventory/search';
  static const String inventoryImport = '/api/v1/inventory/import';

  /// DELETE a single inventory item: append `/{id}`
  static String inventoryItem(int id) => '/api/v1/inventory/$id';
}
