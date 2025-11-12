import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final TextEditingController fromController = TextEditingController();
  final TextEditingController toController = TextEditingController();

  GoogleMapController? mapController;
  Set<Polyline> polylines = {};
  Set<Marker> markers = {};
  LatLng? fromLatLng;
  LatLng? toLatLng;

  Future<LatLng> getCoordinatesFromAddress(String address) async {
    final apiKey = dotenv.env['GOOGLE_MAPS_API_KEY'];
    final url =
        'https://maps.googleapis.com/maps/api/geocode/json?address=${Uri.encodeComponent(address)}&key=$apiKey';

    final response = await http.get(Uri.parse(url));
    if (response.statusCode != 200) {
      throw Exception('Failed to fetch location');
    }

    final data = json.decode(response.body);

    if (data['status'] != 'OK' || (data['results'] as List).isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Could not find location for: $address")),
      );
      throw Exception('No results for $address');
    }

    final location = data['results'][0]['geometry']['location'];
    return LatLng(location['lat'], location['lng']);
  }

  Future<List<LatLng>> getRouteCoordinates(LatLng from, LatLng to) async {
    final apiKey = dotenv.env['GOOGLE_MAPS_API_KEY'];
    final url =
        "https://maps.googleapis.com/maps/api/directions/json?origin=${from.latitude},${from.longitude}&destination=${to.latitude},${to.longitude}&key=$apiKey";

    final response = await http.get(Uri.parse(url));
    if (response.statusCode != 200) return [];

    final data = json.decode(response.body);
    if ((data['routes'] as List).isEmpty) return [];

    String encodedPolyline = data['routes'][0]['overview_polyline']['points'];
    return decodePolyline(encodedPolyline);
  }

  List<LatLng> decodePolyline(String encoded) {
    List<LatLng> polyline = [];
    int index = 0, len = encoded.length;
    int lat = 0, lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1F) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1F) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      lng += dlng;

      polyline.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return polyline;
  }

  Future<void> showRoute() async {
    if (fromController.text.isEmpty || toController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter both locations")),
      );
      return;
    }

    try {
      fromLatLng = await getCoordinatesFromAddress(fromController.text);
      toLatLng = await getCoordinatesFromAddress(toController.text);

      List<LatLng> routePoints = await getRouteCoordinates(
        fromLatLng!,
        toLatLng!,
      );

      if (routePoints.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("No route found between locations")),
        );
        return;
      }

      setState(() {
        markers = {
          Marker(markerId: const MarkerId('from'), position: fromLatLng!),
          Marker(markerId: const MarkerId('to'), position: toLatLng!),
        };

        polylines = {
          Polyline(
            polylineId: const PolylineId('route'),
            points: routePoints,
            color: Colors.blue,
            width: 5,
          ),
        };
      });

      mapController?.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(
              [
                fromLatLng!.latitude,
                toLatLng!.latitude,
              ].reduce((a, b) => a < b ? a : b),
              [
                fromLatLng!.longitude,
                toLatLng!.longitude,
              ].reduce((a, b) => a < b ? a : b),
            ),
            northeast: LatLng(
              [
                fromLatLng!.latitude,
                toLatLng!.latitude,
              ].reduce((a, b) => a > b ? a : b),
              [
                fromLatLng!.longitude,
                toLatLng!.longitude,
              ].reduce((a, b) => a > b ? a : b),
            ),
          ),
          50,
        ),
      );

      await showDistanceAndDuration();
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  Future<void> showDistanceAndDuration() async {
    final apiKey = dotenv.env['GOOGLE_MAPS_API_KEY'];
    final url =
        "https://maps.googleapis.com/maps/api/directions/json?origin=${fromLatLng!.latitude},${fromLatLng!.longitude}&destination=${toLatLng!.latitude},${toLatLng!.longitude}&key=$apiKey";

    final response = await http.get(Uri.parse(url));
    if (response.statusCode != 200) return;

    final data = json.decode(response.body);
    if ((data['routes'] as List).isEmpty) return;

    final leg = data['routes'][0]['legs'][0];
    String distance = leg['distance']['text'];
    String duration = leg['duration']['text'];

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Distance: $distance, Duration: $duration")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Map Route Finder"),
        backgroundColor: Colors.indigo,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: [
                TextField(
                  controller: fromController,
                  decoration: const InputDecoration(
                    labelText: 'From',
                    prefixIcon: Icon(Icons.location_on),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: toController,
                  decoration: const InputDecoration(
                    labelText: 'To',
                    prefixIcon: Icon(Icons.flag),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: showRoute,
                  icon: const Icon(Icons.directions),
                  label: const Text("Show Route"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: GoogleMap(
              initialCameraPosition: const CameraPosition(
                target: LatLng(20.5937, 78.9629),
                zoom: 5,
              ),
              onMapCreated: (controller) => mapController = controller,
              markers: markers,
              polylines: polylines,
              myLocationEnabled: true,
              zoomControlsEnabled: false,
            ),
          ),
        ],
      ),
    );
  }
}
