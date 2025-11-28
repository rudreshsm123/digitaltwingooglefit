import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:percent_indicator/percent_indicator.dart';
import '../services/fit_service.dart';
import 'data_display_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isSyncing = false;
  String _syncStatus = '';
  int _steps = 0;
  double _heartRate = 0.0;

  Future<void> _syncData(String type) async {
    setState(() {
      _isSyncing = true;
      _syncStatus = 'Syncing $type...';
    });

    try {
      final fitService = Provider.of<FitService>(context, listen: false);
      
      if (type == 'Steps') {
        final steps = await fitService.getSteps();
        setState(() {
          _steps = steps;
          _syncStatus = 'Steps synced: $steps';
        });
      } else if (type == 'Heart Rate') {
        final heartRate = await fitService.getHeartRate();
        setState(() {
          _heartRate = heartRate;
          _syncStatus = 'Heart rate synced: ${heartRate.toStringAsFixed(1)} bpm';
        });
      }

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully synced $type data'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _syncStatus = 'Error syncing $type: ${e.toString()}';
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error syncing $type: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isSyncing = false;
      });
    }
  }

  void _navigateToDataScreen() {
    if (_steps > 0 || _heartRate > 0) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => DataDisplayScreen(
            steps: _steps,
            heartRate: _heartRate,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sync data first'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('GG Fit Tracker'),
        actions: const [],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Steps Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Text(
                      'Step Count',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CircularPercentIndicator(
                      radius: 80,
                      lineWidth: 15,
                      percent: _steps / 10000,
                      center: Text(
                        '$_steps',
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      progressColor: Theme.of(context).colorScheme.primary,
                      backgroundColor: Colors.grey[200],
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _isSyncing ? null : () => _syncData('Steps'),
                      child: _isSyncing
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text('Sync Steps'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            
            // Heart Rate Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Text(
                      'Heart Rate',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CircularPercentIndicator(
                      radius: 80,
                      lineWidth: 15,
                      percent: _heartRate / 200, // Assuming max 200 bpm
                      center: Text(
                        _heartRate > 0 ? '${_heartRate.toStringAsFixed(0)} bpm' : '--',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      progressColor: Colors.red[400],
                      backgroundColor: Colors.grey[200],
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _isSyncing ? null : () => _syncData('Heart Rate'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red[400],
                      ),
                      child: _isSyncing
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text('Sync Heart Rate'),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Sync Status
            if (_syncStatus.isNotEmpty)
              Text(
                _syncStatus,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            
            const Spacer(),
            
            // Next Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (_steps > 0 || _heartRate > 0) ? _navigateToDataScreen : null,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'View Data & Export',
                  style: TextStyle(fontSize: 18),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
