import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart'; 
import 'package:firebase_auth/firebase_auth.dart'; 
import 'package:firebase_messaging/firebase_messaging.dart'; 

// 🌟 फोल्डर स्ट्रक्चर के हिसाब से डायरेक्ट इम्पोर्ट 100% सुरक्षित
import 'auth_service.dart'; 
import 'login_screen.dart';
import 'bottom_nav.dart'; 
import 'admin_orders_screen.dart'; 
import 'delivery_dashboard.dart';

// 🛒 अमेज़न-लेवल ग्लोबल स्टेट: कार्ट आइटम्स की लिस्ट
List<Map<String, dynamic>> cartItems = [];

// ❤️ महा अपग्रेड: विशलिस्ट (पसंदीदा सूची) को पूरी ऐप में ग्लोबल याद रखने का इंजन
List<String> globalWishlistItems = [];

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await FirebaseAuth.instance.setSettings(appVerificationDisabledForTesting: true);
  
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  FirebaseMessaging messaging = FirebaseMessaging.instance;
  
  // 🔔 अमेज़न लेवल नोटिफिकेशन परमिशन रिक्वेस्ट
  await messaging.requestPermission(
    alert: true, 
    badge: true, 
    sound: true,
    provisional: false,
  );

  // 🚀 पुश नोटिफिकेशन के लिए टोकन ऑटो-रिफ्रेश इंजन चालू करना
  FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance.collection('Users').doc(user.uid).set({
        'fcmToken': newToken,
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  });

  runApp(const BabyCareApp());
}

class BabyCareApp extends StatelessWidget {
  const BabyCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'New Baby Care Bettiah',
      
      // ☀️ लाइट मोड की प्रीमियम थीम सेटिंग (फर्स्टक्राय स्टाइल)
      theme: ThemeData(
        primaryColor: Colors.pink,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.pink, brightness: Brightness.light),
        scaffoldBackgroundColor: Colors.grey.shade50,
        useMaterial3: true,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),

      // 🌓 डार्क थीम इंजन (100% एरर-फ्री व्यावसायिक फ्लिपकार्ट लुक)
      darkTheme: ThemeData(
        primaryColor: Colors.pink,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.pink, 
          brightness: Brightness.dark,
          surface: const Color(0xFF1E1E1E), 
        ),
        scaffoldBackgroundColor: const Color(0xFF121212), 
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.pink,
          iconTheme: IconThemeData(color: Colors.white),
          titleTextStyle: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF1E1E1E),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      themeMode: ThemeMode.system, // मोबाइल की सेटिंग के हिसाब से खुद लाइट/डार्क बदलेगा

      home: const NotificationAndLoginWrapper(), 
    );
  }
}

class NotificationAndLoginWrapper extends StatefulWidget {
  const NotificationAndLoginWrapper({super.key});

  @override
  State<NotificationAndLoginWrapper> createState() => _NotificationAndLoginWrapperState();
}

class _NotificationAndLoginWrapperState extends State<NotificationAndLoginWrapper> {
  final AuthService _authService = AuthService(); 

  @override
  void initState() {
    super.initState();
    _setupForegroundNotifications();
  }

  // 🔔 फोरग्राउंड (जब ऐप खुली हो) में नोटिफिकेशन हैंडल करने का प्रोफेशनल इंजन
  void _setupForegroundNotifications() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (message.notification != null && mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            title: Text(
              message.notification!.title ?? "🔔 बेबी接收 अपडेट", 
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.pink)
            ),
            content: Text(message.notification!.body ?? ""),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("ठीक है", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.pink)),
              ),
            ],
          ),
        );
      }
    });

    // 📬 अगर ऐप बैकग्राउंड में बंद थी और ग्राहक ने नोटिफिकेशन पर क्लिक करके ऐप खोली
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint("Notification clicked and opened the app!");
      // भविष्य में विशिष्ट ऑर्डर या ऑफर स्क्रीन पर भेजने का रूट यहाँ सिंक होगा
    });
  }

  // 🔔 डिवाइस टोकन लाइव नोटिफिकेशन घंटी सिंक इंजन
  void _saveDeviceTokenToFirestore(User user) async {
    try {
      String? token = await FirebaseMessaging.instance.getToken();
      if (token == null) return;

      // 🌟 लाइव डेटाबेस पाथ 'Users' (कैपिटल U) के साथ सिंक लॉक्ड
      await FirebaseFirestore.instance.collection('Users').doc(user.uid).set({
        'fcmToken': token,
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      String role = await _authService.getUserRole(user.uid);
      if (role == 'delivery' || role == 'admin') {
        await FirebaseFirestore.instance.collection('management_tokens').doc(user.uid).set({
          'uid': user.uid,
          'fcmToken': token,
          'role': role,
          'lastUpdated': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint("❌ टोकन इंजन एरर: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator(color: Colors.pink)));
        }

        final User? user = snapshot.data;

        // अगर कोई यूजर लॉगिन नहीं है, तो सीधे हमारी प्रीमियम लॉगिन स्क्रीन खुलेगी
        if (user == null) {
          return const LoginScreen();
        }

        // लॉगिन होने पर बैकएंड में टोकन अपडेट चलाएं
        _saveDeviceTokenToFirestore(user);

        // 🚀 कमर्शियल रूटिंग इंजन: लॉगिन होने के बाद यूजर रोल के हिसाब से सही स्क्रीन अलॉट करना
        return FutureBuilder<String>(
          future: _authService.getUserRole(user.uid),
          builder: (context, roleSnapshot) {
            if (roleSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator(color: Colors.pink)));
            }

            String role = roleSnapshot.data ?? 'user';

            if (role == 'admin') {
              return const AdminOrdersScreen(); 
            } else if (role == 'delivery') {
              return const DeliveryDashboard(); 
            } else {
              return const BottomNav(); 
            }
          },
        );
      },
    );
  }
}