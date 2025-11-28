import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_fit/google_fit.dart';

/// A service class to interact with Google Fit for health data.
class FitService extends ChangeNotifier {
  final GoogleFit _googleFit = GoogleFit();
  bool _isAuthorized = false;
  bool _isInitialized = false;
  String _error = '';

  bool get isAuthorized => _isAuthorized;
  bool get isInitialized => _isInitialized;
  String get error => _error;

  /// Initializes the Google Fit service and requests necessary permissions.
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      final permissions = _getRequiredPermissions();
      _isAuthorized = await _checkAndRequestPermissions(permissions);

      if (_isAuthorized) {
        await _initializeGoogleFit();
        _isInitialized = true;
      }
    } catch (e, stackTrace) {
      _handleError('Failed to initialize Google Fit', e, stackTrace);
    } finally {
      notifyListeners();
    }
  }

  List<FitnessPermission> _getRequiredPermissions() => [
    FitnessPermission.ACCESS_ACTIVITY,
    FitnessPermission.ACCESS_HEART_RATE,
    FitnessPermission.ACCESS_FITNESS_ACTIVITY_READ,
    FitnessPermission.ACCESS_FITNESS_HEART_RATE_READ,
  ];

  Future<bool> _checkAndRequestPermissions(List<FitnessPermission> permissions) async {
    try {
      if (!await _googleFit.hasPermissions) {
        return await _googleFit.requestPermissions(permissions);
      }
      return true;
    } catch (e) {
      _handleError('Permission check/request failed', e);
      return false;
    }
  }

  Future<void> _initializeGoogleFit() async {
    await _googleFit.initialize(
      clientId: '85560766282-hi7erldf4arkhlqkkpjoif75prc68ke3.apps.googleusercontent.com',
      clientSecret: '',
      scopes: [
        'https://www.googleapis.com/auth/fitness.activity.read',
        'https://www.googleapis.com/auth/fitness.heart_rate.read',
      ],
    );
  }

  /// Fetches step count for the current day.
  Future<int> getSteps() async {
    _verifyAuthorization();

    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);

      final steps = await _googleFit.getSteps(
        startTime: startOfDay,
        endTime: now,
      );

      return steps.fold(0, (sum, dataPoint) => sum + (dataPoint.value as int));
    } catch (e, stackTrace) {
      _handleError('Error getting steps', e, stackTrace);
      rethrow;
    }
  }

  /// Fetches the most recent heart rate reading within the last 10 minutes.
  Future<double> getHeartRate() async {
    _verifyAuthorization();

    try {
      final now = DateTime.now();
      final tenMinutesAgo = now.subtract(const Duration(minutes: 10));

      final heartRateData = await _googleFit.getHeartRate(
        startTime: tenMinutesAgo,
        endTime: now,
      );

      if (heartRateData.isEmpty) {
        throw Exception('No heart rate data available');
      }

      heartRateData.sort((a, b) => b.time.compareTo(a.time));
      return heartRateData.first.value as double;
    } catch (e, stackTrace) {
      _handleError('Error getting heart rate', e, stackTrace);
      rethrow;
    }
  }

  /// Fetches comprehensive health data including steps and heart rate.
  Future<Map<String, dynamic>> getHealthData() async {
    _verifyAuthorization();

    try {
      final steps = await getSteps();
      final heartRate = await getHeartRate();

      return {
        'steps': steps,
        'heartRate': heartRate,
        'timestamp': DateTime.now().toIso8601String(),
      };
    } catch (e, stackTrace) {
      _handleError('Error getting health data', e, stackTrace);
      rethrow;
    }
  }

  /// Fetches distance data in meters for the current day.
  Future<double> getDailyDistance() async {
    _verifyAuthorization();

    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);

      final distanceData = await _googleFit.getDistance(
        startTime: startOfDay,
        endTime: now,
      );

      return distanceData.fold(
        0.0,
            (sum, dataPoint) => sum + (dataPoint.value as num).toDouble(),
      );
    } catch (e, stackTrace) {
      _handleError('Error getting distance data', e, stackTrace);
      rethrow;
    }
  }

  void _verifyAuthorization() {
    if (!_isAuthorized || !_isInitialized) {
      throw StateError('Google Fit not properly initialized or authorized');
    }
  }

  void _handleError(String message, dynamic error, [StackTrace? stackTrace]) {
    _error = '$message: $error';
    debugPrint(_error);
    if (stackTrace != null) {
      debugPrintStack(stackTrace: stackTrace);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    disposeService();
    super.dispose();
  }

  /// Cleans up resources and resets the service state.
  void disposeService() {
    _isAuthorized = false;
    _isInitialized = false;
    _error = '';
    // Add any additional cleanup here
  }
}