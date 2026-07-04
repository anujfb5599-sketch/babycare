import 'package:flutter/material.dart';
import 'dart:async'; // ⏱️ टाइमर चलाने के लिए इसकी ज़रूरत है
import 'bottom_nav.dart'; // 🚀 नया: लॉगिन बाईपास करके सीधे होम/नेविगेशन पेज पर भेजने के लिए पैकेज इम्पोर्ट किया

class OrderSuccessScreen extends StatefulWidget {
  const OrderSuccessScreen({super.key});

  @override
  State<OrderSuccessScreen> createState() => _OrderSuccessScreenState();
}

class _OrderSuccessScreenState extends State<OrderSuccessScreen> {
  // 45 मिनट को सेकंड में बदलेंगे (45 * 60 = 2700 सेकंड)
  int _remainingSeconds = 2700; 
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  // टाइमर शुरू करने का फंक्शन
  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        setState(() {
          _remainingSeconds--; // हर सेकंड 1 सेकंड कम होगा
        });
      } else {
        _timer?.cancel(); // टाइमर खत्म होने पर बंद हो जाएगा
      }
    });
  }

  // सेकंड को मिनट और सेकंड (MM:SS) के फॉर्मेट में बदलने के लिए
  String _formatTime(int totalSeconds) {
    int minutes = totalSeconds ~/ 60;
    int seconds = totalSeconds % 60;
    
    // यह कोड सुनिश्चित करता है कि 9 सेकंड की जगह 09 दिखे
    String minutesStr = minutes.toString().padLeft(2, '0');
    String secondsStr = seconds.toString().padLeft(2, '0');
    
    return "$minutesStr:$secondsStr";
  }

  @override
  void dispose() {
    _timer?.cancel(); // जब यूज़र स्क्रीन से बाहर जाएगा तो मेमोरी साफ होगी
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 100,
              ),
              const SizedBox(height: 20),
              const Text(
                "ऑर्डर सफल रहा! 🎉",
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                "न्यू बेबी केयर बेतिया (New Baby Care Bettiah)",
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 30),
              
              // ⏱️ ब्लिंकिट स्टाइल लाइव टाइमर बॉक्स
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
                decoration: BoxDecoration(
                  color: Colors.pink.shade50,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.pink.shade200, width: 2),
                ),
                child: Column(
                  children: [
                    const Text(
                      "🚀 आपके घर डिलीवरी पहुँचने का समय:",
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.pink),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _formatTime(_remainingSeconds),
                      style: const TextStyle(
                        fontSize: 45,
                        fontWeight: FontWeight.bold,
                        color: Colors.pink,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 20),
              const Text(
                "हमारे डिलीवरी पार्टनर 5km के दायरे में निकल चुके हैं ❤️",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 50),

              // शॉपिंग जारी रखें बटन
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pink,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  onPressed: () {
                    // 🚀 सुधरा हुआ कोड: यह पुरानी सारी हिस्ट्री डिलीट करके यूजर को सीधे मुख्य होम/नेविगेशन (BottomNav) पर भेजेगा
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (context) => const BottomNav()),
                      (route) => false,
                    );
                  },
                  child: const Text(
                    "शॉपिंग जारी रखें",
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}