import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart'; 
import 'package:cloud_firestore/cloud_firestore.dart'; 
import 'package:url_launcher/url_launcher.dart'; 
import 'login_screen.dart'; 
import 'my_orders_screen.dart'; 

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // 💬 सीधे व्हाट्सएप पर चैट खोलने का ओरिजिनल फंक्शन (सुरक्षित)
  void _openWhatsAppSupport(BuildContext context) async {
    String phoneNumber = "+919798921501"; 
    String message = "Hello New Baby Care, मुझे ऑर्डर के बारे में मदद चाहिए।"; 
    
    String whatsappUrl = "whatsapp://send?phone=$phoneNumber&text=${Uri.encodeComponent(message)}";
    Uri launchUri = Uri.parse(whatsappUrl);

    try {
      if (await canLaunchUrl(launchUri)) {
        await launchUrl(launchUri);
      } else {
        String webUrl = "https://wa.me/${phoneNumber.replaceAll('+', '')}?text=${Uri.encodeComponent(message)}";
        await launchUrl(Uri.parse(webUrl), mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("व्हाट्सएप खोलने में दिक्कत आई: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }

  // 📝 नया पता जोड़ने या बदलने का सुंदर डायलॉग框 बॉक्स (Flipkart स्टाइल खंड-बाय-खंड - नाम फिक्स अपग्रेड)
  void _showAddressDialog(BuildContext context, String currentUserId, Map<String, dynamic> currentAddressData, String currentProfileName) {
    // 🌟 महा फिक्स: अगर एड्रेस में नाम खाली है, तो मुख्य प्रोफाइल नाम को डिफ़ॉल्ट रूप से इनपुट बॉक्स में दिखाएगा
    final TextEditingController nameController = TextEditingController(
      text: (currentAddressData['name'] != null && currentAddressData['name'].toString().isNotEmpty)
          ? currentAddressData['name']
          : currentProfileName
    );
    final TextEditingController phoneController = TextEditingController(text: currentAddressData['phone'] ?? '');
    final TextEditingController streetController = TextEditingController(text: currentAddressData['street'] ?? '');
    final TextEditingController cityController = TextEditingController(text: currentAddressData['city'] ?? 'Bettiah');
    final TextEditingController pincodeController = TextEditingController(text: currentAddressData['pincode'] ?? '');

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.edit_location_alt, color: Colors.pink),
              SizedBox(width: 10),
              Text("डिलीवरी का पता बदलें", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: "पूरा नाम", border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: "मोबाइल नंबर", border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: streetController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: "घर का नंबर, गली, मोहल्ला, लैंडमार्क", border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: cityController,
                  decoration: const InputDecoration(labelText: "शहर / कस्बा", border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: pincodeController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(labelText: "पिनकोड (Pincode)", border: OutlineInputBorder(), counterText: "", contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("रद्द करें", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.pink, 
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                String uName = nameController.text.trim();
                String uPhone = phoneController.text.trim();
                String uStreet = streetController.text.trim();
                String uCity = cityController.text.trim();
                String uPincode = pincodeController.text.trim();

                if (uName.isEmpty || uPhone.isEmpty || uStreet.isEmpty || uPincode.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("कृपया सभी जरूरी खंड भरें!"), backgroundColor: Colors.orange),
                  );
                  return;
                }

                // 🌟 महा महा फिक्स: अब यह डेटाबेस के मुख्य 'name' और 'phone' फील्ड को भी सिंक करेगा ताकि नाम तुरंत बदल जाए
                await FirebaseFirestore.instance.collection('Users').doc(currentUserId).set({
                  'name': uName,
                  'phone': uPhone,
                  'address_fields': {
                    'name': uName,
                    'phone': uPhone,
                    'street': uStreet,
                    'city': uCity,
                    'pincode': uPincode,
                  },
                  'address': "$uStreet, $uCity",
                  'pincode': uPincode,
                }, SetOptions(merge: true));

                if (!context.mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("🎉 नाम और पता सफलतापूर्वक सुरक्षित कर दिया गया है!"), backgroundColor: Colors.green),
                );
              },
              child: const Text("सुरक्षित करें", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  // 🗑️ पता डिलीट करने का ओरिजिनल फंक्शन
  void _deleteAddress(String currentUserId) async {
    await FirebaseFirestore.instance.collection('Users').doc(currentUserId).update({
      'address_fields': FieldValue.delete(),
      'address': FieldValue.delete(),
      'pincode': FieldValue.delete(),
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("📍 पता डिलीट कर दिया गया है!"), backgroundColor: Colors.red),
    );
  }

  // 🔑 कमर्शियल लुक मेन्यू लिस्ट टाइल का कस्टमाइज्ड विजेट
  Widget _buildMenuCard({
    required String title,
    required String subtitle,
    required IconData leadingIcon,
    required Color iconColor,
    required VoidCallback onTap,
    Color? trailingColor,
  }) {
    return Card(
      color: Colors.white,
      elevation: 0.5,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: Colors.grey.shade100)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: iconColor.withOpacity(0.1), shape: BoxShape.circle),
          child: Icon(leadingIcon, color: iconColor, size: 22),
        ),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: iconColor == Colors.red ? Colors.red : Colors.black87)),
        subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
        trailing: Icon(Icons.arrow_forward_ios, size: 14, color: trailingColor ?? Colors.grey.shade400),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;
    String displayEmail = user?.email ?? "customer@babycare.com";
    String currentUserId = user?.uid ?? "";

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text("मेरा अकाउंट (Profile)", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: LinearGradient(colors: [Colors.pink, Colors.purple])),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        // 🌟 पूरे पेज को लाइव स्ट्रीम से बांध दिया ताकि डेटाबेस में नाम बदलते ही स्क्रीन तुरंत बदल जाए
        stream: FirebaseFirestore.instance.collection('Users').doc(currentUserId).snapshots(),
        builder: (context, snapshot) {
          String dbName = "न्यू बेबी केयर ग्राहक";
          String dbPhone = user?.phoneNumber ?? "";
          double walletBalance = 0.0;
          Map<String, dynamic> addressMap = {};
          bool hasAddressData = false;

          if (snapshot.hasData && snapshot.data!.exists) {
            var data = snapshot.data!.data() as Map<String, dynamic>?;
            if (data != null) {
              dbName = data['name'] ?? dbName;
              dbPhone = data['phone'] ?? dbPhone;
              // 💳 100 लिस्ट अपग्रेड: लाइव वॉलेट बैलेंस निकालना (Point 41)
              walletBalance = double.tryParse(data['walletBalance']?.toString() ?? '0.0') ?? 0.0;

              if (data['address_fields'] != null) {
                addressMap = Map<String, dynamic>.from(data['address_fields']);
                hasAddressData = true;
              } else if (data['address'] != null) {
                addressMap = {
                  'street': data['address'] ?? "",
                  'pincode': data['pincode'] ?? "",
                };
                hasAddressData = true;
              }
            }
          }

          if (dbPhone.startsWith("+91")) {
            dbPhone = dbPhone.replaceAll("+91", "").trim();
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // 👤 प्रीमियम यूजर कार्ड हेडर (Flipkart VIP लुक)
                Container(
                  padding: const EdgeInsets.all(18),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Colors.pink, Colors.purple]),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.pink.withOpacity(0.15), blurRadius: 8, offset: const Offset(0, 4))],
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: Colors.white.withOpacity(0.25),
                        child: const Icon(Icons.person, color: Colors.white, size: 35),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(dbName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                            const SizedBox(height: 4),
                            Text(
                              dbPhone.isNotEmpty ? "📱 +91 $dbPhone" : displayEmail,
                              style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.85), fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 💳 100 की लिस्ट महा अपग्रेड: अमेज़न पे स्टाइल "डिजिटल वॉलेट" कार्ड (Point 41)
                Card(
                  color: Colors.white,
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: Colors.grey.shade100)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(color: Colors.amber.shade50, shape: BoxShape.circle),
                              child: const Icon(Icons.account_balance_wallet, color: Colors.orange, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text("न्यू बेबी केयर वॉलेट Balance", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87)),
                                const SizedBox(height: 2),
                                Text("रिफंड और कैशबैक के लिए सुरक्षित तिजोरी", style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
                              ],
                            ),
                          ],
                        ),
                        Text(
                          "₹${walletBalance.toStringAsFixed(1)}", 
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // 📍 लाइव एड्रेस ट्रैकर (100% सटीक और फिक्स्ड खंड-बाय-खंड लुक)
                Card(
                  color: Colors.white,
                  elevation: 0.5,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: Colors.grey.shade200)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.home_work, color: Colors.pink, size: 22),
                                SizedBox(width: 8),
                                Text("सुरक्षित डिलीवरी पता", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87)),
                              ],
                            ),
                            if (hasAddressData)
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.red, size: 22),
                                onPressed: () { _deleteAddress(currentUserId); }, // 🌟 फिक्स: क्लोजिंग ब्रैकेट सिंक लॉक्ड
                              ),
                          ],
                        ),
                        const Divider(),
                        const SizedBox(height: 4),
                        
                        hasAddressData
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (addressMap['name'] != null && addressMap['name'].toString().isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 5),
                                      child: Text("👤 नाम: ${addressMap['name']}", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
                                    ),
                                  if (addressMap['phone'] != null && addressMap['phone'].toString().isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 5),
                                      child: Text("📱 मोबाइल: +91 ${addressMap['phone']}", style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.black87)),
                                    ),
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 5),
                                    child: Text("🏠 गली / मोहल्ला: ${addressMap['street']}", style: const TextStyle(fontSize: 13, color: Colors.black54, height: 1.2)),
                                  ),
                                  if (addressMap['city'] != null && addressMap['city'].toString().isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 5),
                                      child: Text("📍 शहर: ${addressMap['city']}", style: const TextStyle(fontSize: 13, color: Colors.black54)),
                                    ),
                                  Text("📮 पिनकोड: ${addressMap['pincode']}", style: TextStyle(fontSize: 13, color: Colors.pink.shade700, fontWeight: FontWeight.bold)),
                                ],
                              )
                            : const Text("आपने अभी तक कोई डिलीवरी पता सेव नहीं किया है।", style: TextStyle(fontSize: 13, color: Colors.grey, fontStyle: FontStyle.italic)),
                        
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.pink, width: 1.5),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: Icon(hasAddressData ? Icons.edit : Icons.add, size: 16, color: Colors.pink),
                            label: Text(hasAddressData ? "पता बदलें / एडिट करें" : "📍 नया डिलीवरी पता जोड़ें", style: const TextStyle(color: Colors.pink, fontSize: 14, fontWeight: FontWeight.bold)),
                            onPressed: () => _showAddressDialog(context, currentUserId, addressMap, dbName),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 15),

                // 📦 मेरे ऑर्डर्स बटन
                _buildMenuCard(
                  title: "मेरे ऑर्डर्स (My Orders)",
                  subtitle: "अपने पुराने ऑर्डर्स की लाइव ट्रैकिंग स्थिति देखें",
                  leadingIcon: Icons.shopping_bag,
                  iconColor: Colors.pink,
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const MyOrdersScreen()));
                  },
                ),

                // 💬 व्हाट्सएप हेल्प और सपोर्ट बटन
                _buildMenuCard(
                  title: "Help & Support (WhatsApp)",
                  subtitle: "ऑर्डर बदलने या सहायता के लिए सीधे चैट करें",
                  leadingIcon: Icons.chat,
                  iconColor: Colors.green,
                  trailingColor: Colors.green,
                  onTap: () => _openWhatsAppSupport(context), 
                ),

                // 🚪 Logout बटन
                _buildMenuCard(
                  title: "लॉगआउट करें (Logout)",
                  subtitle: "एप्लीकेशन से सुरक्षित बाहर निकलें",
                  leadingIcon: Icons.logout,
                  iconColor: Colors.red,
                  trailingColor: Colors.red,
                  onTap: () async {
                    try {
                      await FirebaseAuth.instance.signOut();
                      if (!context.mounted) return;
                      
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (context) => const LoginScreen()),
                        (route) => false,
                      );
                      
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("सफलतापूर्वक लॉगआउट कर दिया गया है!"), backgroundColor: Colors.green),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("लॉगआउट में एरर आया: $e"), backgroundColor: Colors.red),
                      );
                    }
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}