import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'dart:async';
import 'package:intl/intl.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ITECCONE',
      theme: ThemeData(
        primarySwatch: Colors.brown,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF806141),
        ), // updated seed color (#806141)
      ),
      home: const SplashScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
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
    Timer(const Duration(seconds: 3), () {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const WebViewScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: const Color(0xFF806141), // use theme color as background
                borderRadius: BorderRadius.circular(20),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: _buildSplashIcon(), // load asset with fallback
              ),
            ),
            const SizedBox(height: 30),
            const Text(
              'ITECCONE',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Color(0xFF806141),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Powered by ITEC Ltd',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 40),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }

  // New helper: show the project logo, fall back to an Icon if asset missing
  Widget _buildSplashIcon() {
    return Image.asset(
      'assets/images/logo.png',
      fit: BoxFit.contain,
      width: 80,
      height: 80,
      errorBuilder: (context, error, stackTrace) {
        return const Center(
          child: Icon(Icons.info, size: 80, color: Colors.white),
        );
      },
    );
  }
}

class WebViewScreen extends StatefulWidget {
  const WebViewScreen({super.key});

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController controller;
  bool isLoading = true;
  bool hasError = false;
  String errorMessage = '';

  @override
  void initState() {
    super.initState();
    controller =
        WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setBackgroundColor(const Color(0x00000000))
          ..setUserAgent(
            'Mozilla/5.0 (Linux; Android 10; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Mobile Safari/537.36',
          )
          ..setNavigationDelegate(
            NavigationDelegate(
              onProgress: (int progress) {
                // Update loading progress if needed
              },
              onPageStarted: (String url) {
                setState(() {
                  isLoading = true;
                  hasError = false;
                });
              },
              onPageFinished: (String url) {
                setState(() {
                  isLoading = false;
                });
              },
              onWebResourceError: (WebResourceError error) {
                setState(() {
                  isLoading = false;
                  hasError = true;
                  // Handle HTTP/2 protocol error specifically
                  if (error.description.toLowerCase().contains('http2') ||
                      error.description.toLowerCase().contains('protocol')) {
                    errorMessage =
                        'Network protocol error. The server may be experiencing issues.';
                  } else {
                    errorMessage = error.description;
                  }
                });
              },
              onNavigationRequest: (NavigationRequest request) {
                // Allow all navigation requests
                return NavigationDecision.navigate;
              },
            ),
          );

    // Always clear cache to prevent ERR_CACHE_MISS
    // controller.clearCache();
    // controller.clearLocalStorage();

    // Try loading with fallback URLs
    _loadWithFallback();
  }

  void _loadWithFallback() async {
    try {
      // Add multiple cache-busting parameters
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final random = DateTime.now().microsecond;
      final url = 'https://park-kvcs.itechost.rw?api=1';

      await controller.loadRequest(
        Uri.parse(url),
        headers: {
          'Cache-Control': 'no-cache, no-store, must-revalidate',
          'Pragma': 'no-cache',
          'Expires': '0',
        },
      );
    } catch (e) {
      // If first URL fails, try the main domain with cache-busting
      try {
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final random = DateTime.now().microsecond;
        final fallbackUrl = 'https://park-kvcs.itechost.rw?api=1';

        await controller.loadRequest(
          Uri.parse(fallbackUrl),
          headers: {
            'Cache-Control': 'no-cache, no-store, must-revalidate',
            'Pragma': 'no-cache',
            'Expires': '0',
          },
        );
      } catch (e) {
        setState(() {
          hasError = true;
          errorMessage =
              'Failed to load iteccone. Please check your internet connection.';
          isLoading = false;
        });
      }
    }
  }

  void _reload() async {
    setState(() {
      isLoading = true;
      hasError = false;
    });
    await controller.clearCache();
    await controller.clearLocalStorage();
    _loadWithFallback();
  }

  String _getFormattedDateTime() {
    final now = DateTime.now();
    final day = DateFormat('EEEE').format(now); // Day of the week
    final date = DateFormat('yMMMMd').format(now); // Full date
    final time = DateFormat('jm').format(now); // Time in AM/PM format
    return '$day, $date - $time';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("CBC Parking"),
        backgroundColor: const Color(0xFF806141), // updated to theme color
        foregroundColor: Colors.white,

        centerTitle: true,
      ),
      body: Stack(
        children: [
          if (hasError)
            _buildErrorWidget()
          else
            Center(
              child: RefreshIndicator(
                onRefresh: () async {
                  _reload();
                },
                child: WebViewWidget(controller: controller),
              ),
            ),
          if (isLoading)
            Container(
              color: Colors.white,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Loading ITECCONE...'),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Container(
      color: Colors.white,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 80, color: Colors.red),
              const SizedBox(height: 20),
              const Text(
                'Connection Error',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Text(
                'Unable to load ITECCONE website',
                style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
              if (errorMessage.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  errorMessage,
                  style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 30),
              ElevatedButton.icon(
                onPressed: _reload,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 30,
                    vertical: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
