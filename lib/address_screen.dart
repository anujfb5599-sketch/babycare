import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; 
import 'package:firebase_auth/firebase_auth.dart'; 
import 'package:google_maps_flutter/google_maps_flutter.dart'; 
import 'package:url_launcher/url_launcher.dart'; 
import 'package:geolocator/geolocator.dart'; 
import 'package:geocoding/geocoding.dart'; 
import 'package:http/http.dart' as http; 
import 'dart:convert'; 
import 'dart:math' as math; 
import 'order_success_screen.dart';
import 'main.dart'; 

class AddressScreen extends StatefulWidget {
  final double finalPrice;

  const AddressScreen({
    super.key,
    this.finalPrice = 0,
  });

  @override
  State<AddressScreen> createState() => _AddressScreenState();
}

class _AddressScreenState extends State<AddressScreen> {
  final _formKey = GlobalKey<FormState>(); 
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();
  
  final TextEditingController _couponController = TextEditingController();
  double _discountAmount = 0.0;
  double _calculatedFinalPrice = 0.0;
  String _appliedCoupon = "";

  String _selectedPaymentMode = "Cash on Delivery (COD)"; 
  bool _isLoading = false; 
  bool _isSavedAddressesLoading = true; 

  List<Map<String, dynamic>> _savedAddresses = [];
  String? _selectedAddressId; 
  bool _showNewAddressForm = false; 
  String? _editingAddressId; 

  GoogleMapController? _mapController;
  LatLng _pickedLocation = const LatLng(26.7956, 84.5050); 
  final Set<Marker> _markers = {};

  final LatLng _shopLocation = const LatLng(26.7956, 84.5050); 

  final String companyUpiId = "babycarebth@nyes"; 
  final String companyName = "New Baby Care Bettiah";

  // 🔥 लाइव बिलिंग वेरिएबल्स (अपग्रेड: ₹149 फ्री डिलीवरी लिमिट और ₹5 प्रोसेसिंग चार्ज)
  double _deliveryCharge = 0.0;
  double _processingFee = 5.0; // ₹5 फिक्स प्लेटफॉर्म/प्रोसेसिंग शुल्क
  double _gstAmount = 0.0;
  double _netPayable = 0.0;

