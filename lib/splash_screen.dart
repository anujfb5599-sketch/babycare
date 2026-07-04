import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart'; 
import 'package:permission_handler/permission_handler.dart'; // 🌟 नया: एक साथ सारी परमिशन हैंडल करने का इंजन
import 'login_screen.dart'; 
import 'bottom_nav.dart'; 

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _initAppEngine(); // 🚀 ऐप खुलते ही परमिशन और लॉगिन दोनों एक साथ चेक करने का मुख्य इंजन
  }

  // 🛡️ अमेज़न-ब्लिंकिट स्टाइल वन-टाइम परमिशन प्लस ऑटो-लॉगिन इंजन
  Future<void> _initAppEngine() async {
    try {
      // 🌟 पहली बार इंस्टॉल करते ही एक साथ लोकेशन, कैमरा और स्टोरेज की परमिशन मांगेगा
      Map<Permission, PermissionStatus> statuses = await [
        Permission.location,
        Permission.camera,
        Permission.storage,
      ].request();

      // अगर ग्राहक का फोन एंड्रॉइड 13 या उससे ऊपर का है, तो नए नियमों के अनुसार फोटो-गैलरी की परमिशन भी ले लेगा
      if (await Permission.photos.request().isGranted) {
        debugPrint("Photo permission granted");
      }
    } catch (e) {
      debugPrint("❌ परमिशन रिक्वेस्ट एरर: $e");
    }

    // ⏳ ३ सेकंड के वेलकम एनीमेशन के पूरा होते ही स्क्रीन चेंज करने का लॉजिक
    await Future.delayed(const Duration(seconds: 3));
    
    if (!mounted) return;
    _checkUserLoginStatus();
  }

  // 🔑 ग्राहक का लॉगिन स्टेटस चेक करके सही स्क्रीन पर भेजने का लॉजिक (सुरक्षित)
  void _checkUserLoginStatus() {
    User? currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser != null) {
      // 🎉 अगर ग्राहक पहले से लॉगिन है, तो सीधे होम डैशबोर्ड पर भेजें
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const BottomNav()), 
      );
    } else {
      // 🔑 अगर लॉगिन नहीं है, तभी लॉगिन स्क्रीन दिखाएं
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()), 
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 👤 बेबी केयर सुंदर लोगो बैकग्राउंड
            Container(
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: Colors.pink.shade50,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.pink.withOpacity(0.1),
                    blurRadius: 20,
                    spreadRadius: 5,
                  )
                ],
              ),
              child: const Icon(
                Icons.child_care,
                size: 90,
                color: Colors.pink,
              ),
            ),
            const SizedBox(height: 25),
            
            // 👑 आपका असली ब्रांड नाम जो बेतिया के मार्केट में छा जाएगा
            const Text(
              "Baby Care",
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.bold,
                color: Colors.pink,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Bettiah's Own Baby Store 🍼",
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade600,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 60),
            
            const CircularProgressIndicator(
              color: Colors.pink,
              strokeWidth: 3,
            ),
          ],
        ),
      ),
    );
  }
}