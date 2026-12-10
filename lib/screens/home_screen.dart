import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/notification_service.dart';
import '../services/api_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _statusMessage = "Menginisialisasi...";
  String? _fcmToken;
  bool _isRegistered = false;
  final String _userId = 'user_001'; // Simulasi user login
  @override
  void initState() {
    super.initState();
    _setupNotifications();
  }

  Future<void> _setupNotifications() async {
    await NotificationService.initialize();
    final token = await NotificationService.getToken();

    if (!mounted) return;

    if (token != null) {
      setState(() {
        _fcmToken = token;
        _statusMessage = 'Mendaftarkan token ke server...';
      });

      // Selalu kirim ke server saat startup agar sinkron dengan database
      final success = await ApiService.registerToken(
        userId: _userId,
        fcmToken: token,
      );

      if (!mounted) return;

      if (success) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('fcm_token', token);
        setState(() {
          _isRegistered = true;
          _statusMessage = 'Notifikasi siap diterima!';
        });
      } else {
        setState(
          () => _statusMessage = 'Gagal mendaftarkan token. Cek server PHP.',
        );
      }
    } else {
      setState(() => _statusMessage = 'Gagal mendapatkan FCM token.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi Realtime'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatusCard(),
            const SizedBox(height: 20),
            _buildSimulatorCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _isRegistered ? Icons.check_circle : Icons.info_outline,
                  color: _isRegistered ? Colors.green : Colors.orange,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Status',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(_statusMessage),
            if (_fcmToken != null) ...[
              const SizedBox(height: 8),
              const Text(
                'FCM Token:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
              SelectableText(
                _fcmToken!,
                style: const TextStyle(fontSize: 10, color: Colors.grey),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSimulatorCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Simulasi Update Pesanan',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 4),
            const Text(
              'Tekan tombol untuk mengubah status pesanan #1',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _statusButton("Diproses", "diproses", Colors.orange),
                _statusButton("Dikirim", "dikirim", Colors.blue),
                _statusButton("Selesai", "selesai", Colors.green),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusButton(String label, String status, Color color) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
      ),
      onPressed: () => _triggerUpdate(status),
      child: Text(label),
    );
  }

  Future<void> _triggerUpdate(String status) async {
    final result = await ApiService.updateOrder(orderId: 1, status: status);
    final message = result['message'] ?? result['error'] ?? 'Tidak ada respons';
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
