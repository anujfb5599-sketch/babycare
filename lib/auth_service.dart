import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // 🚀 सर्वर से लाइव रोल चेक करने का एकदम सटीक हैक-प्रूफ इंजन
  Future<String> getUserRole(String uid) async {
    try {
      DocumentSnapshot doc = await _db.collection('Users').doc(uid).get();
      
      if (doc.exists && doc.data() != null) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        
        if (data.containsKey('role') && data['role'] != null) {
          return data['role'].toString().trim();
        }
      }
    } catch (e) {
      debugPrint("❌ कमर्शियल रोल इंजन एरर: $e");
    }
    return 'user'; // डिफ़ॉल्ट रूप से ग्राहक रोल रहेगा
  }

  // 🛍️ अमेज़न-लेवल अपग्रेड: लॉगिन करने पर ग्राहक का कमर्शियल प्रोफाइल ढांचा तैयार करना (रोल ओवरराइड फिक्स)
  Future<void> createUserProfileInFirestore(User user, String name, String phone) async {
    try {
      DocumentSnapshot userDoc = await _db.collection('Users').doc(user.uid).get();
      String cleanPhone = phone.replaceAll("+91", "").trim();
      
      // 👑 अनुज भाई का परमानेंट एडमिन नंबर सुरक्षा घेरा
      bool isAdminNumber = (phone == "+919798921501" || cleanPhone == "9798921501");

      if (!userDoc.exists) {
        // यदि यूजर का प्रोफाइल पहले से नहीं बना है, तो नया खाता ढांचा बनाएगा
        await _db.collection('Users').doc(user.uid).set({
          'uid': user.uid,
          'name': name.isEmpty ? "न्यू बेबी केयर ग्राहक" : name,
          'email': user.email ?? "",
          'phone': cleanPhone,
          'role': isAdminNumber ? 'admin' : 'user', // 🌟 फिक्स: पहली बार में ही एडमिन रोल असाइन करेगा
          'walletBalance': 0.0,
          'usedCoupons': [],
          'createdAt': FieldValue.serverTimestamp(),
          'fcmToken': '', 
        }, SetOptions(merge: true));
      } else {
        // 🌟 महा फिक्स: अगर खाता पहले से बना है, लेकिन वह एडमिन नंबर है, तो रोल को डेटाबेस में 'admin' पर सिंक कर देगा
        if (isAdminNumber) {
          await _db.collection('Users').doc(user.uid).update({
            'role': 'admin',
            'name': "अनुज भाई (Owner)",
            'phone': cleanPhone,
          });
        }
      }
    } catch (e) {
      debugPrint("❌ प्रोफाइल क्रिएशन डेटाबेस एरर: $e");
    }
  }

  // 💰 वॉलेट बैलेंस अपडेट करने का कमर्शियल फंक्शन (डेटा टाइप सुरक्षा के साथ)
  Future<void> updateWalletBalance(String uid, double amount) async {
    try {
      await _db.collection('Users').doc(uid).set({
        'walletBalance': FieldValue.increment(amount),
      }, SetOptions(merge: true)); // 🌟 फिक्स: सेट मर्ज का इस्तेमाल किया ताकि डेटा क्रैश न हो
    } catch (e) {
      debugPrint("❌ वॉलेट अपडेट एरर: $e");
    }
  }

  // वर्तमान में लॉग-इन यूजर की जानकारी लेने के लिए
  User? get currentUser => _auth.currentUser;
}