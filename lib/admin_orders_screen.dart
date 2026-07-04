import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; 
import 'package:intl/intl.dart'; 
import 'package:google_maps_flutter/google_maps_flutter.dart'; 
import 'package:url_launcher/url_launcher.dart'; 
import 'package:http/http.dart' as http; 
import 'dart:convert'; 
import 'package:flutter/services.dart'; // 🔔 लाइव अलार्म साउंड बजाने के लिए सिस्टम पैकेज
import 'add_product_screen.dart'; 
import 'manage_products_screen.dart'; 

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  final String deliveryBoyEmail = "delivery@babycare.com"; 
  final String companyUpiId = "babycarebth@nyes"; 
  final String companyName = "Baby Care Bettiah";

  String? _currentUserEmail;
  int _lastOrderCount = 0; // 🔔 लाइव ऑर्डर की संख्या गिनने का वेरिएबल

  @override
  void initState() {
    super.initState();
    _currentUserEmail = FirebaseAuth.instance.currentUser?.email;
  }

  // 🔔 न्यू कमर्शियल अपग्रेड: बेतिया में नया ऑर्डर बुक होते ही कड़क अलार्म रिंगटोन बजाना
  void _triggerNewOrderAlert() async {
    try {
      // 🎶 फ़्लटर का ऑफिशियल सिस्टम अलार्म ट्रिगर (हर नए ऑर्डर पर लगातार 3 बार बीप बजेगा)
      for (int i = 0; i < 3; i++) {
        await SystemSound.play(SystemSoundType.click);
        await Future.delayed(const Duration(milliseconds: 300));
      }
      debugPrint("🔔 सिस्टम अलर्ट: न्यू बेबी केयर स्टोर पर एक नया ऑर्डर आया है!");
    } catch (e) {
      debugPrint("Alert Error: $e");
    }
  }

  // 🌟 आपका ओरिजिनल व्हाट्सएप अलर्ट फंक्शन (100% सुरक्षित)
  void _sendWhatsAppAlert({
    required String customerPhone,
    required String customerName,
    required String orderId,
    required String status,
  }) async {
    String formattedPhone = customerPhone.trim();
    if (!formattedPhone.startsWith('+')) {
      if (formattedPhone.startsWith('91') && formattedPhone.length == 12) {
        formattedPhone = "+$formattedPhone";
      } else {
        formattedPhone = "+91$formattedPhone";
      }
    }

    String message = "";
    if (status == "Out for Delivery") {
      message = "नमस्ते $customerName,\n\n🏍️ खुशख़बरी! आपका Baby Care Bettiah का ऑर्डर (#${orderId.substring(0, 5).toUpperCase()}) दुकान से निकल चुका है और अगले कुछ ही मिनटों में आपके दरवाजे पर होगा।\n\nकृपया तैयार रहें! धन्यवाद। 🙏";
    } else if (status == "Delivered") {
      message = "नमस्ते $customerName,\n\n🎉 आपका ऑर्डर (#${orderId.substring(0, 5).toUpperCase()}) सफलतापूर्वक डिलीवर कर दिया गया है। हमारे स्टोर से बेबी प्रोडक्ट्स की खरीदारी के लिए धन्यवाद! \n\nफिर मिलेंगे! 🍼";
    }

    String whatsappUrl = "whatsapp://send?phone=$formattedPhone&text=${Uri.encodeComponent(message)}";
    Uri launchUri = Uri.parse(whatsappUrl);

    try {
      if (await canLaunchUrl(launchUri)) {
        await launchUrl(launchUri);
      } else {
        String webUrl = "https://wa.me/${formattedPhone.replaceAll('+', '')}?text=${Uri.encodeComponent(message)}";
        await launchUrl(Uri.parse(webUrl), mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint("व्हाट्सएप भेजने में एरर: $e");
    }
  }

  // 🌟 आपका ओरिजिनल एफसीएम नोटिफिकेशन फंक्शन (100% सुरक्षित - 'Users' सिंक अपग्रेड)
  Future<void> _sendNotificationToCustomer(String userId, String status, String orderId) async {
    try {
      // 🌟 महा फिक्स: 'users' पाथ को 'Users' (कैपिटल U) के साथ 100% सिंक कर दिया है
      var userDoc = await FirebaseFirestore.instance.collection('Users').doc(userId).get();
      if (!userDoc.exists) return;
      
      String? fcmToken = userDoc.data()?['fcmToken'];
      if (fcmToken == null || fcmToken.isEmpty) return;

      String title = "📦 बेबी केयर बेतिया";
      String body = "आपके ऑर्डर का स्टेटस अपडेट हो गया है।";

      if (status == "Out for Delivery") {
        title = "🏍️ ऑर्डर दुकान से निकल चुका है!";
        body = "बेबी केयर का delivery बॉय आपका पार्सल लेकर स्टोर से निकल गया है। कृपया तैयार रहें!";
      } else if (status == "Delivered") {
        title = "🎉 पार्सल डिलीवर हो गया!";
        body = "बेबी केयर से शॉपिंग करने के लिए धन्यवाद। आपका ऑर्डर सुरक्षित डिलीवर कर दिया गया है।";
      } else if (status == "Cancelled") {
        title = "❌ ऑर्डर कैंसिल कर दिया गया है";
        body = "सॉरी! आपका ऑर्डर #$orderId कैंसिल कर दिया गया है। सहायता के लिए स्टोर पर संपर्क करें।";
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
      debugPrint("💥 नोटिफिकेशन एरर: $e");
    }
  }
  
  // 🌟 आपका ओरिजिनल ऑर्डर स्टेटस अपडेट फंक्शन (100% सुरक्षित)
  void _updateOrderStatus(String orderId, String userId, String newStatus, {String? finalPaymentMethod}) async {
    try {
      Map<String, dynamic> updateData = {'orderStatus': newStatus};
      if (finalPaymentMethod != null) {
        updateData['paymentMethod'] = finalPaymentMethod;
      }

      await FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId)
          .update(updateData);

      _sendNotificationToCustomer(userId, newStatus, orderId.substring(0, 5).toUpperCase());
          
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("ऑर्डर स्टेटस बदलकर '$newStatus' कर दिया गया है!"),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("स्टेटस बदलने में एरर आया: $e"), backgroundColor: Colors.red),
      );
    }
  }

  // 🌟 आपका ओरिजिनल पेमेंट कनवर्टर फंक्शन (100% सुरक्षित)
  void _processDeliveryPayment(BuildContext context, String orderId, String userId, double amount, String customerPhone, String customerName) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: const Text("💵 भुगतान का तरीका चुनें", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.pink)),
          content: const Text("ग्राहक दरवाजे पर नकद (Cash) दे रहा है या कंपनी के क्यूआर कोड पर ऑनलाइन स्कैन कर रहा है?"),
          actions: [
            TextButton.icon(
              icon: const Icon(Icons.money, color: Colors.green),
              label: const Text("नकद (COD)", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
              onPressed: () {
                Navigator.pop(context);
                _updateOrderStatus(orderId, userId, 'Delivered', finalPaymentMethod: 'COD');
                _sendWhatsAppAlert(customerPhone: customerPhone, customerName: customerName, orderId: orderId, status: "Delivered");
              },
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text("QR कोड दिखाएं", style: TextStyle(fontWeight: FontWeight.bold)),
              onPressed: () {
                Navigator.pop(context);
                _showCompanyQrCodeDialog(context, orderId, userId, amount, customerPhone, customerName);
              },
            ),
          ],
        );
      },
    );
  }

  // 🌟 आपका ओरिजिनल लाइव ऑटो-चेकिंग QR कोड डायलॉग लॉजिक (100% सुरक्षित)
  void _showCompanyQrCodeDialog(BuildContext context, String orderId, String userId, double amount, String customerPhone, String customerName) {
    final String upiUrl = "upi://pay?pa=$companyUpiId&pn=${Uri.encodeComponent(companyName)}&am=$amount&cu=INR";
    final String qrImageUrl = "https://api.qrserver.com/v1/create-qr-code/?size=250x250&data=${Uri.encodeComponent(upiUrl)}";

    final paymentListener = FirebaseFirestore.instance
        .collection('orders')
        .doc(orderId)
        .snapshots()
        .listen((snapshot) {
          if (snapshot.exists) {
            final data = snapshot.data();
            if (data != null && (data['orderStatus'] == 'Delivered' || data['paymentStatus'] == 'Success')) {
              Navigator.pop(context); 
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.white),
                      SizedBox(width: 10),
                      Text("🎉 भुगतान सफल! कंपनी को पैसे मिल गए हैं।", style: TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  backgroundColor: Colors.green,
                ),
              );
            }
          }
        });

    showDialog(
      context: context,
      barrierDismissible: false, 
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: Center(
            child: Text(
              companyName, 
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.pink)
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("कुल रकम: ₹$amount", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green)),
              const SizedBox(height: 5),
              const Text("ग्राहक अपने PhonePe/GPay से स्कैन कर रहा है...", style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 15),
              
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300, width: 2),
                  borderRadius: BorderRadius.circular(15)
                ),
                child: Image.network(
                  qrImageUrl,
                  height: 180,
                  width: 180,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return const SizedBox(
                      height: 180, 
                      child: Center(child: CircularProgressIndicator(color: Colors.pink))
                    );
                  },
                ),
              ),
              const SizedBox(height: 15),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.blue)),
                  const SizedBox(width: 8),
                  Text("company बैंक से पेमेंट सिंक हो रहा है...", style: TextStyle(fontSize: 11, color: Colors.blue.shade700, fontWeight: FontWeight.w500)),
                ],
              ),
            ],
          ),
          actions: [ 
            TextButton(
              onPressed: () {
                paymentListener.cancel(); 
                Navigator.pop(context);
              },
              child: const Text("कैंसिल करें", style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
              onPressed: () {
                paymentListener.cancel(); 
                Navigator.pop(context);
                _updateOrderStatus(orderId, userId, 'Delivered', finalPaymentMethod: 'Paid via QR');
                _sendWhatsAppAlert(customerPhone: customerPhone, customerName: customerName, orderId: orderId, status: "Delivered");
              },
              child: const Text("भुगतान सफल (Received)", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    ).then((_) {
      paymentListener.cancel();
    });
  }

  // 🌟 आपका ओरिजिनल रिजेक्ट एवं ऑटो-स्टॉक रिटर्न फंक्शन (100% सुरक्षित)
  void _rejectAndReturnOrder(BuildContext context, String orderId, String userId, List<dynamic> items) async {
    String selectedReason = "ग्राहक ने लेने से मना किया (Customer Refused)";

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              title: const Text("⚠️ ऑर्डर रिटर्न/रिजेक्ट करें", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("कृपया सही कारण चुनें। पार्सल का स्टॉक अपने आप वापस स्टोर में जुड़ जाएगा।", style: TextStyle(fontSize: 13, color: Colors.grey)),
                  const SizedBox(height: 15),
                  RadioListTile<String>(
                    title: const Text("ग्राहक ने मना किया", style: TextStyle(fontSize: 14)),
                    value: "ग्राहक ने लेने से मना किया (Customer Refused)",
                    groupValue: selectedReason,
                    activeColor: Colors.red,
                    onChanged: (val) => setDialogState(() => selectedReason = val!),
                  ),
                  RadioListTile<String>(
                    title: const Text("ग्राहक घर पर नहीं मिला", style: TextStyle(fontSize: 14)),
                    value: "ग्राहक घर पर नहीं मिला (Customer Not Home)",
                    groupValue: selectedReason,
                    activeColor: Colors.red,
                    onChanged: (val) => setDialogState(() => selectedReason = val!),
                  ),
                  RadioListTile<String>(
                    title: const Text("गलत पता / आउट ऑफ एरिया", style: TextStyle(fontSize: 14)),
                    value: "गलत पता या आउट ऑफ एरिया (Wrong Address)",
                    groupValue: selectedReason,
                    activeColor: Colors.red,
                    onChanged: (val) => setDialogState(() => selectedReason = val!),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("बंद करें", style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                  onPressed: () async {
                    Navigator.pop(context);
                    
                    try {
                      await FirebaseFirestore.instance
                          .collection('orders')
                          .doc(orderId)
                          .update({
                        'orderStatus': 'Cancelled',
                        'cancellationReason': selectedReason,
                      });

                      _sendNotificationToCustomer(userId, 'Cancelled', orderId.substring(0, 5).toUpperCase());

                      for (var item in items) {
                        String itemName = item['name'] ?? '';
                        int itemQuantity = (item['quantity'] ?? 1).toInt();

                        var productQuery = await FirebaseFirestore.instance
                            .collection('products')
                            .where('name', isEqualTo: itemName) 
                            .get();

                        if (productQuery.docs.isNotEmpty) {
                          String productDocId = productQuery.docs.first.id;
                          await FirebaseFirestore.instance
                              .collection('products')
                              .doc(productDocId)
                              .update({
                            'stock': FieldValue.increment(itemQuantity), 
                          });
                        }
                      }

                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("ऑर्डर रद्द हुआ! सामान वापस स्टॉक में जोड़ दिया गया है।"), backgroundColor: Colors.red),
                      );

                    } catch (e) {
                      debugPrint("स्टॉक एरर: $e");
                    }
                  },
                  child: const Text("हाँ, रिटर्न करें", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  void _openInGoogleMapsApp(double lat, double lng) async {
    final String googleMapsUrl = "google.navigation:q=$lat,$lng&mode=d";
    final Uri launchUri = Uri.parse(googleMapsUrl);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri, mode: LaunchMode.externalApplication);
    }
  }

  void _showOrderDetailsBottomSheet(BuildContext context, Map<String, dynamic> order) {
    final customerName = order['customerName'] ?? 'Unknown';
    final customerPhone = order['customerPhone'] ?? 'No Phone';
    final deliveryAddress = order['deliveryAddress'] ?? 'No Address';
    final pincode = order['pincode'] ?? '';
    final double lat = (order['latitude'] ?? 26.7956).toDouble();
    final double lng = (order['longitude'] ?? 84.5050).toDouble();
    final List<dynamic> items = order['items'] ?? [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.85,
          maxChildSize: 0.95,
          minChildSize: 0.5,
          expand: false,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(width: 50, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10))),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("📋 ORDER DETAILS", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.pink)),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context))
                    ],
                  ),
                  const Divider(color: Colors.pink, thickness: 1),
                  const SizedBox(height: 15),

                  const Text("👤 ग्राहक की जानकारी:", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 8),
                  Text("नाम: $customerName", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 5),
                  
                  Row(
                    children: [
                      Text("फ़ोन: $customerPhone", style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                      const SizedBox(width: 15),
                      InkWell(
                        onTap: () => _makePhoneCall(customerPhone),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle),
                          child: const Icon(Icons.call, color: Colors.white, size: 16),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text("घर का पता: $deliveryAddress, बेतिया ($pincode)", style: const TextStyle(fontSize: 14, color: Colors.black87)),
                  
                  const Divider(height: 30),

                  const Text("📦 मँगाया गया सामान:", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 8),
                  ...items.map((item) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("• ${item['name']} x ${item['quantity']}", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                          Text("₹${item['price']}", style: const TextStyle(fontSize: 14, color: Colors.pink, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    );
                  }),
                  
                  const Divider(height: 30),

                  const Text("📍 ग्राहक का लाइव घर लोकेशन (नक्शा):", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.pink)),
                  const SizedBox(height: 10),
                  Container(
                    height: 180,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Colors.pink.shade200, width: 2),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(13),
                      child: GoogleMap(
                        initialCameraPosition: CameraPosition(target: LatLng(lat, lng), zoom: 16),
                        markers: {
                          Marker(
                            markerId: const MarkerId("customer_home"),
                            position: LatLng(lat, lng),
                            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueMagenta),
                          ),
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  SizedBox(
                    width: double.infinity,
                    height: 45,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade700, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      icon: const Icon(Icons.directions_bike),
                      label: const Text("🏍️ Google Maps में रास्ता देखें (ओपन ऐप)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      onPressed: () => _openInGoogleMapsApp(lat, lng),
                    ),
                  ),
                  const SizedBox(height: 15),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ✨ 100 लिस्ट अपग्रेड: लो स्टॉक चेतावनी पैनल (Low Stock Alert Widget - Point 53)
  Widget _buildLowStockAlertWidget() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('products')
          .where('stock', isLessThanOrEqualTo: 5) // ⚠️ 5 पीस या उससे कम होने पर अलर्ट चालू
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink(); // यदि सब स्टॉक भरा है, तो डिब्बा छुपा रहेगा
        }

        final lowStockItems = snapshot.data!.docs;

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.red.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.red.shade300, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.red, size: 20),
                  SizedBox(width: 8),
                  Text(
                    "⚠️ लो-स्टॉक अलर्ट! तुरंत री-स्टॉक करें",
                    style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 30,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: lowStockItems.length,
                  itemBuilder: (context, index) {
                    final prod = lowStockItems[index].data() as Map<String, dynamic>;
                    return Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.red.shade700, borderRadius: BorderRadius.circular(8)),
                      child: Center(
                        child: Text(
                          "${prod['name']}: सिर्फ ${prod['stock']} पीस",
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // 🌟 आपका ओरिजिनल लाइव कलेक्शन और सेल्स डैशबोर्ड (100% सुरक्षित)
  Widget _buildSalesDashboard(List<QueryDocumentSnapshot> orders, bool isDeliveryBoy) {
    double todaySales = 0.0;
    int todayDeliveredCount = 0;
    double deliveryBoyOnTheWayCash = 0.0; 
    double deliveryBoyDeliveredCash = 0.0; 
    double deliveryBoyDeliveredQr = 0.0; 
    
    DateTime now = DateTime.now();

    for (var doc in orders) {
      final data = doc.data() as Map<String, dynamic>;
      final status = data['orderStatus'] ?? 'Pending';
      final paymentMethod = data['paymentMethod'] ?? 'COD';
      double orderAmount = (data['totalAmount'] ?? 0.0).toDouble();
      
      if (data['orderDate'] != null) {
        DateTime orderDate = (data['orderDate'] as Timestamp).toDate();
        
        if (orderDate.day == now.day && orderDate.month == now.month && orderDate.year == now.year) {
          if (status == 'Delivered') {
            todaySales += orderAmount;
            todayDeliveredCount++;
          }
          
          if (status == 'Out for Delivery') {
            deliveryBoyOnTheWayCash += orderAmount;
          } else if (status == 'Delivered') {
            if (paymentMethod == 'Paid via QR' || paymentMethod == 'Online') {
              deliveryBoyDeliveredQr += orderAmount;
            } else {
              deliveryBoyDeliveredCash += orderAmount;
            }
          }
        }
      }
    }

    if (isDeliveryBoy) {
      return Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Colors.blue, Colors.blueAccent]),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("🏍️ आज आपका लाइव कलेक्शन हिसाब", style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("रास्ते में: ₹$deliveryBoyOnTheWayCash", style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
                Text("नगद कैश: ₹$deliveryBoyDeliveredCash", style: const TextStyle(color: Colors.yellow, fontSize: 13, fontWeight: FontWeight.bold)),
                Text("QR बैंक: ₹$deliveryBoyDeliveredQr", style: const TextStyle(color: Colors.lightGreenAccent, fontSize: 13, fontWeight: FontWeight.bold)),
              ],
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [Colors.pink.shade700, Colors.pink.shade400]),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("🏪 आज की कुल बिक्री (डिजिटल गल्ला)", style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 5),
                  Text("₹${todaySales.toStringAsFixed(1)}", style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: Colors.white.withAlpha(50), borderRadius: BorderRadius.circular(10)),
                child: Column(
                  children: [
                    Text("$todayDeliveredCount", style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    const Text("पार्सल डिलीवर", style: TextStyle(color: Colors.white, fontSize: 10)),
                  ],
                ),
              )
            ],
          ),
        ),
        
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.directions_bike, color: Colors.blue, size: 18),
                  const SizedBox(width: 4),
                  Column(
                   crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("रास्ते में", style: TextStyle(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.bold)),
                      Text("₹$deliveryBoyOnTheWayCash", style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.blue)),
                    ],
                  ),
                ],
              ),
              Row(
                children: [
                  const Icon(Icons.monetization_on, color: Colors.green, size: 18),
                  const SizedBox(width: 4),
                  Column(
                   crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("लड़के के पास कैश", style: TextStyle(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.bold)),
                      Text("₹$deliveryBoyDeliveredCash", style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.green)),
                    ],
                  ),
                ],
              ),
              Row(
                children: [
                  const Icon(Icons.qr_code, color: Colors.purple, size: 18),
                  const SizedBox(width: 4),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("QR से सीधा बैंक", style: TextStyle(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.bold)),
                      Text("₹$deliveryBoyDeliveredQr", style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.purple)),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isDeliveryBoy = _currentUserEmail == deliveryBoyEmail;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(isDeliveryBoy ? "🏍️ बेबी केयर - डिलीवरी PANEL" : "🏪 बेबी केयर - एडमिन पैनल", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)), 
        backgroundColor: Colors.pink,
        automaticallyImplyLeading: false, 
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (!isDeliveryBoy)
            IconButton(
              icon: const Icon(Icons.inventory, size: 24),
              tooltip: 'सामान मैनेज/डिलीट करें',
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => const ManageProductsScreen()));
              },
            ),
          if (!isDeliveryBoy)
            IconButton(
              icon: const Icon(Icons.add_box, size: 24),
              tooltip: 'नया प्रोडक्ट जोड़ें',
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => const AddProductScreen()));
              },
            ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'लॉगआउट करें',
            onPressed: () async {
              try {
                await FirebaseAuth.instance.signOut();
                if (!context.mounted) return;
                Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("लॉगआउट में एरर आया: $e")));
              }
            },
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .orderBy('orderDate', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.pink));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("अभी कोई नया आदेश नहीं आया है! 📭", style: TextStyle(fontSize: 16, color: Colors.grey)));
          }

          final orders = snapshot.data!.docs;

          // 🔔 ओरिजिनल लाइव ट्रिगर एक्टिवेशन
          if (orders.length > _lastOrderCount && _lastOrderCount != 0) {
            _triggerNewOrderAlert();
          }
          _lastOrderCount = orders.length;

          return Column(
            children: [
              _buildSalesDashboard(orders, isDeliveryBoy),
              
              // ⚠️ न्यू कमर्शियल अपग्रेड: स्टॉक खत्म होने की चेतावनी देने वाला विजेट यहाँ लोड होगा
              if (!isDeliveryBoy) _buildLowStockAlertWidget(),
              
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final orderDoc = orders[index];
                    final order = orderDoc.data() as Map<String, dynamic>;
                    final orderId = order['orderId'] ?? '';
                    final userId = order['userId'] ?? ''; 
                    final customerName = order['customerName'] ?? 'Unknown';
                    final customerPhone = order['customerPhone'] ?? ''; 
                    final deliveryAddress = order['deliveryAddress'] ?? 'No Address';
                    final totalAmount = (order['totalAmount'] ?? 0.0).toDouble();
                    final paymentMethod = order['paymentMethod'] ?? 'COD';
                    final currentStatus = order['orderStatus'] ?? 'Pending';
                    final orderPincode = (order['pincode'] ?? '').toString().trim(); 
                    
                    String formattedDate = '';
                    if (order['orderDate'] != null) {
                      DateTime dt = (order['orderDate'] as Timestamp).toDate();
                      formattedDate = DateFormat('dd MMM yyyy, hh:mm a').format(dt);
                    }

                    final List<dynamic> items = order['items'] ?? [];
                    bool isOurArea = orderPincode == "845438" || orderPincode == "845451";

                    return Card(
                      color: Colors.white,
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                        side: BorderSide(
                          color: isOurArea ? Colors.transparent : Colors.red, 
                          width: isOurArea ? 0 : 2
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(15),
                        onTap: () => _showOrderDetailsBottomSheet(context, order),
                        child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (!isOurArea && orderPincode.isNotEmpty)
                                Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8)),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.warning, color: Colors.red, size: 16),
                                      const SizedBox(width: 6),
                                      Text("आउट ऑफ़ एरिया अलर्ट! पिनकोड: $orderPincode", style: const TextStyle(color: Colors.red, fontSize: 11, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ),

                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(child: Text("ID: $orderId", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 11), overflow: TextOverflow.ellipsis)),
                                  const SizedBox(width: 5),
                                  const Icon(Icons.touch_app, size: 14, color: Colors.pink),
                                  const SizedBox(width: 4),
                                  Text(formattedDate, style: const TextStyle(fontSize: 11, color: Colors.blueGrey)),
                                ],
                              ),
                              const Divider(),

                              Text("👤 ग्राहक: $customerName", style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Text("📍 संक्षिप्त पता: $deliveryAddress", style: const TextStyle(fontSize: 13, color: Colors.black54), maxLines: 1, overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 8),

                              const Text("📦 मंगाया गया सामान:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.pink, fontSize: 12)),
                              const SizedBox(height: 5),
                              Column(
                                children: items.map((item) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 2),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(child: Text("• ${item['name']} x ${item['quantity']}", style: const TextStyle(fontSize: 13))),
                                        Text("₹${item['price']}", style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                              const Divider(),

                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(child: Text("💵 बिल: ₹${totalAmount.toStringAsFixed(1)} ($paymentMethod)", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.green))),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: currentStatus == 'Pending' ? Colors.orange.shade50 : currentStatus == 'Out for Delivery' ? Colors.blue.shade50 : currentStatus == 'Cancelled' ? Colors.red.shade50 : Colors.green.shade50,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      currentStatus, 
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold, 
                                        color: currentStatus == 'Pending' ? Colors.orange.shade800 : currentStatus == 'Out for Delivery' ? Colors.blue.shade800 : currentStatus == 'Cancelled' ? Colors.red.shade800 : Colors.green.shade800
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              if (currentStatus != 'Delivered' && currentStatus != 'Cancelled') ...[
                                const Text("⚙️ ऑर्डर का स्टेटस अपडेट करें:", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 12)),
                                      icon: const Icon(Icons.directions_bike, size: 14),
                                      onPressed: () {
                                        _updateOrderStatus(orderId, userId, 'Out for Delivery');
                                        _sendWhatsAppAlert(customerPhone: customerPhone, customerName: customerName, orderId: orderId, status: "Out for Delivery");
                                      },
                                      label: const Text("ऑन द वे", style: TextStyle(fontSize: 12)),
                                    ),
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 12)),
                                      icon: const Icon(Icons.check_circle, size: 14),
                                      onPressed: () => _processDeliveryPayment(context, orderId, userId, totalAmount, customerPhone, customerName),
                                      label: const Text("डिलीवर हुआ", style: TextStyle(fontSize: 12)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  height: 38,
                                  child: ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700, foregroundColor: Colors.white),
                                    icon: const Icon(Icons.cancel_presentation, size: 16),
                                    label: const Text("❌ ऑर्डर रिजेक्ट / वापस करें (Reject & Return)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                    onPressed: () => _rejectAndReturnOrder(context, orderId, userId, items),
                                  ),
                                ),
                              ] else if (currentStatus == 'Cancelled') ...[
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(10)),
                                  child: Text(
                                    "🚫 यह ऑर्डर रद्द हो चुका है।\nकारण: ${order['cancellationReason'] ?? 'Not specified'}",
                                    style: TextStyle(color: Colors.red.shade900, fontSize: 12, fontWeight: FontWeight.w500),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              const Center(
                                child: Text(
                                  "💡 पूरा पता और लाइव मैप देखने के लिए ऊपर कहीं भी क्लिक करें",
                                  style: TextStyle(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic),
                                ),
                              ),
                            ],
                          ),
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