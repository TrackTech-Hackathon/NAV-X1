import 'dart:async'; // Needed for the timer
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

void main() {
  runApp(const SafeRouteApp());
}

class SafeRouteApp extends StatelessWidget {
  const SafeRouteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NAV X', // Updated Name
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2563EB)),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        fontFamily: 'Roboto', // Optional: Looks cleaner if available
      ),
      // CHANGE 1: Set home to SplashScreen instead of MapScreen
      home: const SplashScreen(),
    );
  }
}

// --- NEW INTRO SCREEN (Splash) ---
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();

    // 1. Setup simple fade-in animation
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(_controller);
    _controller.forward();

    // 2. Wait 3 seconds, then go to Map
    Timer(const Duration(seconds: 3), () {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MapScreen()),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: FadeTransition(
          opacity: _opacity,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo Icon
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.explore_outlined, // Compass / Navigation look
                  size: 80,
                  color: Color(0xFF2563EB),
                ),
              ),
              const SizedBox(height: 24),
              // App Name
              const Text(
                "NAV X",
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B), // Dark Blue-Grey
                  letterSpacing: 2.0,
                ),
              ),
              const SizedBox(height: 8),
              // Tagline
              Text(
                "Safe Route AI",
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- YOUR EXISTING APP BELOW (UNCHANGED) ---

class RouteModel {
  final String id;
  final String name;
  final String distance;
  final double riskScore;
  final String riskLabel;
  final String description;
  final List<LatLng> coordinates;

  RouteModel({
    required this.id,
    required this.name,
    required this.distance,
    required this.riskScore,
    required this.riskLabel,
    required this.description,
    required this.coordinates,
  });

  factory RouteModel.fromJson(Map<String, dynamic> json) {
    var coordsJson = json['coordinates'] as List<dynamic>? ?? [];
    List<LatLng> parsedCoords = coordsJson.map((point) {
      return LatLng((point[0] as num).toDouble(), (point[1] as num).toDouble());
    }).toList();

    return RouteModel(
      id: json['routeId'] ?? '',
      name: json['routeName'] ?? 'Unknown',
      distance: json['distance'] ?? '',
      riskScore: (json['riskScore'] ?? 0).toDouble(),
      riskLabel: json['riskLabel'] ?? 'Unknown',
      description: json['description'] ?? '',
      coordinates: parsedCoords,
    );
  }
}

// --- REPLACE EVERYTHING FROM "class MapScreen" DOWNWARDS WITH THIS ---

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  // Navigation State
  int _selectedIndex = 0;

  // Map & Route Logic State
  final MapController _mapController = MapController();
  LatLng _center = const LatLng(10.7145, 122.5505);
  final _startController = TextEditingController(text: "SM City Iloilo");
  final _endController = TextEditingController(text: "Jaro Plaza");
  List<RouteModel> _routes = [];
  bool _isLoading = false;
  String? _errorMessage;

  // --- API CALL (Same as before) ---
  Future<void> calculateRoute() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _routes = [];
    });

    // CHANGE URL IF NEEDED (10.0.2.2 for Android Emulator, 192.168... for Real Device)
    final url = Uri.parse('http://10.0.2.2:5000/calculate_route');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "start": _startController.text,
          "end": _endController.text,
          "weather": "rainy",
          "timeOfDay": "night"
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> routesJson = data['routes'];

        setState(() {
          _routes = routesJson.map((json) => RouteModel.fromJson(json)).toList();
          if (_routes.isNotEmpty && _routes.first.coordinates.isNotEmpty) {
            _center = _routes.first.coordinates.first;
            _mapController.move(_center, 14.0);
          }
        });
      } else {
        setState(() => _errorMessage = "Server Error: ${response.statusCode}");
      }
    } catch (e) {
      setState(() => _errorMessage = "Connection Failed: Is Python running?");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // --- BUILD METHOD ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // We use IndexedStack to keep the Map alive even when switching tabs
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildMapTab(),      // Index 0: Map (Home)
          const SavedTab(),    // Index 1: Saved Locations
          const MenuTab(),     // Index 2: Settings/Menu
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) => setState(() => _selectedIndex = index),
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFF2563EB),
          unselectedItemColor: Colors.grey.shade400,
          showUnselectedLabels: false,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.map_outlined),
              label: 'Map',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bookmark_border),
              label: 'Saved',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.grid_view),
              label: 'Menu',
            ),
          ],
        ),
      ),
    );
  }

  // --- TAB 0: THE MAP (Your Existing Logic) ---
  Widget _buildMapTab() {
    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _center,
            initialZoom: 13.0,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.saferoute.app',
            ),
            PolylineLayer(
              polylines: _routes.asMap().entries.map((entry) {
                int idx = entry.key;
                RouteModel route = entry.value;
                bool isBest = idx == 0;
                return Polyline(
                  points: route.coordinates,
                  strokeWidth: isBest ? 5.0 : 3.0,
                  color: isBest ? const Color(0xFF10B981) : Colors.grey.withOpacity(0.6),
                );
              }).toList(),
            ),
          ],
        ),
        // The Bottom Sheet Logic
        Positioned(
          bottom: 0, left: 0, right: 0,
          child: Container(
            height: 380, // Slightly shorter to fit Nav Bar
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10)],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 8),
                    width: 40, height: 4,
                    decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                if (_routes.isEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    child: Column(
                      children: [
                        _buildInput(_startController, "Start Location", Icons.my_location),
                        const SizedBox(height: 12),
                        _buildInput(_endController, "Destination", Icons.flag),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _isLoading ? null : calculateRoute,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 50),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: _isLoading
                              ? const CircularProgressIndicator(color: Colors.white)
                              : const Text("ANALYZE SAFETY", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                        if (_errorMessage != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
                          ),
                      ],
                    ),
                  )
                ],
                if (_routes.isNotEmpty)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text("3 Routes Analyzed", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                              IconButton(icon: const Icon(Icons.refresh), onPressed: () => setState(() => _routes = []))
                            ],
                          ),
                        ),
                        Expanded(
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: _routes.length,
                            itemBuilder: (context, index) {
                              return RouteResultCard(route: _routes[index], isBest: index == 0);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInput(TextEditingController ctrl, String hint, IconData icon) {
    return TextField(
      controller: ctrl,
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: Colors.grey),
        hintText: hint,
        filled: true,
        fillColor: Colors.grey[100],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
      ),
    );
  }
}

