import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:share_plus/share_plus.dart';
import '../services/bluetooth_service.dart';

class DataDisplayScreen extends StatefulWidget {
  final int steps;
  final double heartRate;

  const DataDisplayScreen({
    super.key,
    required this.steps,
    required this.heartRate,
  });

  @override
  State<DataDisplayScreen> createState() => _DataDisplayScreenState();
}

class _DataDisplayScreenState extends State<DataDisplayScreen> {
  bool _isSending = false;
  String _status = '';
  bool _isBluetoothOn = false;
  List<Map<String, dynamic>> _devices = [];
  bool _isScanning = false;

  @override
  void initState() {
    super.initState();
    _checkBluetoothStatus();
  }

  Future<void> _checkBluetoothStatus() async {
    final bluetoothService = Provider.of<BluetoothService>(context, listen: false);
    final isOn = await bluetoothService.isBluetoothOn();
    setState(() {
      _isBluetoothOn = isOn;
    });
  }

  Future<void> _scanForDevices() async {
    if (!_isBluetoothOn) {
      _showMessage('Please enable Bluetooth first');
      return;
    }

    setState(() {
      _isScanning = true;
      _status = 'Scanning for devices...';
      _devices = [];
    });

    try {
      final bluetoothService = Provider.of<BluetoothService>(context, listen: false);
      final devices = await bluetoothService.scanForDevices();
      
      setState(() {
        _devices = devices;
        _status = 'Found ${devices.length} devices';
      });
    } catch (e) {
      _showError('Error scanning for devices: $e');
    } finally {
      setState(() {
        _isScanning = false;
      });
    }
  }

  Future<void> _connectToDevice(String deviceId) async {
    try {
      final bluetoothService = Provider.of<BluetoothService>(context, listen: false);
      await bluetoothService.connect(deviceId);
      _showMessage('Connected to device');
    } catch (e) {
      _showError('Error connecting to device: $e');
    }
  }

  Future<void> _exportToExcel() async {
    try {
      final excel = Excel.createExcel();
      final sheet = excel['Health Data'];
      
      // Add headers
      sheet.appendRow(['Metric', 'Value']);
      sheet.appendRow(['Steps', widget.steps]);
      sheet.appendRow(['Heart Rate (bpm)', widget.heartRate]);
      sheet.appendRow(['Date', DateTime.now().toString()]);

      // Save the file
      final directory = await getApplicationDocumentsDirectory();
      final filePath = '${directory.path}/health_data_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      final file = File(filePath);
      await file.writeAsBytes(excel.encode()!);
      
      // Share the file
      await Share.shareXFiles([XFile(filePath)], text: 'Health Data Export');
      
      _showMessage('Data exported successfully');
    } catch (e) {
      _showError('Error exporting data: $e');
    }
  }

  Future<void> _sendToMatlab() async {
    if (!_isBluetoothOn) {
      _showMessage('Please enable Bluetooth first');
      return;
    }

    if (_devices.isEmpty) {
      _showMessage('Please scan for devices first');
      return;
    }

    setState(() {
      _isSending = true;
      _status = 'Sending data to MATLAB...';
    });

    try {
      final bluetoothService = Provider.of<BluetoothService>(context, listen: false);
      final data = {
        'steps': widget.steps,
        'heartRate': widget.heartRate,
        'timestamp': DateTime.now().toIso8601String(),
      };
      
      await bluetoothService.sendData(data.toString());
      _showMessage('Data sent to MATLAB successfully');
    } catch (e) {
      _showError('Error sending data: $e');
    } finally {
      setState(() {
        _isSending = false;
      });
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Health Data'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Health Data Summary
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Text(
                      'Health Data Summary',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildDataRow('Steps', '${widget.steps}'),
                    const Divider(),
                    _buildDataRow('Heart Rate', '${widget.heartRate.toStringAsFixed(1)} bpm'),
                    const Divider(),
                    _buildDataRow('Date', DateTime.now().toString().split('.')[0]),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Export to Excel Button
            ElevatedButton.icon(
              onPressed: _exportToExcel,
              icon: const Icon(Icons.file_download),
              label: const Text('Export to Excel'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Bluetooth Section
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Send to MATLAB',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    // Bluetooth Status
                    Row(
                      children: [
                        Icon(
                          _isBluetoothOn ? Icons.bluetooth_connected : Icons.bluetooth_disabled,
                          color: _isBluetoothOn ? Colors.blue : Colors.grey,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _isBluetoothOn ? 'Bluetooth is ON' : 'Bluetooth is OFF',
                          style: TextStyle(
                            color: _isBluetoothOn ? Colors.green : Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Scan Button
                    ElevatedButton.icon(
                      onPressed: _isScanning ? null : _scanForDevices,
                      icon: _isScanning
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.search),
                      label: Text(_isScanning ? 'Scanning...' : 'Scan for Devices'),
                    ),
                    
                    // Devices List
                    if (_devices.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Available Devices:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ..._devices.map((device) => ListTile(
                        leading: const Icon(Icons.bluetooth_audio),
                        title: Text(device['name'] ?? 'Unknown Device'),
                        subtitle: Text(device['id']),
                        onTap: () => _connectToDevice(device['id']),
                      )).toList(),
                    ],
                    
                    const SizedBox(height: 16),
                    
                    // Send to MATLAB Button
                    ElevatedButton.icon(
                      onPressed: _isSending ? null : _sendToMatlab,
                      icon: _isSending
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send),
                      label: Text(_isSending ? 'Sending...' : 'Send to MATLAB'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            // Status Message
            if (_status.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16.0),
                child: Text(
                  _status,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            
            // Suggestions & Feedback
            const SizedBox(height: 20),
            const Text(
              'Health Tips',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ..._getHealthTips().map((tip) => ListTile(
              leading: const Icon(Icons.lightbulb_outline, color: Colors.amber),
              title: Text(tip),
              contentPadding: EdgeInsets.zero,
              dense: true,
            )).toList(),
          ],
        ),
      ),
    );
  }
  
  Widget _buildDataRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
  
  List<String> _getHealthTips() {
    final tips = <String>[];
    
    // Step count tips
    if (widget.steps < 5000) {
      tips.add('Try to reach at least 5,000 steps daily for better health.');
    } else if (widget.steps < 10000) {
      tips.add('Great job! Aim for 10,000 steps daily for optimal health benefits.');
    } else {
      tips.add('Excellent! You\'ve reached the recommended daily step goal.');
    }
    
    // Heart rate tips
    if (widget.heartRate > 100) {
      tips.add('Your heart rate is elevated. Consider taking a break and relaxing.');
    } else if (widget.heartRate < 60) {
      tips.add('Your heart rate is on the lower side. If you feel dizzy, consult a doctor.');
    } else {
      tips.add('Your heart rate is in a healthy range. Keep up the good work!');
    }
    
    // General health tips
    tips.addAll([
      'Stay hydrated by drinking at least 8 glasses of water daily.',
      'Aim for 7-9 hours of quality sleep each night.',
      'Incorporate strength training exercises 2-3 times per week.',
      'Take short breaks to stand and stretch if you sit for long periods.',
    ]);
    
    return tips.take(4).toList(); // Return up to 4 tips
  }
}
