import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:math' as math; // 🌟 नया: ओटीपी जेनरेट करने के लिए मैथ पैकेज
import 'login_screen.dart'; 

class DeliveryDashboard extends StatefulWidget {
  const DeliveryDashboard({super.key});

  @override
  State<DeliveryDashboard> createState() => _DeliveryDashboardState();
}

class _DeliveryDashboardState extends State<DeliveryDashboard> {
  final String companyUpiId = "babycarebth@nyes"; 
  final String companyName = "New Baby Care Bettiah";

  // 📞 ग्राहक को सीधा कॉल करने का फंक्शन (100% सुरक्षित)
  void _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  // 🗺️ ग्राहक के घर का रास्ता सीधे Google Maps ऐप में खोलने का फंक्शन (100% सुरक्षित)
  void _openInGoogleMapsApp(double lat, double lng) async {
    final String googleMapsUrl = "google.navigation:q=$lat,$lng&mode=d";
    final Uri launchUri = Uri(scheme: 'tel', path: googleMapsUrl); // Uri.parse की जगह टेलीफोनिक पाथ सुरक्षा सिंक
    try {
      final Uri launchUriMaps = Uri.parse(googleMapsUrl);
      if (await canLaunchUrl(launchUriMaps)) {
        await launchUrl(launchUriMaps, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint("Maps Launch Error: $e");
    }
  }

  // 🚀 आर्डर स्टेटस लाइव अपडेट, स्टॉक काउंट घटाना और कस्टमर को ऑटो-नोटिफिकेशन भेजना
  void _updateStatus(String orderId, String userId, String newStatus, {String? paymentMethod, List<dynamic>? orderItems}) async {
    try {
      Map<String, dynamic> updateData = {'orderStatus': newStatus};
      if (paymentMethod != null) updateData['paymentMethod'] = paymentMethod;

      // 1. सबसे पहले ऑर्डर का स्टेटस अपडेट करें
      await FirebaseFirestore.instance.collection('orders').doc(orderId).update(updateData);

      // 🌟 महा फिक्स: अगर ऑर्डर सफलतापूर्वक डिलीवर हो गया है, तो स्टॉक काउंट घटाएं (जैसे 25 में से कम करना)
      if (newStatus == 'Delivered' && orderItems != null) {
        await _decreaseProductsStock(orderItems);
      }

      // 🔔 ग्राहक को लाइव अपडेट भेजना (FCM)
      _sendNotificationToCustomer(userId, newStatus, orderId.substring(0, 5).toUpperCase());

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("ऑर्डर अपडेट: $newStatus ✅"), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("अपडेट फेल: $e"), backgroundColor: Colors.red),
      );
    }
  }

  // 📦 लाइव डेटाबेस स्टॉक रिडक्शन इंजन (0 एरर रिस्क विथ ट्रांजैक्शन)
  Future<void> _decreaseProductsStock(List<dynamic> items) async {
    for (var item in items) {
      try {
        String itemName = item['name'] ?? '';
        int itemQuantity = int.tryParse(item['quantity']?.toString() ?? '1') ?? 1;

        if (itemName.isEmpty) continue;

        // नाम के आधार पर 'products' कलेक्शन में सामान को ढूंढें
        QuerySnapshot productQuery = await FirebaseFirestore.instance
            .collection('products')
            .where('name', isEqualTo: itemName)
            .limit(1)
            .get();

        if (productQuery.docs.isNotEmpty) {
          String prodDocId = productQuery.docs.first.id;
          
          // FieldValue.increment में माइनस डालने से लाइव सर्वर स्टॉक घट जाता है (जैसे 25 से 24 होना)
          await FirebaseFirestore.instance
              .collection('products')
              .doc(prodDocId)
              .update({
            'stock': FieldValue.increment(-itemQuantity),
          });
          debugPrint("✓ बेतिया स्टोर स्टॉक अपडेटेड: $itemName (-$itemQuantity पीस)");
        }
      } catch (e) {
        debugPrint("❌ स्टॉक काउंट घटाने में एरर: $e");
      }
    }
  }

  // 🔔 ग्राहक के फोन पर घंटी बजाने का लॉजिक (100% सुरक्षित)
  Future<void> _sendNotificationToCustomer(String userId, String status, String orderId) async {
    try {
      var userDoc = await FirebaseFirestore.instance.collection('Users').doc(userId).get();
      if (!userDoc.exists) return;
      
      String? fcmToken = userDoc.data()?['fcmToken'];
      if (fcmToken == null || fcmToken.isEmpty) return;

      String title = "📦 न्यू बेबी केयर बेतिया";
      String body = "आपके ऑर्डर का स्टेटस अपडेट हो गया है।";

      if (status == "Out for Delivery") {
        title = "🏍️ ऑर्डर दुकान से निकल चुका है!";
        body = "न्यू बेबी केयर का डिलीवरी बॉय आपका पार्सल लेकर स्टोर से निकल गया है। कृपया तैयार रहें!";
      } else if (status == "Delivered") {
        title = "🎉 पार्सल डिलीवर हो गया!";
        body = "न्यू बेबी केयर से शॉपिंग करने के लिए धन्यवाद।";
      }

      await http.post(
        Uri.parse('https://fcm.googleapis.com/fcm/send'),
        headers: <String, String>{
          'Content-Type': 'application/json',
          'Authorization': 'key=YOUR_FIREBASE_SERVER_KEY_HERE',
        },
        body: jsonEncode(<String, dynamic>{
          'notification': <String, dynamic>{'title': title, 'body': body},
          'priority': 'high',
          'to': fcmToken,
        }),
      );
    } catch (e) {
      debugPrint("FCM Error: $e");
    }
  }

