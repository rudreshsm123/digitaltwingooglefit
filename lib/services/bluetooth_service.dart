import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter/foundation.dart';

class BluetoothService extends ChangeNotifier {
  FlutterBluePlus flutterBlue = FlutterBluePlus.instance;
  bool _isScanning = false;
  List<BluetoothDevice> _devices = [];
  BluetoothDevice? _connectedDevice;
  BluetoothCharacteristic? _txCharacteristic;
  BluetoothCharacteristic? _rxCharacteristic;
  bool _isConnected = false;
  String _status = '';
  StreamSubscription<BluetoothAdapterState>? _adapterStateSubscription;
  StreamSubscription<List<ScanResult>>? _scanSubscription;
  
  bool get isScanning => _isScanning;
  bool get isConnected => _isConnected;
  String get status => _status;
  List<BluetoothDevice> get devices => _devices;
  BluetoothDevice? get connectedDevice => _connectedDevice;

  BluetoothService() {
    _initBluetooth();
  }

  void _initBluetooth() {
    // Listen to Bluetooth state changes
    _adapterStateSubscription = flutterBlue.adapterState.listen((state) {
      _status = 'Bluetooth ${state.toString().split('.').last}';
      notifyListeners();
    });
  }

  Future<bool> isBluetoothOn() async {
    try {
      return await flutterBlue.isOn;
    } catch (e) {
      _updateStatus('Error checking Bluetooth status: $e');
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> scanForDevices() async {
    if (!(await isBluetoothOn())) {
      throw Exception('Bluetooth is not enabled');
    }

    _updateStatus('Scanning for devices...');
    _isScanning = true;
    _devices.clear();
    notifyListeners();

    final List<Map<String, dynamic>> deviceList = [];
    
    try {
      // Cancel any ongoing scan
      await flutterBlue.stopScan();
      
      // Start scanning with timeout
      _scanSubscription = flutterBlue.scan(
        timeout: const Duration(seconds: 10),
        androidUsesFineLocation: false,
      ).listen((scanResult) {
        final device = scanResult.device;
        if (!_devices.any((d) => d.id == device.id)) {
          _devices.add(device);
          deviceList.add({
            'id': device.id.toString(),
            'name': device.name.isNotEmpty ? device.name : 'Unknown Device',
            'rssi': scanResult.rssi,
          });
          notifyListeners();
        }
      }, onDone: () {
        _isScanning = false;
        _updateStatus('Scan complete. Found ${_devices.length} devices');
      });
      
      // Wait for scan to complete
      await _scanSubscription?.asFuture();
      
      return deviceList;
    } catch (e) {
      _isScanning = false;
      _updateStatus('Error scanning for devices: $e');
      rethrow;
    }
  }

  Future<void> connect(String deviceId) async {
    if (!(await isBluetoothOn())) {
      throw Exception('Bluetooth is not enabled');
    }

    try {
      final device = _devices.firstWhere((d) => d.id.toString() == deviceId);
      _updateStatus('Connecting to ${device.name}...');
      
      // Connect to the device
      await device.connect(autoConnect: false, timeout: const Duration(seconds: 15));
      _connectedDevice = device;
      
      // Discover services
      _updateStatus('Discovering services...');
      final services = await device.discoverServices();
      
      // Find the UART service (common for Bluetooth modules like HM-10)
      for (var service in services) {
        // Look for the UART service
        if (service.uuid.toString().toLowerCase() == '6e400001-b5a3-f393-e0a9-e50e24dcca9e') {
          for (var characteristic in service.characteristics) {
            // TX Characteristic (device sends data to us)
            if (characteristic.uuid.toString().toLowerCase() == '6e400003-b5a3-f393-e0a9-e50e24dcca9e') {
              _rxCharacteristic = characteristic;
              // Subscribe to notifications
              await _rxCharacteristic?.setNotifyValue(true);
            }
            // RX Characteristic (we send data to device)
            if (characteristic.uuid.toString().toLowerCase() == '6e400002-b5a3-f393-e0a9-e50e24dcca9e') {
              _txCharacteristic = characteristic;
            }
          }
        }
      }
      
      if (_txCharacteristic == null || _rxCharacteristic == null) {
        throw Exception('UART service not found');
      }
      
      _isConnected = true;
      _updateStatus('Connected to ${device.name}');
      
    } catch (e) {
      _updateStatus('Connection failed: $e');
      await disconnect();
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  Future<void> disconnect() async {
    try {
      if (_connectedDevice != null) {
        await _connectedDevice?.disconnect();
      }
    } catch (e) {
      debugPrint('Error disconnecting: $e');
    } finally {
      _connectedDevice = null;
      _isConnected = false;
      _txCharacteristic = null;
      _rxCharacteristic = null;
      _updateStatus('Disconnected');
      notifyListeners();
    }
  }

  Future<void> sendData(String data) async {
    if (!_isConnected || _txCharacteristic == null) {
      throw Exception('Not connected to any device');
    }
    
    try {
      final bytes = utf8.encode('$data\n');
      await _txCharacteristic?.write(bytes);
      _updateStatus('Data sent successfully');
    } catch (e) {
      _updateStatus('Error sending data: $e');
      rethrow;
    }
  }

  Stream<List<int>>? get dataStream {
    return _rxCharacteristic?.value;
  }

  void _updateStatus(String message) {
    _status = message;
    debugPrint('BluetoothService: $message');
    notifyListeners();
  }

  @override
  void dispose() {
    _adapterStateSubscription?.cancel();
    _scanSubscription?.cancel();
    disconnect();
    super.dispose();
  }
}
