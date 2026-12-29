import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/theme.dart';
import '../data/repositories.dart';
import '../domain/models.dart';

/// Xodim telefonida: eshikdagi skanerga ko'rsatiladigan kirish QR kodi.
/// Kod har 30 soniyada yangilanadi va bir martalik — rasmga olib boshqaga yuborib bo'lmaydi.
class MyEntryQrDialog extends StatefulWidget {
  final AppUser user;
  const MyEntryQrDialog({super.key, required this.user});

  static Future<void> show(BuildContext context, AppUser user) => Navigator.of(context).push(
        MaterialPageRoute(fullscreenDialog: true, builder: (_) => MyEntryQrDialog(user: user)),
      );

  @override
  State<MyEntryQrDialog> createState() => _MyEntryQrDialogState();
}

class _MyEntryQrDialogState extends State<MyEntryQrDialog> {
  static const _refreshEvery = 30;
  String? _code;
  String? _error;
  int _left = _refreshEvery;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _fetch();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _left--);
      if (_left <= 0) _fetch();
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _fetch() async {
    _left = _refreshEvery;
    try {
      final c = await context.read<AppRepositories>().attendance.myQr(userId: widget.user.id);
      if (!mounted) return;
      setState(() {
        _code = c;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _code = null;
        _error = 'QR kodni olib bo‘lmadi. Internetni tekshiring.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // QR yorug' fonda yaxshi o'qiladi: tungi rejimda ham oq
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        title: const Text('Kirish QR kodim', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(widget.user.fullName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w900, color: Colors.black)),
                const SizedBox(height: 16),
                if (_code != null)
                  QrImageView(
                    key: const ValueKey('my_entry_qr'),
                    data: _code!,
                    size: 260,
                    backgroundColor: Colors.white,
                  )
                else if (_error != null)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(children: [
                      const Icon(Icons.wifi_off_rounded, size: 48, color: Color(0xFFEF4444)),
                      const SizedBox(height: 8),
                      Text(_error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.black87)),
                      const SizedBox(height: 8),
                      FilledButton(onPressed: _fetch, child: const Text('Qayta urinish')),
                    ]),
                  )
                else
                  const Padding(padding: EdgeInsets.all(60), child: CircularProgressIndicator()),
                const SizedBox(height: 14),
                if (_code != null)
                  Text('$_left soniyadan keyin yangilanadi',
                      style: TextStyle(color: AppColors.muted, fontSize: 13)),
                const SizedBox(height: 18),
                const Text(
                  'Telefonni eshikdagi skanerga tuting.\n'
                  'Birinchi skan — kirdi, ikkinchisi — chiqdi.\n'
                  'Kod bir martalik: rasmga olib boshqaga yuborilsa ishlamaydi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black87, height: 1.4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