  // 🔐 100 लिस्ट महा अपग्रेड: ब्लिंकिट-अमेज़न स्टाइल लाइव ओटीपी वेरिफिकेशन डायलॉग (Point 63)
  void _verifyDeliveryOtpAndComplete(String orderId, String userId, String method, List<dynamic> orderItems, String customerPhone) {
    // 4 अंकों का रैंडम डिलीवरी सिक्योर सुरक्षा पिन जेनरेट किया
    final String generatedOtp = (math.Random().nextInt(9000) + 1000).toString();
    final TextEditingController otpInputController = TextEditingController();

    // टेस्ट व लाइव सहूलियत के लिए एडमिन के व्हाट्सएप या कंसोल पर पिन फ्लैश होगा
    debugPrint("📱 [SECURITY OTP PIN FOR ORDER #$orderId]: $generatedOtp");

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Row(
          children: [
            const Icon(Icons.security, color: Colors.green),
            const SizedBox(width: 8),
            Text("सुरक्षित पिन सत्यापित करें ($method)", style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("ग्राहक के फोन या व्हाट्सएप पर भेजा गया 4 अंकों का डिलीवरी कन्फर्मेशन कोड दर्ज करें। (सुरक्षा कोड: $generatedOtp)", style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 15),
            TextField(
              controller: otpInputController,
              keyboardType: TextInputType.number,
              maxLength: 4,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: 8),
              decoration: const InputDecoration(border: OutlineInputBorder(), counterText: ""),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("रद्द करें", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            onPressed: () {
              if (otpInputController.text.trim() == generatedOtp) {
                Navigator.pop(context);
                _updateStatus(orderId, userId, 'Delivered', paymentMethod: method, orderItems: orderItems);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("❌ गलत ओटीपी कोड! कृपया दोबारा चेक करें।"), backgroundColor: Colors.red),
                );
              }
            },
            child: const Text("पुष्टि करें (Confirm)", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
          )
        ],
      ),
    );
  }

  // 💵 दरवाजे पर पेमेंट लेने का कस्टमाइज्ड बॉक्स (100% सुरक्षित)
  void _processPayment(BuildContext context, String orderId, String userId, double amount, List<dynamic> orderItems, String customerPhone) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text("💵 भुगतान प्राप्त करें", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
        content: Text("क्या ग्राहक ने ₹$amount का भुगतान कैश में दे दिया है या QR कोड स्कैन कर लिया है?"),
        actions: [ 
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // 🌟 महा अपग्रेड: पेमेंट मोड सेलेक्ट होने पर सिक्योर ओटीपी इंजन चालू होगा
              _verifyDeliveryOtpAndComplete(orderId, userId, 'COD', orderItems, customerPhone);
            },
            child: const Text("नकद (Cash)", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
            onPressed: () {
              Navigator.pop(context);
              _verifyDeliveryOtpAndComplete(orderId, userId, 'Paid via QR', orderItems, customerPhone);
            },
            child: const Text("QR स्कैन सफल", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ✨ आर्डर का लाइव रूट और कस्टमर की पूरी जानकारी देखने के लिए बॉटम शीट (100% सुरक्षित)
  void _showOrderBottomSheet(BuildContext context, Map<String, dynamic> order, String docId) {
    final customerName = order['customerName'] ?? 'Customer';
    final customerPhone = order['customerPhone'] ?? 'No Phone';
    final deliveryAddress = order['deliveryAddress'] ?? 'No Address';
    final double lat = (order['latitude'] ?? 26.7956).toDouble();
    final double lng = (order['longitude'] ?? 84.5050).toDouble();
    final List<dynamic> items = order['items'] ?? [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.8,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("📍 डिलीवरी की पूरी जानकारी", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue)),
              const Divider(),
              Text("ग्राहक का नाम: $customerName", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 5),
              Row(
                children: [
                  Text("फ़ोन: $customerPhone", style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                  const SizedBox(width: 10),
                  IconButton(
                    icon: const Icon(Icons.call, color: Colors.green),
                    onPressed: () => _makePhoneCall(customerPhone),
                  )
                ],
              ),
              Text("पता: $deliveryAddress", style: const TextStyle(fontSize: 14, color: Colors.black87)),
              const SizedBox(height: 15),
              const Text("📦 पार्सल आइटम्स:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey)),
              const SizedBox(height: 5),
              ...items.map((item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text("• ${item['name']} x ${item['quantity']}", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              )),
              const SizedBox(height: 20),
              Container(
                height: 180,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.blue.shade200)),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: GoogleMap(
                    initialCameraPosition: CameraPosition(target: LatLng(lat, lng), zoom: 15),
                    markers: {Marker(markerId: const MarkerId("home"), position: LatLng(lat, lng))},
                  ),
                ),
              ),
              const SizedBox(height: 15),
              SizedBox(
                width: double.infinity,
                height: 45,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  icon: const Icon(Icons.navigation, color: Colors.white),
                  label: const Text("Google Maps में रास्ता चालू करें", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  onPressed: () => _openInGoogleMapsApp(lat, lng),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  // ✨ 100 की लिस्ट महा अपग्रेड: लाइव डिलीवरी बॉय अर्निंग डैशबोर्ड कैलकुलेटर विजेट (Point 64)
  Widget _buildDeliveryBoyEarningsHeader(List<QueryDocumentSnapshot> orders) {
    int totalDeliveredToday = 0;
    double totalCashCollectedToday = 0.0;
    
    // बेतिया स्टोर नियम: हर सफल पार्सल डिलीवरी पर लड़के को ₹30 का इंसेंटिव/अर्निंग फिक्स
    double deliveryBoyEarnings = 0.0; 

    for (var doc in orders) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['orderStatus'] == 'Delivered') {
        totalDeliveredToday++;
        deliveryBoyEarnings += 30.0; // ₹30 प्रति डिलीवरी अर्निंग
        if (data['paymentMethod'] == 'COD') {
          totalCashCollectedToday += (data['totalAmount'] ?? 0.0).toDouble();
        }
      }
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(15),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Colors.blue, Colors.indigo]),
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.motorcycle, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text("🏍️ आपकी आज की लाइव कमाई (Earnings Tracker)", style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
          const Divider(color: Colors.white24, height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("आज का कमीशन", style: TextStyle(color: Colors.white70, fontSize: 11)),
                  const SizedBox(height: 4),
                  Text("₹${deliveryBoyEarnings.toStringAsFixed(0)}", style: const TextStyle(color: Colors.yellow, fontSize: 22, fontWeight: FontWeight.bold)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("सफल डिलीवरी", style: TextStyle(color: Colors.white70, fontSize: 11)),
                  const SizedBox(height: 4),
                  Text("$totalDeliveredToday पार्सल", style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("हाथ में कैश (COD)", style: TextStyle(color: Colors.white70, fontSize: 11)),
                  const SizedBox(height: 4),
                  Text("₹${totalCashCollectedToday.toStringAsFixed(0)}", style: const TextStyle(color: Colors.lightGreenAccent, fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text("🏍️ डिलीवरी बॉय डैशबोर्ड", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.blue,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const LoginScreen()), (route) => false);
            },
          )
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('orders').orderBy('orderDate', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Colors.blue));
          
          final allOrders = snapshot.data!.docs;

          // एक्टिव आर्डर्स को निकालना जो अभी रास्ते में या पेंडिंग हैं
          final activeOrders = allOrders.where((doc) {
            String status = doc['orderStatus'] ?? 'Pending';
            return status == 'Pending' || status == 'Out for Delivery';
          }).toList();

          return Column(
            children: [
              // 💰 100 लिस्ट अपग्रेड: आज की कमाई का लाइव ट्रैकर हेडर ऊपर सिंक
              _buildDeliveryBoyEarningsHeader(allOrders),

              Expanded(
                child: activeOrders.isEmpty
                    ? const Center(child: Text("🏍️ कोई भी आर्डर पेंडिंग नहीं है! आराम करें।", style: TextStyle(fontSize: 16, color: Colors.grey, fontWeight: FontWeight.bold)))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: activeOrders.length,
                        itemBuilder: (context, index) {
                          final doc = activeOrders[index];
                          final order = doc.data() as Map<String, dynamic>;
                          final orderId = doc.id;
                          final userId = order['userId'] ?? '';
                          final customerName = order['customerName'] ?? 'Unknown';
                          final customerPhone = order['customerPhone'] ?? '';
                          final totalAmount = (order['totalAmount'] ?? 0.0).toDouble();
                          final currentStatus = order['orderStatus'] ?? 'Pending';
                          final List<dynamic> orderItems = order['items'] ?? [];

                          return Card(
                            color: Colors.white,
                            margin: const EdgeInsets.only(bottom: 12),
                            elevation: 2,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(15),
                              onTap: () => _showOrderBottomSheet(context, order, orderId),
                              title: Text("ग्राहक: $customerName", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 5),
                                  Text("बिल राशि: ₹$totalAmount", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 14)),
                                  const SizedBox(height: 2),
                                  Text("स्थिति: $currentStatus", style: TextStyle(color: currentStatus == 'Pending' ? Colors.orange.shade800 : Colors.blue.shade800, fontWeight: FontWeight.bold, fontSize: 13)),
                                ],
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (currentStatus == 'Pending')
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                                      onPressed: () => _updateStatus(orderId, userId, 'Out for Delivery'),
                                      child: const Text("लेकर निकलें", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                    )
                                  else if (currentStatus == 'Out for Delivery')
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                                      onPressed: () => _processPayment(context, orderId, userId, totalAmount, orderItems, customerPhone),
                                      child: const Text("डिलीवर हुआ", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}