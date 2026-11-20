class ApiConstants {
  static const String baseUrl = 'https://be2-gizilens.maulanaap.my.id';
  static const String apiBaseUrl = '$baseUrl/api';

  // Auth Endpoints
  static const String login = '$apiBaseUrl/login';
  static const String register = '$apiBaseUrl/register';
  static const String verifyOtp = '$apiBaseUrl/verify-otp';
  static const String forgotPassword = '$apiBaseUrl/forgot-password';
  static const String resetPassword = '$apiBaseUrl/reset-password';

  // Profile Endpoints
  static const String profile = '$apiBaseUrl/profile';
  static const String profileMother = '$apiBaseUrl/profile/mother';
  static const String profileChild = '$apiBaseUrl/profile/child';

  // Feature Endpoints
  static const String scan = '$apiBaseUrl/scan';
  static const String chatbot = '$apiBaseUrl/chatbot';

  // Data Endpoints
  static const String foodLogs = '$apiBaseUrl/food-logs';
  static const String foodLogsExportCsv = '$apiBaseUrl/food-logs/export-csv';
  static const String ragAuditExportCsv = '$apiBaseUrl/rag-audit/export';
  static const String growthRecords = '$apiBaseUrl/growth-records';
  static const String dashboardSummary = '$apiBaseUrl/dashboard/summary';
  static const String weeklyTips = '$apiBaseUrl/weekly-tips';
}
