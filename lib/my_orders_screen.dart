import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart'; 
import 'package:url_launcher/url_launcher.dart'; 

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  final LatLng _shopLocation = const LatLng(26.7956, 84.5050); 
  final Map<String, bool> _expandedOrders = {}; 

  void _callDeliveryBoy(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  // 💬 न्यू कमर्शियल अपग्रेड: डिलीवरी बॉय को सीधा व्हाट्सएप मैसेज भेजने का प्रीमियम फीचर (सुरक्षित)
  void _chatOnWhatsApp(String phoneNumber, String orderId) async {
    String cleanPhone = phoneNumber.replaceAll("+91", "").trim();
    // सुरक्षित सब-स्ट्रिंग लॉजिक क्रैश से बचाने के लिए
    String shortId = orderId.length > 5 ? orderId.substring(0, 5).toUpperCase() : orderId.toUpperCase();
    String message = "नमस्ते, मैं न्यू बेबी केयर बेतिया से बात कर रहा हूँ। मेरे आर्डर (#$shortId) की लाइव लोकेशन क्या है?";
    String whatsappUrl = "whatsapp://send?phone=+91$cleanPhone&text=${Uri.encodeComponent(message)}";
    
    try {
      if (await canLaunchUrl(Uri.parse(whatsappUrl))) {
        await launchUrl(Uri.parse(whatsappUrl));
      } else {
        String webUrl = "https://wa.me/91$cleanPhone?text=${Uri.encodeComponent(message)}";
        await launchUrl(Uri.parse(webUrl), mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint("व्हाट्सएप खोलने में एरर: $e");
    }
  }

  void _cancelOrder(BuildContext context, String orderId) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text("⚠️ ऑर्डर रद्द करें?"),
        content: const Text("क्या आप सचमुच इस ऑर्डर को कैंसिल करना चाहते हैं?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("नहीं", style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await FirebaseFirestore.instance
                    .collection('orders')
                    .doc(orderId)
                    .update({'orderStatus': 'Cancelled'});

                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("आपका ऑर्डर सफलतापूर्वक रद्द कर दिया गया है।"),
                    backgroundColor: Colors.red,
                  ),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("कैंसिल करने में एरर आया: $e"), backgroundColor: Colors.red),
                );
              }
            },
            child: const Text("हाँ, कैंसिल करें", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineStep({
    required String title,
    required String subtitle,
    required bool isCompleted,
    required bool isCurrent,
    required Color color,
    bool isLast = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: isCompleted ? color : Colors.grey.shade300,
                shape: BoxShape.circle,
                border: isCurrent ? Border.all(color: Colors.black, width: 2) : null,
              ),
              child: isCompleted
                  ? const Icon(Icons.check, size: 12, color: Colors.white)
                  : null,
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 35,
                color: isCompleted ? color : Colors.grey.shade300,
              ),
          ],
        ),
        const SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: isCompleted ? Colors.black : Colors.grey,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: isCompleted ? Colors.black54 : Colors.grey.shade400),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? "";

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text("📦 मेरे ऑर्डर्स (My Orders)", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18)),
        backgroundColor: Colors.pink,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: currentUserId.isEmpty
          ? const Center(child: Text("कृपया पहले लॉगिन करें!"))
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('orders')
                  .where('userId', isEqualTo: currentUserId)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Colors.pink));
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text("आपने अभी तक कोई ऑर्डर नहीं किया है! 🛒", style: TextStyle(fontSize: 16, color: Colors.grey)),
                  );
                }

                final myOrders = snapshot.data!.docs;
                myOrders.sort((a, b) {
                  Timestamp t1 = (a.data() as Map<String, dynamic>)['orderDate'] ?? Timestamp.now();
                  Timestamp t2 = (b.data() as Map<String, dynamic>)['orderDate'] ?? Timestamp.now();
                  return t2.compareTo(t1);
                });

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: myOrders.length,
                  itemBuilder: (context, index) {
                    final orderDoc = myOrders[index];
                    final orderData = orderDoc.data() as Map<String, dynamic>;
                    
                    final orderId = orderData['orderId'] ?? '';
                    final totalAmount = orderData['totalAmount'] ?? 0.0;
                    final currentStatus = orderData['orderStatus'] ?? 'Pending';
                    final List<dynamic> items = orderData['items'] ?? [];
                    
                    final double customerLat = (orderData['latitude'] ?? 26.7956).toDouble();
                    final double customerLng = (orderData['longitude'] ?? 84.5050).toDouble();
                    final LatLng customerLocation = LatLng(customerLat, customerLng);

                    final double boyLat = (orderData['deliveryBoyLatitude'] ?? _shopLocation.latitude).toDouble();
                    final double boyLng = (orderData['deliveryBoyLongitude'] ?? _shopLocation.longitude).toDouble();
                    final LatLng boyLocation = LatLng(boyLat, boyLng);

                    final String deliveryPhone = orderData['deliveryBoyPhone'] ?? "9798921501"; 
                    bool isExpanded = _expandedOrders[orderId] ?? false;

                    String formattedDate = '';
                    if (orderData['orderDate'] != null) {
                      DateTime dt = (orderData['orderDate'] as Timestamp).toDate();
                      formattedDate = DateFormat('dd MMM yyyy, hh:mm a').format(dt);
                    }

                    return Card(
                      color: Colors.white,
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(15),
                        onTap: () {
                          setState(() {
                            _expandedOrders[orderId] = !isExpanded;
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      "ऑर्डर ID: $orderId",
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 12),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(formattedDate, style: const TextStyle(fontSize: 11, color: Colors.blueGrey)),
                                ],
                              ),
                              const Divider(),

                              const Text("मंगाया गया सामान:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.pink, fontSize: 13)),
                              const SizedBox(height: 8),
                              
                              Column(
                                children: items.map((item) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 4),
                                    child: Row(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(6),
                                          child: Image.network(
                                            item['image'] ?? "https://picsum.photos/200",
                                            width: 35,
                                            height: 35,
                                            fit: BoxFit.cover,
                                            errorBuilder: (context, error, stackTrace) => const Icon(Icons.image, size: 35, color: Colors.grey),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            "${item['name']} x ${item['quantity']}", 
                                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Text("₹${item['price']}", style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87)),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                              const Divider(),

                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text("कुल भुगतान: ₹${totalAmount.toStringAsFixed(1)}", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.green)),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: currentStatus == 'Pending' ? Colors.orange.shade50 : currentStatus == 'Out for Delivery' ? Colors.blue.shade50 : currentStatus == 'Cancelled' ? Colors.red.shade50 : Colors.green.shade50,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      currentStatus == 'Pending' ? "⏳ सुरक्षित प्राप्त" : currentStatus == 'Out for Delivery' ? "🏍️ रास्ते में है" : currentStatus == 'Cancelled' ? "❌ रद्द किया गया" : "✅ डिलीवर हुआ",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: currentStatus == 'Pending' ? Colors.orange.shade800 : currentStatus == 'Out for Delivery' ? Colors.blue.shade800 : currentStatus == 'Cancelled' ? Colors.red.shade800 : Colors.green.shade800,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              if (currentStatus == 'Pending') ...[
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  height: 38,
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.red,
                                      side: const BorderSide(color: Colors.red, width: 1.2),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                    icon: const Icon(Icons.cancel, size: 16),
                                    label: const Text("❌ ऑर्डर कैंसिल करें (Cancel Order)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                    onPressed: () => _cancelOrder(context, orderId),
                                  ),
                                ),
                              ],

                              if (isExpanded && currentStatus != 'Cancelled') ...[
                                const Divider(height: 25),
                                const Text("📊 लाइव आर्डर ट्रैकिंग स्थिति:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87)),
                                const SizedBox(height: 15),

                                _buildTimelineStep(
                                  title: "⏳ सुरक्षित प्राप्त (Order Placed)",
                                  subtitle: "आपका ऑर्डर न्यू बेबी केयर स्टोर पर स्वीकार कर लिया गया है।",
                                  isCompleted: true,
                                  isCurrent: currentStatus == 'Pending',
                                  color: Colors.orange,
                                ),
                                _buildTimelineStep(
                                  title: "🏍️ रास्ते में है (Out for Delivery)",
                                  subtitle: "डिलीवरी पार्टनर आपकी लोकेशन के लिए निकल चुका है। (45 Min Delivery)",
                                  isCompleted: currentStatus == 'Out for Delivery' || currentStatus == 'Delivered',
                                  isCurrent: currentStatus == 'Out for Delivery',
                                  color: Colors.blue,
                                ),
                                _buildTimelineStep(
                                  title: "✅ सफलतापूर्वक डिलीवर हुआ",
                                  subtitle: "पार्सल आपको सौंप दिया गया है। हमारे यहाँ से खरीदारी के लिए धन्यवाद!",
                                  isCompleted: currentStatus == 'Delivered',
                                  isCurrent: currentStatus == 'Delivered',
                                  color: Colors.green,
                                  isLast: true,
                                ),

                                if (currentStatus == 'Out for Delivery') ...[
                                  const SizedBox(height: 20),
                                  const Text("📍 आपके पार्सल का लाइव रूट (Route map):", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.blue)),
                                  const SizedBox(height: 10),
                                  Container(
                                    height: 180,
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: Colors.blue.shade200, width: 2),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: GoogleMap(
                                        initialCameraPosition: CameraPosition(target: customerLocation, zoom: 14.0),
                                        polylines: {
                                          Polyline(
                                            polylineId: const PolylineId("delivery_route"),
                                            points: [_shopLocation, boyLocation, customerLocation],
                                            color: Colors.blue.shade700,
                                            width: 4,
                                          )
                                        },
                                        markers: {
                                          Marker(
                                            markerId: const MarkerId("shop_loc"),
                                            position: _shopLocation,
                                            infoWindow: const InfoWindow(title: "न्यू बेबी केयर स्टोर"),
                                            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueCyan),
                                          ),
                                          Marker(
                                            // 🌟 लाइव फिक्स: अक्षांश और देशांतर को आईडी में बांधा ताकि पिन मैप पर लाइव स्मूथ मूव करे
                                            markerId: MarkerId("boy_loc_${boyLat}_${boyLng}"),
                                            position: boyLocation, 
                                            infoWindow: const InfoWindow(title: "डिलीवरी बॉय"),
                                            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
                                          ),
                                          Marker(
                                            markerId: const MarkerId("customer_loc"),
                                            position: customerLocation,
                                            infoWindow: const InfoWindow(title: "आपका घर"),
                                            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueMagenta),
                                          ),
                                        },
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: SizedBox(
                                          height: 42,
                                          child: ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade600, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                                            icon: const Icon(Icons.call, size: 16),
                                            label: const Text("कॉल करें", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                            onPressed: () => _callDeliveryBoy(deliveryPhone), 
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: SizedBox(
                                          height: 42,
                                          child: ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade600, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                                            icon: const Icon(Icons.message, size: 16),
                                            label: const Text("व्हाट्सएप चैट", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                            onPressed: () => _chatOnWhatsApp(deliveryPhone, orderId), 
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ] else if (currentStatus != 'Cancelled') ...[
                                const SizedBox(height: 10),
                                const Center(
                                  child: Text("💡 लाइव ट्रैकिंग और नक्शा देखने के लिए यहाँ क्लिक करें", style: TextStyle(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic)),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}