// --- TAB 1: SAVED LOCATIONS SCREEN ---
class SavedTab extends StatelessWidget {
  const SavedTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Saved Locations"), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSavedItem(Icons.home_rounded, "Home", "123 Main St, Iloilo City"),
          _buildSavedItem(Icons.work_rounded, "Work", "Cyberone Bldg, Eastwood"),
          _buildSavedItem(Icons.school_rounded, "University", "CPU, Jaro"),
          const Divider(height: 32),
          _buildSavedItem(Icons.favorite_rounded, "Gym", "Anytime Fitness"),
        ],
      ),
    );
  }

  Widget _buildSavedItem(IconData icon, String title, String subtitle) {
    return Card(
      elevation: 0,
      color: Colors.grey[50],
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.grey.shade200)
      ),
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: const Color(0xFF2563EB)),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: () {
          // In a real app, this would trigger navigation
        },
      ),
    );
  }
}

// --- TAB 2: MENU / SETTINGS SCREEN ---
class MenuTab extends StatelessWidget {
  const MenuTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 32),
            // Profile Header
            const CircleAvatar(
              radius: 40,
              backgroundColor: Color(0xFF2563EB),
              child: Text("JD", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 16),
            const Text("John Doe", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const Text("Standard Plan", style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 32),

            // Grid Menu
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                padding: const EdgeInsets.all(16),
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.5,
                children: [
                  _buildMenuCard(Icons.person_outline, "Profile"),
                  _buildMenuCard(Icons.shield_outlined, "Risk Settings"),
                  _buildMenuCard(Icons.history, "Trip History"),
                  _buildMenuCard(Icons.notifications_outlined, "Alerts"),
                ],
              ),
            ),
            TextButton(
              onPressed: () {},
              child: const Text("Log Out", style: TextStyle(color: Colors.red)),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuCard(IconData icon, String label) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 32, color: const Color(0xFF2563EB)),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

// --- RE-ADD THE RouteResultCard HERE IF IT WAS DELETED ---
class RouteResultCard extends StatelessWidget {
  final RouteModel route;
  final bool isBest;
  const RouteResultCard({super.key, required this.route, required this.isBest});

  @override
  Widget build(BuildContext context) {
    final color = isBest ? const Color(0xFF10B981) : Colors.grey.shade700;
    final bgColor = isBest ? const Color(0xFFECFDF5) : Colors.white;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isBest ? color : Colors.grey.shade300, width: isBest ? 2 : 1),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                child: Icon(isBest ? Icons.shield_outlined : Icons.warning_amber_rounded, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(isBest ? "RECOMMENDED" : route.name, style: TextStyle(fontSize: isBest ? 14 : 16, fontWeight: FontWeight.bold, color: isBest ? color : Colors.black)),
                    if (isBest) Text(route.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text("${route.distance} • ${route.riskLabel}", style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: isBest ? color : Colors.orange.shade100, borderRadius: BorderRadius.circular(20)),
                child: Text("${route.riskScore.toInt()}% Risk", style: TextStyle(color: isBest ? Colors.white : Colors.orange.shade800, fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ],
          ),
          if (isBest) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
              child: Text("✨ AI Insight: This route avoids high-risk zones detected in the alternative paths.", style: TextStyle(color: Colors.grey.shade700, fontSize: 12, fontStyle: FontStyle.italic)),
            )
          ]
        ],
      ),
    );
  }
}