  @override
  void initState() {
    super.initState();
    _setInitialMarker(_pickedLocation);
    _pinController.text = "845438"; 
    _calculatedFinalPrice = widget.finalPrice; 
    _recalculateBill(); 
    _fetchSavedAddresses(); 
    _loadLoggedInUserPhone(); 
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _pinController.dispose();
    _couponController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  // 📊 न्यू कमर्शियल अपग्रेड: ₹149 लिमिट और ₹5 प्रोसेसिंग फीस के हिसाब से नया गणित
  void _recalculateBill() {
    double basePriceAfterDiscount = widget.finalPrice - _discountAmount;
    if (basePriceAfterDiscount < 0) basePriceAfterDiscount = 0;

    // बेतिया स्टोर नियम: यदि कूपन फ्री डिलीवरी का नहीं है और दाम ₹149 से कम है, तभी ₹30 लगेगा
    if (_appliedCoupon == "FREEDELIVERY") {
      _deliveryCharge = 0.0;
    } else {
      _deliveryCharge = basePriceAfterDiscount < 149.0 ? 30.0 : 0.0;
    }

    _gstAmount = basePriceAfterDiscount * 0.05;
    
    // कुल भुगतान = डिस्काउंट के बाद की राशि + डिलीवरी चार्ज + ₹5 प्रोसेसिंग फीस
    _netPayable = basePriceAfterDiscount + _deliveryCharge + _processingFee;
  }

  void _applyCouponCode() {
    String code = _couponController.text.trim().toUpperCase();
    if (code.isEmpty) return;

    setState(() {
      if (code == "FIRST50") {
        if (widget.finalPrice >= 200) {
          _discountAmount = 50.0;
          _appliedCoupon = code;
          _showSnackBar("🎉 कूपन लागू: ₹50 की छूट मिल गई!", Colors.green);
        } else {
          _showSnackBar("⚠️ यह कूपन न्यूनतम ₹200 के ऑर्डर पर ही मान्य है!", Colors.orange);
        }
      } else if (code == "FREEDELIVERY") {
        _discountAmount = 0.0;
        _appliedCoupon = code;
        _showSnackBar("🚚 मुफ़्त होम डिलीवरी कूपन सक्रिय!", Colors.blue);
      } else {
        _showSnackBar("❌ गलत या अमान्य कूपन कोड!", Colors.red);
      }
      _recalculateBill(); 
    });
  }

  void _showSnackBar(String message, Color bgColor) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message, style: const TextStyle(fontWeight: FontWeight.bold)), backgroundColor: bgColor),
    );
  }

  void _loadLoggedInUserPhone() {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null && user.phoneNumber != null) {
      String cleanPhone = user.phoneNumber!.replaceAll("+91", "").trim();
      _phoneController.text = cleanPhone; 
    }
  }

  Future<void> _getAddressFromLatLng(LatLng position) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        
        String subLocality = place.subLocality ?? "";
        String locality = place.locality ?? "";
        String name = place.name ?? "";
        String street = place.street ?? "";
        
        String fullAddress = "";
        if (name.isNotEmpty && name != street) fullAddress += "$name, ";
        if (street.isNotEmpty) fullAddress += "$street, ";
        if (subLocality.isNotEmpty) fullAddress += "$subLocality, ";
        if (locality.isNotEmpty) fullAddress += locality;

        if (fullAddress.isEmpty) {
          fullAddress = "📍 लाइव मैप लोकेशन: (${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)})";
        }

        setState(() {
          _addressController.text = fullAddress;
          if (place.postalCode != null && place.postalCode!.isNotEmpty) {
            _pinController.text = place.postalCode!;
          }
        });
      }
    } catch (e) {
      debugPrint("पता खींचने में एरर आया: $e");
      setState(() {
        _addressController.text = "📍 लाइव मैप लोकेशन: (${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)})";
      });
    }
  }

  Future<void> _getCurrentLiveLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      
      setState(() => _isLoading = true);
      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      LatLng currentLatLng = LatLng(position.latitude, position.longitude);
      
      _mapController?.animateCamera(CameraUpdate.newLatLngZoom(currentLatLng, 16.5));
      _setInitialMarker(currentLatLng);
      
      await _getAddressFromLatLng(currentLatLng); 
      setState(() => _isLoading = false);
    } catch (e) {
      setState(() => _isLoading = false);
      debugPrint("जीपीएस एरर: $e");
    }
  }

  double _calculateDistance(LatLng pos1, LatLng pos2) {
    var p = 0.017453292519943295; 
    var c = math.cos;
    var a = 0.5 - c((pos2.latitude - pos1.latitude) * p)/2 + 
          c(pos1.latitude * p) * c(pos2.latitude * p) * (1 - c((pos2.longitude - pos1.longitude) * p))/2;
    return 12742 * math.asin(math.sqrt(a)); 
  }

  void _fetchSavedAddresses() async {
    try {
      String uid = FirebaseAuth.instance.currentUser?.uid ?? "unknown_user";
      var snapshot = await FirebaseFirestore.instance
          .collection('Users')
          .doc(uid)
          .collection('my_addresses')
          .get();

      List<Map<String, dynamic>> tempAddresses = [];
      for (var doc in snapshot.docs) {
        var data = doc.data();
        data['id'] = doc.id;
        tempAddresses.add(data);
      }

      setState(() {
        _savedAddresses = tempAddresses;
        _isSavedAddressesLoading = false;
        if (_savedAddresses.isNotEmpty) {
          _selectedAddressId = _savedAddresses.first['id'];
          _showNewAddressForm = false;
        } else {
          _showNewAddressForm = true;
        }
      });
    } catch (e) {
      setState(() {
        _isSavedAddressesLoading = false;
        _showNewAddressForm = true;
      });
    }
  }

  void _deleteAddress(String addressId) async {
    String uid = FirebaseAuth.instance.currentUser?.uid ?? "unknown_user";
    try {
      await FirebaseFirestore.instance
          .collection('Users')
          .doc(uid)
          .collection('my_addresses')
          .doc(addressId)
          .delete();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("पता सफलतापूर्वक हटा दिया गया!"), backgroundColor: Colors.red),
      );
      _fetchSavedAddresses(); 
    } catch (e) {
      debugPrint("Delete Error: $e");
    }
  }

  void _startEditingAddress(Map<String, dynamic> addr) {
    setState(() {
      _editingAddressId = addr['id'];
      _showNewAddressForm = true;
      _selectedAddressId = null;
      _nameController.text = addr['customerName'] ?? "";
      _phoneController.text = addr['customerPhone'] ?? "";
      _addressController.text = addr['deliveryAddress'] ?? "";
      _pinController.text = addr['pincode'] ?? "845438";
      _pickedLocation = LatLng((addr['latitude'] ?? 26.7956).toDouble(), (addr['longitude'] ?? 84.5050).toDouble());
      _setInitialMarker(_pickedLocation);
    });
    _mapController?.animateCamera(CameraUpdate.newLatLngZoom(_pickedLocation, 15));
  }

  void _setInitialMarker(LatLng position) {
    setState(() {
      _pickedLocation = position;
      _markers.clear();
      _markers.add(
        Marker(
          markerId: const MarkerId("picked_location"),
          position: position,
          draggable: true,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueMagenta),
          onDragEnd: (newPosition) async {
            setState(() { _pickedLocation = newPosition; });
            await _getAddressFromLatLng(newPosition); 
          },
        ),
      );
    });
  }

  void _startDirectUpiPayment() async {
    final String upiUriString = 
        "upi://pay?pa=$companyUpiId&pn=${Uri.encodeComponent(companyName)}&am=${_netPayable.toStringAsFixed(2)}&cu=INR";
    final Uri upiLaunchUri = Uri.parse(upiUriString);
    try {
      final bool canLaunch = await canLaunchUrl(upiLaunchUri);
      if (canLaunch) {
        await launchUrl(upiLaunchUri, mode: LaunchMode.externalApplication);
        _uploadOrderToFirestore(transactionId: "DIRECT_UPI_APP");
      } else {
        setState(() => _isLoading = false);
        _showErrorDialog(
          "📱 कोई UPI ऐप नहीं मिला", 
          "आपके मोबाइल में सीधे पेमेंट करने के लिए PhonePe या Google Pay इंस्टॉल नहीं है। कृपया Cash on Delivery (COD) चुनें।"
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _verifyAndPlaceOrder() async {
    String pin = "845438";
    LatLng finalCustomerLoc = _pickedLocation;

    if (!_showNewAddressForm && _selectedAddressId != null) {
      var selectedData = _savedAddresses.firstWhere((element) => element['id'] == _selectedAddressId);
      pin = selectedData['pincode'] ?? "845438";
      finalCustomerLoc = LatLng((selectedData['latitude'] ?? _pickedLocation.latitude).toDouble(), (selectedData['longitude'] ?? _pickedLocation.longitude).toDouble());
    } else {
      if (!_formKey.currentState!.validate()) {
        return;
      }
      pin = _pinController.text.trim();
    }

    if (pin != "845438" && pin != "845451") {
      _showErrorDialog("🚚 आउट ऑफ डिलीवरी", "न्यू बेबी केयर अभी केवल बेतिया लोकल (845438/845451) में ही सेवा प्रदान करता है।");
      return;
    }

    double distanceInKm = _calculateDistance(_shopLocation, finalCustomerLoc);
    if (distanceInKm > 5.0) {
      _showErrorDialog(
        "📍 दूरी बहुत अधिक है (${distanceInKm.toStringAsFixed(1)} KM)", 
        "सॉरी! न्यू बेबी केयर स्टोर से केवल 5 किलोमीटर के दायरे में ही होम डिलीवरी करता है। कृपया मैप का पिन बेतिया शहर के अंदर सेट करें।"
      );
      return;
    }

    setState(() => _isLoading = true);
    if (_selectedPaymentMode == "Online Payment") {
      _startDirectUpiPayment();
    } else {
      _uploadOrderToFirestore(transactionId: "CASH_ON_DELIVERY");
    }
  }

  void _showErrorDialog(String title, String content) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("ठीक है", style: TextStyle(color: Colors.pink, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _notifyAdminNewOrder(String customerName, double totalAmount) async {
    try {
      var adminSnapshot = await FirebaseFirestore.instance.collection('Users').where('role', isEqualTo: 'admin').get();
      
      for (var doc in adminSnapshot.docs) {
        String? adminToken = doc.data()['fcmToken'];
        if (adminToken == null || adminToken.isEmpty) continue;

        await http.post(
          Uri.parse('https://fcm.googleapis.com/fcm/send'),
          headers: <String, String>{
            'Content-Type': 'application/json',
            'Authorization': 'key=YOUR_FIREBASE_SERVER_KEY_HERE', 
          },
          body: jsonEncode(<String, dynamic>{
            'notification': <String, dynamic>{
              'title': '📦 न्यू बेबी केयर बेतिया',
              'body': '$customerName का ₹$totalAmount का नया ऑर्डर प्राप्त हुआ है!',
            },
            'priority': 'high',
            'to': adminToken,
          }),
        );
      }
    } catch (e) {
      debugPrint("Admin Notification Error: $e");
    }
  }

  void _uploadOrderToFirestore({required String transactionId}) async {
    String name = "";
    String phone = "";
    String address = "";
    String pin = "";
    double lat = _pickedLocation.latitude;
    double lng = _pickedLocation.longitude;
    String uid = FirebaseAuth.instance.currentUser?.uid ?? "unknown_user";

    if (!_showNewAddressForm && _selectedAddressId != null) {
      var selectedData = _savedAddresses.firstWhere((element) => element['id'] == _selectedAddressId);
      name = selectedData['customerName'] ?? "";
      phone = selectedData['customerPhone'] ?? "";
      address = selectedData['deliveryAddress'] ?? "";
      pin = selectedData['pincode'] ?? "";
      lat = (selectedData['latitude'] ?? _pickedLocation.latitude).toDouble();
      lng = (selectedData['longitude'] ?? _pickedLocation.longitude).toDouble();
    } else {
      name = _nameController.text.trim();
      phone = _phoneController.text.trim(); 
      address = _addressController.text.trim();
      pin = _pinController.text.trim();
    }

    try {
      String orderId = FirebaseFirestore.instance.collection('orders').doc().id;

      List<Map<String, dynamic>> orderItems = cartItems.map((item) {
        return {
          'name': item['name'] ?? '',
          'price': item['price'] ?? 0.0,
          'quantity': item['quantity'] ?? 1,
          'image': item['image'] ?? '', 
        };
      }).toList();

      if (_showNewAddressForm) {
        var addrCollection = FirebaseFirestore.instance.collection('Users').doc(uid).collection('my_addresses');
        var addrData = {
          'customerName': name,
          'customerPhone': phone,
          'deliveryAddress': address,
          'pincode': pin,
          'latitude': lat,
          'longitude': lng,
          'savedAt': FieldValue.serverTimestamp(), 
        };
        if (_editingAddressId != null) {
          await addrCollection.doc(_editingAddressId).update(addrData);
        } else {
          await addrCollection.add(addrData);
        }
      }

      await FirebaseFirestore.instance.collection('orders').doc(orderId).set({
        'orderId': orderId,
        'userId': uid,
        'customerName': name,
        'customerPhone': phone, 
        'deliveryAddress': address,
        'pincode': pin,
        'latitude': lat,
        'longitude': lng,
        'paymentMethod': _selectedPaymentMode,
        'transactionId': transactionId, 
        'items': orderItems,
        'cartAmount': widget.finalPrice,
        'deliveryCharge': _deliveryCharge,
        'processingFee': _processingFee, // डेटाबेस में नया फील्ड लॉक किया
        'gstAmount': _gstAmount,
        'discountAmount': _discountAmount,
        'totalAmount': _netPayable, 
        'couponApplied': _appliedCoupon,
        'orderDate': FieldValue.serverTimestamp(),
        'orderStatus': 'Pending',
      });

      await _notifyAdminNewOrder(name, _netPayable);

      setState(() {
        cartItems.clear(); 
        _isLoading = false;
      });

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const OrderSuccessScreen()),
        (route) => false,
      );
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorDialog("❌ ऑर्डर फेल", "डेटाबेस सिंक एरर: $e");
    }
  }

  Widget _buildPaymentOptionCard({
    required String title,
    required String value,
    required IconData icon,
    required Color iconColor,
    Widget? trailingWidget,
  }) {
    bool isSelected = _selectedPaymentMode == value;
    return GestureDetector(
      onTap: () {
        setState(() { _selectedPaymentMode = value; });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: isSelected ? Colors.pink : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 5, offset: const Offset(0, 2))
          ],
        ),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 24),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87)),
                ],
              ),
            ),
            if (trailingWidget != null) trailingWidget,
            const SizedBox(width: 10),
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: isSelected ? Colors.pink : Colors.grey, width: 2),
                color: isSelected ? Colors.pink : Colors.transparent,
              ),
              child: isSelected ? const Icon(Icons.check, size: 12, color: Colors.white) : null,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text("Delivery Details", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.pink,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isSavedAddressesLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.pink))
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_savedAddresses.isNotEmpty) ...[
                      const Text(
                        "🏠 अपने सेव किए पते चुनें:",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                      ),
                      const SizedBox(height: 10),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _savedAddresses.length,
                        itemBuilder: (context, index) {
                          var addr = _savedAddresses[index];
                          bool isSelected = _selectedAddressId == addr['id'] && !_showNewAddressForm;
                          return Card(
                            color: Colors.white,
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                              side: BorderSide(color: isSelected ? Colors.pink : Colors.grey.shade300, width: isSelected ? 2 : 1),
                            ),
                            child: Column(
                              children: [
                                RadioListTile<String>(
                                  activeColor: Colors.pink,
                                  title: Text("${addr['customerName']} (${addr['customerPhone']})", style: const TextStyle(fontWeight: FontWeight.bold)),
                                  subtitle: Text("${addr['deliveryAddress']}\nपिनकोड: ${addr['pincode']}"),
                                  value: addr['id'].toString(),
                                  groupValue: _showNewAddressForm ? null : _selectedAddressId,
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedAddressId = value;
                                      _showNewAddressForm = false;
                                      _editingAddressId = null;
                                    });
                                  },
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(right: 15, bottom: 10),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      TextButton.icon(
                                        icon: const Icon(Icons.edit, size: 16, color: Colors.blue),
                                        label: const Text("एडिट करें", style: TextStyle(color: Colors.blue, fontSize: 12)),
                                        onPressed: () => _startEditingAddress(addr),
                                      ),
                                      const SizedBox(width: 10),
                                      TextButton.icon(
                                        icon: const Icon(Icons.delete, size: 16, color: Colors.red),
                                        label: const Text("हटाएं", style: TextStyle(color: Colors.red, fontSize: 12)),
                                        onPressed: () => _deleteAddress(addr['id']),
                                      ),
                                    ],
                                  ),
                                )
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                    ],

                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.pink, side: const BorderSide(color: Colors.pink, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 15),
                      ),
                      icon: Icon(_showNewAddressForm ? Icons.check_circle : Icons.add_location_alt),
                      label: Text(
                        _showNewAddressForm 
                            ? (_editingAddressId != null ? "✏️ आप पता एडिट कर रहे हैं" : "👉 नए एड्रेस फॉर्म पर ही हैं") 
                            : "➕ किसी नए पते पर मँगाएं (Add New Address)",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onPressed: () {
                        setState(() {
                          _showNewAddressForm = true;
                          _selectedAddressId = null;
                          _editingAddressId = null;
                          _nameController.clear();
                          _loadLoggedInUserPhone(); 
                          _addressController.clear();
                          _pinController.text = "845438";
                        });
                      },
                    ),
                    const SizedBox(height: 25),

                    if (_showNewAddressForm) ...[
                      Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "📍 लाइव लोकेशन चुनें (पिन को अपने घर पर Set करें)",
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.pink),
                            ),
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
                                  initialCameraPosition: CameraPosition(target: _pickedLocation, zoom: 14.5),
                                  onMapCreated: (controller) => _mapController = controller,
                                  markers: _markers,
                                  myLocationEnabled: true, 
                                  myLocationButtonEnabled: false, 
                                  onTap: (position) => _setInitialMarker(position),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              height: 40,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade600, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                                icon: const Icon(Icons.gps_fixed, size: 16),
                                label: const Text("📍 मेरी लाइव लोकेशन ढूंढें (Get GPS Location)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                onPressed: _getCurrentLiveLocation,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              _editingAddressId != null ? "✏️ पते का विवरण सुधारें" : "🚚 नए डिलीवरी का विवरण भरें (केवल बेतिया)",
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 15),
                            TextFormField(
                              controller: _nameController,
                              decoration: const InputDecoration(labelText: "पूरा नाम", border: OutlineInputBorder(), prefixIcon: Icon(Icons.person)),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'कृपया अपना नाम दर्ज करें';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 15),
                            
                            TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(labelText: "मोबाइल नंबर (कॉल करने के लिए)", border: OutlineInputBorder(), prefixIcon: Icon(Icons.phone)),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'कृपया mobile number दर्ज करें';
                                }
                                if (value.trim().length != 10) {
                                  return 'कृपया सही 10 अंकों का मोबाइल नंबर ही डालें';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 15),
                            TextFormField(
                              controller: _addressController,
                              maxLines: 2,
                              decoration: const InputDecoration(labelText: "घर का पता (गली, mohalla, लैंडमार्क)", border: OutlineInputBorder(), prefixIcon: Icon(Icons.home)),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'कृपया घर का पता and लैंडमार्क दर्ज करें';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 15),
                            TextFormField(
                              controller: _pinController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: "पिनकोड (जैसे: 845438)", border: OutlineInputBorder(), prefixIcon: Icon(Icons.location_on)),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'कृपया पिनकोड दर्ज करें';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 25),
                          ],
                        ),
                      ),
                    ],

                    const Text("🎫 प्रोमो कूपन कोड लागू करें", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _couponController,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              hintText: "जैसे: FIRST50 या FREEDELIVERY",
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.pink, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                          onPressed: _applyCouponCode,
                          child: const Text("लागू करें", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    if (_appliedCoupon.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text("✓ कूपन '$_appliedCoupon' सफलतापूर्वक लागू हुआ!", style: const TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
                    ],
                    const SizedBox(height: 25),

                    const Text("💳 पेमेंट का तरीका चुनें", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                    const SizedBox(height: 12),
                    
                    _buildPaymentOptionCard(
                      title: "Cash on Delivery (COD)",
                      value: "Cash on Delivery (COD)",
                      icon: Icons.payments,
                      iconColor: Colors.green,
                    ),
                    _buildPaymentOptionCard(
                      title: "Online Payment (UPI, GPay, PhonePe)",
                      value: "Online Payment",
                      icon: Icons.account_balance_wallet,
                      iconColor: Colors.blue,
                      trailingWidget: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(6)),
                            child: const Text("UPI", style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.blue)),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: Colors.purple.shade50, borderRadius: BorderRadius.circular(6)),
                            child: const Text("Cards", style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.purple)),
                          ),
                        ],
                      ),
                    ),
                    
                    const Divider(height: 40),
                    
                    // फ्लिपकार्ट-ब्लिंकिट स्टाइल मर्चेंट बिल ब्रेकअप ढांचा विथ लाइव जीएसटी, डिलीवरी चार्ज एवं ₹5 प्रोसेसिंग फीस
                    const Text("📊 बिल का पूरा विवरण:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.grey)),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("मूल राशि (Cart Amount):", style: TextStyle(fontSize: 14, color: Colors.black54)),
                        Text("₹${widget.finalPrice.toStringAsFixed(1)}", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                      ],
                    ),
                    if (_discountAmount > 0) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("कूपन छूट (Coupon Discount):", style: TextStyle(fontSize: 14, color: Colors.green)),
                          Text("- ₹${_discountAmount.toStringAsFixed(1)}", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.green)),
                        ],
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("📦 जीएसटी टैक्स ब्रेकअप (5% GST Incl.):", style: TextStyle(fontSize: 13, color: Colors.blueGrey, fontStyle: FontStyle.italic)),
                        Text("₹${_gstAmount.toStringAsFixed(1)}", style: const TextStyle(fontSize: 13, color: Colors.blueGrey, fontStyle: FontStyle.italic)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("🛠️ प्रोसेसिंग फीस (प्लेटफॉर्म शुल्क):", style: TextStyle(fontSize: 14, color: Colors.black54)),
                        Text("₹${_processingFee.toStringAsFixed(0)}", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.blue)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("डिलीवरी शुल्क (Delivery):", style: TextStyle(fontSize: 14, color: Colors.black54)),
                        Text(
                          _deliveryCharge == 0.0 ? "FREE" : "₹${_deliveryCharge.toStringAsFixed(0)}", 
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _deliveryCharge == 0.0 ? Colors.green : Colors.red.shade700)
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("कुल भुगतान (Net Payable):", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        Text("₹${_netPayable.toStringAsFixed(1)}", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.pink)),
                      ],
                    ),
                    const SizedBox(height: 25),

                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.pink,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                          elevation: 2,
                        ),
                        onPressed: _isLoading ? null : _verifyAndPlaceOrder,
                        icon: const Icon(Icons.lock_outline, color: Colors.white, size: 18), 
                        label: _isLoading
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text("सुरक्षित पेमेंट करें (45 Min Delivery)", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 50), 
                  ],
                ),
              ),
            ),
    );
  }
}