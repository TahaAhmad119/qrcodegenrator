import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'dart:ui' as ui;
import 'dart:typed_data';

void main() {
  runApp(const QRGeneratorApp());
}

class QRGeneratorApp extends StatelessWidget {
  const QRGeneratorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QR Code Generator',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.black),
      ),
      home: const SplashScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class QRGeneratorScreen extends StatefulWidget {
  const QRGeneratorScreen({super.key});

  @override
  State<QRGeneratorScreen> createState() => _QRGeneratorScreenState();
}

class _QRGeneratorScreenState extends State<QRGeneratorScreen> {
  final TextEditingController _textController = TextEditingController();
  final GlobalKey _qrKey = GlobalKey();
  String _qrData = '';
  QrDataType _selectedType = QrDataType.text;
  double _qrSize = 200.0;

  final List<QrDataType> _dataTypes = [
    QrDataType.text,
    QrDataType.url,
    QrDataType.email,
    QrDataType.phone,
    QrDataType.wifi,
  ];

  void _generateQR() {
    if (_textController.text.isNotEmpty) {
      setState(() {
        _qrData = _formatQRData(_textController.text, _selectedType);
      });
    }
  }

  String _formatQRData(String input, QrDataType type) {
    switch (type) {
      case QrDataType.url:
        if (!input.startsWith('http://') && !input.startsWith('https://')) {
          return 'https://$input';
        }
        return input;
      case QrDataType.email:
        return 'mailto:$input';
      case QrDataType.phone:
        return 'tel:$input';
      case QrDataType.wifi:
      // Format: WIFI:T:WPA;S:NetworkName;P:Password;;
        final parts = input.split(',');
        if (parts.length >= 2) {
          return 'WIFI:T:WPA;S:${parts[0]};P:${parts[1]};;';
        }
        return input;
      case QrDataType.text:
      default:
        return input;
    }
  }

  void _clearAll() {
    setState(() {
      _textController.clear();
      _qrData = '';
    });
  }


  void _copyToClipboard() async {
    if (_qrData.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: _qrData));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('QR data copied to clipboard!'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> saveImageToGallery(Uint8List bytes, String fileName) async {
    const platform = MethodChannel('com.example.saveImage/gallery');
    try {
      final result = await platform.invokeMethod('saveImage', {
        "bytes": bytes,
        "name": fileName,
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Image saved to gallery'),
          duration: Duration(seconds: 2),
        ),
      );

    } on PlatformException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save image: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  String _getHintText(QrDataType type) {
    switch (type) {
      case QrDataType.text:
        return 'Enter any text...';
      case QrDataType.url:
        return 'Enter website URL (e.g., google.com)';
      case QrDataType.email:
        return 'Enter email address';
      case QrDataType.phone:
        return 'Enter phone number';
      case QrDataType.wifi:
        return 'Enter: NetworkName,Password';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'QR Code Generator',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Input Section
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Enter Data',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Data Type Selector
                    DropdownButtonFormField<QrDataType>(
                      value: _selectedType,
                      decoration: InputDecoration(
                        labelText: 'Data Type',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Colors.grey[100],
                      ),
                      items: _dataTypes.map((type) {
                        return DropdownMenuItem(
                          value: type,
                          child: Text(_getTypeDisplayName(type)),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedType = value!;
                          _textController.clear();
                          _qrData = '';
                        });
                      },
                    ),

                    const SizedBox(height: 16),

                    // Text Input
                    TextField(
                      controller: _textController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: _getHintText(_selectedType),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Colors.grey[100],
                      ),
                      onChanged: (value) {
                        if (value.isEmpty) {
                          setState(() {
                            _qrData = '';
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 20),

                    // Buttons Row
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _generateQR,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.black,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'Generate QR',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: _clearAll,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey[600],
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('Clear'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // QR Code Display Section
            if (_qrData.isNotEmpty) ...[
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    children: [
                      const Text(
                        'Generated QR Code',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // QR Code
                      RepaintBoundary(
                        key: _qrKey,
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey[300]!),
                          ),
                          child: QrImageView(
                            data: _qrData,
                            version: QrVersions.auto,
                            size: _qrSize,
                            backgroundColor: Colors.white,
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Size Slider
                      Text(
                        'QR Code Size: ${_qrSize.round()}px',
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      Slider(
                        value: _qrSize,
                        min: 150.0,
                        max: 300.0,
                        divisions: 10,
                        onChanged: (value) {
                          setState(() {
                            _qrSize = value;
                          });
                        },
                      ),

                      const SizedBox(height: 16),

                      // Action Buttons
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          ElevatedButton.icon(
                            onPressed: _copyToClipboard,
                            icon: const Icon(Icons.copy, size: 18,color: Colors.white,),
                            label: const Text('Copy'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green[600],
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: () async {
                              try {
                                RenderRepaintBoundary boundary =
                                _qrKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
                                ui.Image image = await boundary.toImage(pixelRatio: 3.0);
                                ByteData? byteData =
                                await image.toByteData(format: ui.ImageByteFormat.png);

                                if (byteData != null) {
                                  Uint8List pngBytes = byteData.buffer.asUint8List();
                                  await saveImageToGallery(
                                      pngBytes, 'qr_code_${DateTime.now().millisecondsSinceEpoch}.png');
                                } else {
                                  debugPrint("ByteData is null");
                                }
                              } catch (e) {
                                debugPrint("Error capturing image: $e");
                              }
                            },

                            icon: const Icon(Icons.save_alt, size: 18,color: Colors.white,),
                            label: const Text('Save'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.purple[600],
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 20),

            // Info Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.black,
                      size: 32,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'How to use',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '1. Select data type\n'
                          '2. Enter your text/URL/email\n'
                          '3. Tap Generate QR\n'
                          '4. Adjust size if needed\n'
                          '5. Share or copy the result',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getTypeDisplayName(QrDataType type) {
    switch (type) {
      case QrDataType.text:
        return 'Text';
      case QrDataType.url:
        return 'Website URL';
      case QrDataType.email:
        return 'Email';
      case QrDataType.phone:
        return 'Phone Number';
      case QrDataType.wifi:
        return 'WiFi Network';
    }
  }
}

enum QrDataType {
  text,
  url,
  email,
  phone,
  wifi,
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 4), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => QRGeneratorScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000).withOpacity(0.5), // Deep purple
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(100),
              child: Container(
                height: 200,
                width: 200,
                child: Image.asset(
                  'assets/images.png',
                  fit: BoxFit.fill,
                ),
              ),
            ),

            const SizedBox(height: 20),
            const Text(
              'QR Code Generator',
              style: TextStyle(
                fontSize: 24,
                color: Colors.white,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 20),
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}