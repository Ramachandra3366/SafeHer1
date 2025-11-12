import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_sms/flutter_sms.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:permission_handler/permission_handler.dart';

class SOSPage extends StatefulWidget {
  const SOSPage({super.key});

  @override
  State<SOSPage> createState() => _SOSPageState();
}

class _SOSPageState extends State<SOSPage> {
  bool isSending = false;
  String? locationLink;

  final String sosNumber = "+917995485525"; // Your SOS number

  Future<void> _sendSOS() async {
    setState(() => isSending = true);

    try {
      //  Request Location Permission
      LocationPermission locPermission = await Geolocator.requestPermission();
      if (locPermission == LocationPermission.denied ||
          locPermission == LocationPermission.deniedForever) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Location permission denied")),
        );
        setState(() => isSending = false);
        return;
      }

      //  Request SMS Permission (Android only)
      if (Platform.isAndroid) {
        var smsStatus = await Permission.sms.status;
        if (!smsStatus.isGranted) {
          smsStatus = await Permission.sms.request();
          if (!smsStatus.isGranted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("SMS permission denied")),
            );
            setState(() => isSending = false);
            return;
          }
        }
      }

      //  Get Current Location
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // 4️⃣ Build SOS Message
      String message =
          "SOS ALERT! \nI am in danger. Please help me immediately.\nMy location: https://www.google.com/maps?q=${position.latitude},${position.longitude}";

      setState(() => locationLink = message);

      // 5️⃣ Send SMS
      if (Platform.isAndroid) {
        try {
          await sendSMS(message: message, recipients: [sosNumber]);
        } catch (e) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text("SMS failed: $e")));
        }
      } else if (Platform.isIOS) {
        final Uri smsUri = Uri.parse(
          "sms:$sosNumber?body=${Uri.encodeComponent(message)}",
        );
        if (await canLaunchUrl(smsUri)) {
          await launchUrl(smsUri);
        } else {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text("Cannot open SMS app")));
        }
      }

      // 6️⃣ Open WhatsApp
      final Uri whatsappUrl = Uri.parse(
        "https://wa.me/${sosNumber.replaceAll('+', '')}?text=${Uri.encodeComponent(message)}",
      );
      if (await canLaunchUrl(whatsappUrl)) {
        await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("WhatsApp is not installed")),
        );
      }

      // 7️⃣ Show Success
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("SOS sent successfully!")));
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error sending SOS: $e")));
    }

    setState(() => isSending = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Emergency SOS")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.warning, color: Colors.red, size: 100),
            const SizedBox(height: 20),
            isSending
                ? const CircularProgressIndicator()
                : ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 40,
                        vertical: 15,
                      ),
                    ),
                    icon: const Icon(Icons.sos, size: 28),
                    label: const Text("SEND SOS"),
                    onPressed: _sendSOS,
                  ),
            if (locationLink != null) ...[
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  "Message:\n$locationLink",
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
