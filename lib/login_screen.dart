import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; 
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; 
import 'auth_service.dart'; 
import 'bottom_nav.dart';
import 'admin_orders_screen.dart'; 
import 'delivery_dashboard.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthService _authService = AuthService(); 
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _mainPhoneController = TextEditingController(); 
  bool _isLoading = false;
  bool _showEmailFields = false; 

  // 👑 अनुज भाई का परमानेंट एडमिन नंबर लॉक
  final String _adminPhoneNumber = "+919798921501";

  // 🚀 लॉगिन के बाद सही और सुरक्षित डैशबोर्ड पर भेजने का फिक्स किया हुआ फंक्शन
  void _navigateAfterLogin(BuildContext context, {String expectedRole = 'user'}) async {
    User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    if (mounted) setState(() => _isLoading = true);

    // 🔒 चेक 1: डायरेक्ट एडमिन नंबर सुरक्षा घेरा
    String formattedUserPhone = currentUser.phoneNumber ?? "";
    if (formattedUserPhone == _adminPhoneNumber || 
        formattedUserPhone == _adminPhoneNumber.replaceAll("+91", "")) {
      
      try {
        await _authService.createUserProfileInFirestore(currentUser, "अनुज भाई (Owner)", _adminPhoneNumber);
        await FirebaseFirestore.instance.collection('Users').doc(currentUser.uid).set({
          'role': 'admin',
          'phone': _adminPhoneNumber,
          'name': "अनुज भाई (Owner)"
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint("Firestore update error: $e");
      }
      
      if (mounted) setState(() => _isLoading = false);
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const AdminOrdersScreen()));
      return;
    }

    // auth_service.dart से लाइव रोल प्राप्त करना
    String userRole = 'user';
    try {
      userRole = await _authService.getUserRole(currentUser.uid);
    } catch (e) {
      userRole = 'user';
    }

    // यदि आम ग्राहक है, तो उसका डिजिटल वॉलेट और प्रोफाइल सिंक करें
    if (userRole == 'user') {
      try {
        await _authService.createUserProfileInFirestore(
          currentUser, 
          currentUser.displayName ?? "न्यू बेबी केयर ग्राहक", 
          currentUser.phoneNumber ?? _mainPhoneController.text.trim()
        );
      } catch (e) {
        debugPrint("Profile creation error: $e");
      }
    }

    if (!mounted) return;

    // 🛡️ सुरक्षा चक्र फिक्स: अगर रोल मैच नहीं होता है तो लोडिंग बंद करें और लॉगआउट करें
    if (expectedRole != 'user' && userRole != expectedRole) {
      setState(() => _isLoading = false); // 🌟 फिक्स: लोडिंग को यहाँ बंद किया
      await FirebaseAuth.instance.signOut(); 
      _showErrorSnackBar("❌ एक्सेस वर्जित! यह नंबर $expectedRole के रूप में पंजीकृत नहीं है।");
      return;
    }

    setState(() => _isLoading = false);

    // रोल के आधार पर सही स्क्रीन पर भेजें
    if (userRole == 'admin') {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const AdminOrdersScreen()));
    } else if (userRole == 'delivery') {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const DeliveryDashboard()));
    } else {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const BottomNav()));
    }
  }

  void _showErrorSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg, style: const TextStyle(fontWeight: FontWeight.bold)), backgroundColor: Colors.red),
    );
  }

  void _loginWithEmail() async {
    String email = _emailController.text.trim();
    String password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("कृपया ईमेल और密码 दर्ज करें"), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);
      if (mounted) {
        _navigateAfterLogin(context, expectedRole: 'user');
      }
    } catch (e) {
      if (mounted) {
        _isLoading = false;
        _showErrorSnackBar("लॉगिन फेल: ${e.toString()}");
      }
    }
  }

  void _startPhoneVerification(String phone, String expectedRole) async {
    if (phone.isEmpty) {
      _showErrorSnackBar("कृपया मोबाइल नंबर दर्ज करें");
      return;
    }
    
    if (phone.length < 10) {
      _showErrorSnackBar("⚠️ कृपया सही 10 अंकों का मोबाइल नंबर ही डालें");
      return;
    }

    setState(() => _isLoading = true);
    String fullPhoneNumber = phone.startsWith("+91") ? phone : "+91$phone";

    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: fullPhoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          await FirebaseAuth.instance.signInWithCredential(credential);
          if (context.mounted) _navigateAfterLogin(context, expectedRole: expectedRole); 
        },
        verificationFailed: (FirebaseAuthException e) {
          if (mounted) setState(() => _isLoading = false);
          _showErrorSnackBar(e.message ?? "वेरिफिकेशन फेल हुआ");
        },
        codeSent: (String verificationId, int? resendToken) {
          if (mounted) setState(() => _isLoading = false);
          _showOTPDialog(context, verificationId, expectedRole);
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          if (mounted) setState(() => _isLoading = false);
        },
      );
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      _showErrorSnackBar("त्रुटि: $e");
    }
  }

  void _showOTPDialog(BuildContext context, String verificationId, String expectedRole) {
    final TextEditingController otpController = TextEditingController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (otpContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: const Text("🔐 ओटीपी दर्ज करें", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.pink)),
          content: TextField(
            controller: otpController,
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: const InputDecoration(hintText: "6 अंकों का OTP कोड डालें", border: OutlineInputBorder()),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.pink),
              onPressed: () async {
                String smsCode = otpController.text.trim();
                if(smsCode.isEmpty || smsCode.length < 6) {
                  _showErrorSnackBar("कृपया पूरा 6 अंकों का ओटीपी डालें");
                  return;
                }
                
                if (mounted) setState(() => _isLoading = true);
                Navigator.pop(otpContext);

                try {
                  PhoneAuthCredential credential = PhoneAuthProvider.credential(verificationId: verificationId, smsCode: smsCode);
                  await FirebaseAuth.instance.signInWithCredential(credential);
                  if (context.mounted) _navigateAfterLogin(context, expectedRole: expectedRole); 
                } catch (e) {
                  if (mounted) {
                    setState(() => _isLoading = false);
                    _showErrorSnackBar("गलत या अमान्य ओटीपी कोड!");
                  }
                }
              },
              child: const Text("वेरिफाई करें", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _openManagementLoginPopup(String roleName, String expectedRole, IconData topIcon, Color iconColor) {
    final TextEditingController managementPhoneController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Icon(topIcon, color: iconColor),
              const SizedBox(width: 10),
              Text("$roleName लॉगिन", style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("सुरक्षित लॉगिन: केवल अधिकृत $roleName ही लॉगिन कर सकते हैं।", style: const TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 15),
              TextField(
                controller: managementPhoneController,
                keyboardType: TextInputType.phone,
                inputFormatters: [LengthLimitingTextInputFormatter(10)],
                decoration: const InputDecoration(hintText: "मोबाइल नंबर डालें (बिना +91)", border: OutlineInputBorder(), prefixIcon: Icon(Icons.phone, color: Colors.pink)),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text("रद्द करें", style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
              onPressed: () {
                String phone = managementPhoneController.text.trim();
                Navigator.pop(dialogContext);
                _startPhoneVerification(phone, expectedRole);
              },
              child: const Text("ओटीपी भेजें", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            )
          ],
        );
      },
    );
  }

  Future<void> signInWithGoogle(BuildContext context) async {
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn();
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) return;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(accessToken: googleAuth.accessToken, idToken: googleAuth.idToken);

      if (mounted) setState(() => _isLoading = true);
      await FirebaseAuth.instance.signInWithCredential(credential);
      if (context.mounted) _navigateAfterLogin(context); 
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      if (context.mounted) _showErrorSnackBar("Google Sign-In Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(color: Colors.pink.shade50, shape: BoxShape.circle),
                      child: const Icon(Icons.child_care, size: 75, color: Colors.pink),
                    ),
                    const SizedBox(height: 15),
                    const Text("New Baby Care Bettiah", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87, letterSpacing: 0.5)),
                    const Text("बेतिया की अपनी बेबी केयर दुकान", style: TextStyle(fontSize: 13, color: Colors.grey)),
                    const SizedBox(height: 40),

                    if (_isLoading)
                      const CircularProgressIndicator(color: Colors.pink)
                    else ...[
                      if (!_showEmailFields) ...[
                        TextField(
                          controller: _mainPhoneController,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [LengthLimitingTextInputFormatter(10)], 
                          decoration: InputDecoration(
                            hintText: "अपना मोबाइल नंबर दर्ज करें",
                            prefixIcon: const Icon(Icons.phone_android, color: Colors.pink),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                          ),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.pink,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 52),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                            elevation: 2,
                          ),
                          onPressed: () => _startPhoneVerification(_mainPhoneController.text.trim(), 'user'), 
                          child: const Text("ओटीपी प्राप्त करें (Get OTP)", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ] else ...[
                        TextField(
                          controller: _emailController,
                          decoration: InputDecoration(hintText: "ईमेल आईडी दर्ज करें", prefixIcon: const Icon(Icons.email, color: Colors.pink), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
                        ),
                        const SizedBox(height: 15),
                        TextField(
                          controller: _passwordController,
                          obscureText: true,
                          decoration: InputDecoration(hintText: "पासवर्ड डालें", prefixIcon: const Icon(Icons.lock, color: Colors.pink), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.pink, minimumSize: const Size(double.infinity, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                          onPressed: _loginWithEmail, 
                          child: const Text("लॉगिन करें", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ],

                    const SizedBox(height: 15),
                    TextButton(
                      onPressed: () { setState(() { _showEmailFields = !_showEmailFields; }); },
                      child: Text(
                        _showEmailFields ? "📱 मोबाइल नंबर से लॉगिन करें" : "✉️ या ईमेल पासवर्ड से लॉगिन करें",
                        style: const TextStyle(color: Colors.pink, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),

                    const SizedBox(height: 20),
                    const Row(
                      children: [
                        Expanded(child: Divider()),
                        Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text("अथवा", style: TextStyle(color: Colors.grey, fontSize: 12))),
                        Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 20),

                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                        side: BorderSide(color: Colors.grey.shade300),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                      icon: Image.network('https://upload.wikimedia.org/wikipedia/commons/thumb/c/c1/Google_%22G%22_logo.svg/24px-Google_%22G%22_logo.svg.png', height: 20),
                      label: const Text("Google के साथ आगे बढ़ें", style: TextStyle(color: Colors.black87, fontSize: 14, fontWeight: FontWeight.w600)),
                      onPressed: () => signInWithGoogle(context),
                    ),
                  ],
                ),
              ),
            ),

            // 🏍️👑 मैनेजमेंट बटन्स
            Positioned(
              left: 15,
              bottom: 15,
              child: InkWell(
                onTap: () => _openManagementLoginPopup("डिलीवरी बॉय", "delivery", Icons.directions_bike, Colors.teal),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: Colors.teal.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.teal.shade200)),
                  child: const Row(
                    children: [
                      Icon(Icons.directions_bike, size: 18, color: Colors.teal),
                      SizedBox(width: 6),
                      Text("डिलीवरी पार्टनर", style: TextStyle(color: Colors.teal, fontSize: 11, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              right: 15,
              bottom: 15,
              child: InkWell(
                onTap: () => _openManagementLoginPopup("एडमिन मालिक", "admin", Icons.admin_panel_settings, Colors.purple),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: Colors.purple.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.purple.shade200)),
                  child: const Row(
                    children: [
                     Icon(Icons.admin_panel_settings, size: 18, color: Colors.purple),
                      SizedBox(width: 6), // 🌟 फिक्स: अब एरर पूरी तरह गायब हो जाएगा
                       Text("मालिक (Admin)", style: TextStyle(color: Colors.purple, fontSize: 11, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}