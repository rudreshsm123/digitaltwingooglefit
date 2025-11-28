import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class OpenStreetMapWidget extends StatelessWidget {
  final LatLng? initialCenter;
  final double initialZoom;
  final Function(LatLng)? onTap;

  const OpenStreetMapWidget({
    Key? key,
    this.initialCenter,
    this.initialZoom = 13.0,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final center = initialCenter ?? const LatLng(20.5937, 78.9629); // Default to India's center
    
    return FlutterMap(
      options: MapOptions(
        initialCenter: center,
        initialZoom: initialZoom,
        onTap: (tapPosition, point) => onTap?.call(point),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.ggfit',
        ),
        MarkerLayer(
          markers: [
            Marker(
              width: 40.0,
              height: 40.0,
              point: center,
              child: const Icon(Icons.location_on, color: Colors.red, size: 40.0),
            ),
          ],
        ),
      ],
    );
  }

  // Helper method to show the map in a dialog
  static Future<void> showMapDialog(
    BuildContext context, {
    LatLng? initialPosition,
    String title = 'Select Location',
  }) {
    LatLng? selectedPosition = initialPosition;
    
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: double.maxFinite,
            height: 400,
            child: OpenStreetMapWidget(
              initialCenter: initialPosition,
              onTap: (position) {
                selectedPosition = position;
                Navigator.of(context).pop();
              },
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('Select'),
              onPressed: () {
                if (selectedPosition != null) {
                  Navigator.of(context).pop(selectedPosition);
                }
              },
            ),
          ],
        );
      },
    );
  }
}
