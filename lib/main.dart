import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

void main() {
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    title: "Praktikum Geolocator & Geocoding",
    home: GpsPage(),
  ));
}

class GpsPage extends StatefulWidget {
  @override
  _GpsPageState createState() => _GpsPageState();
}

class _GpsPageState extends State<GpsPage> {
  Position? _currentPosition;
  String? _currentAddress;
  String? _errorMessage;
  StreamSubscription<Position>? _positionStream;

  // --------------------------------------------------------------------
  // Fungsi izin + lokasi
  // --------------------------------------------------------------------
  Future<Position> _getPermissionAndLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Cek layanan GPS aktif
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception("Layanan lokasi tidak aktif, nyalakan GPS.");
    }

    // Cek dan minta izin
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception("Izin lokasi ditolak.");
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
          "Izin lokasi ditolak permanen, ubah di pengaturan aplikasi.");
    }

    // Jika semua izin OK → ambil posisi sekarang
    return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high);
  }

  // --------------------------------------------------------------------
  // Fungsi ambil lokasi sekali
  // --------------------------------------------------------------------
  void _handleGetLocation() async {
    try {
      Position position = await _getPermissionAndLocation();
      setState(() {
        _currentPosition = position;
        _errorMessage = null;
      });

      // Dapatkan alamat dari koordinat
      await _getAddressFromLatLng(position);
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    }
  }

  // --------------------------------------------------------------------
  // Fungsi mulai pelacakan lokasi (stream)
  // --------------------------------------------------------------------
  void _handleStartTracking() {
    // (untuk menghindari duplikat stream)
    _positionStream?.cancel();

    final LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10, // Update setiap 10 meter
    );

    try {
      // Stream posisi berjalan terus
      _positionStream = Geolocator.getPositionStream(
              locationSettings: locationSettings)
          .listen((Position position) {
        setState(() {
          _currentPosition = position;
          _errorMessage = null;
        });

        // Dapatkan alamat dari posisi baru
        _getAddressFromLatLng(position);
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    }
  }

  // --------------------------------------------------------------------
  // Fungsi hentikan pelacakan
  // --------------------------------------------------------------------
  void _handleStopTracking() {
    _positionStream?.cancel(); // Hentikan stream
    setState(() {
      _errorMessage = "Pelacakan dihentikan.";
    });
  }

  // --------------------------------------------------------------------
  // Fungsi ubah koordinat → alamat
  // --------------------------------------------------------------------
  Future<void> _getAddressFromLatLng(Position position) async {
    try {
      List<Placemark> placemarks =
          await placemarkFromCoordinates(position.latitude, position.longitude);

      Placemark place = placemarks[0];
      setState(() {
        _currentAddress =
            "${place.street}, ${place.subLocality}, ${place.locality}, ${place.administrativeArea}, ${place.country}";
      });
    } catch (e) {
      setState(() {
        _errorMessage = "Gagal mendapatkan alamat: $e";
      });
    }
  }

  // --------------------------------------------------------------------
  // Bersihkan stream saat widget ditutup
  // --------------------------------------------------------------------
  @override
  void dispose() {
    _positionStream?.cancel();
    super.dispose();
  }

  // --------------------------------------------------------------------
  // UI
  // --------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Praktikum Geolocator (Dasar)"),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.location_on, size: 50, color: Colors.blue),
                SizedBox(height: 16),

                // --- Area Tampilan Informasi ---
                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: 150),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_errorMessage != null)
                        Text(
                          _errorMessage!,
                          style: TextStyle(color: Colors.red, fontSize: 16),
                          textAlign: TextAlign.center,
                        ),
                      SizedBox(height: 16),

                      if (_currentPosition != null)
                        Text(
                          "Lat: ${_currentPosition!.latitude}\nLng: ${_currentPosition!.longitude}",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      SizedBox(height: 10),

                      if (_currentAddress != null)
                        Text(
                          "Alamat:\n$_currentAddress",
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16),
                        ),
                    ],
                  ),
                ),

                SizedBox(height: 32),

                // --- Tombol Kontrol ---
                ElevatedButton.icon(
                  icon: Icon(Icons.location_searching),
                  label: Text('Dapatkan Lokasi Sekarang'),
                  onPressed: _handleGetLocation,
                  style: ElevatedButton.styleFrom(
                    minimumSize: Size(double.infinity, 40),
                  ),
                ),
                SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton.icon(
                      icon: Icon(Icons.play_arrow),
                      label: Text('Mulai Lacak'),
                      onPressed: _handleStartTracking,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green),
                    ),
                    ElevatedButton.icon(
                      icon: Icon(Icons.stop),
                      label: Text('Henti Lacak'),
                      onPressed: _handleStopTracking,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
