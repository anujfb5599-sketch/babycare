import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ManageProductsScreen extends StatefulWidget {
  const ManageProductsScreen({super.key});

  @override
  State<ManageProductsScreen> createState() => _ManageProductsScreenState();
}

class _ManageProductsScreenState extends State<ManageProductsScreen> {
  // 🌟 100 लिस्ट अपग्रेड: एडमिन के लिए प्रोडक्ट्स खोजने का लाइव सर्च वेरिएबल
  String _adminSearchQuery = "";
  final TextEditingController _adminSearchController = TextEditingController();

  @override
  void dispose() {
    _adminSearchController.dispose();
    super.dispose();
  }
  
  // ⚡ नया: ऐप के अंदर से ही दाम और स्टॉक तुरंत बदलने का जादुई डायलॉग बॉक्स (Blinkit Style)
  void _showEditDialog(BuildContext context, String docId, String productName, String currentPrice, String currentMrp, String currentStock) {
    final TextEditingController priceController = TextEditingController(text: currentPrice);
    final TextEditingController mrpController = TextEditingController(text: currentMrp);
    final TextEditingController stockController = TextEditingController(text: currentStock);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Text("📝 एडिट करें: $productName", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.pink, fontSize: 16)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: priceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "नया दाम (Selling Price)", prefixText: "₹ ", border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: mrpController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "नया MRP", prefixText: "₹ ", border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: stockController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "नया स्टॉक (Pcs)", border: OutlineInputBorder()),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("रद्द करें", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.pink, foregroundColor: Colors.white),
            onPressed: () async {
              String newPrice = priceController.text.trim();
              String newMrp = mrpController.text.trim();
              String newStock = stockController.text.trim();

              if (newPrice.isEmpty || newMrp.isEmpty || newStock.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("कृपया सभी फील्ड्स भरें!"), backgroundColor: Colors.orange),
                );
                return;
              }

              Navigator.pop(context);
              try {
                // 🔥 डेटाबेस में लाइव अपडेट का प्रहार
                await FirebaseFirestore.instance.collection('products').doc(docId).update({
                  'price': double.tryParse(newPrice) ?? 0.0,
                  'mrp': double.tryParse(newMrp) ?? 0.0,
                  'stock': int.tryParse(newStock) ?? 0,
                });

                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("🎉 '$productName' का डेटा अपडेट हो गया है!"), backgroundColor: Colors.green),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("अपडेट फेल: $e"), backgroundColor: Colors.red),
                );
              }
            },
            child: const Text("सुरक्षित करें", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // 🗑️ फायरबेस से Produkt को हमेशा के लिए डिलीट करने का फंक्शन
  void _deleteProduct(BuildContext context, String docId, String productName) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("🗑️ प्रोडक्ट हटाएं?"),
        content: Text("क्या आप सच में '$productName' को स्टोर से हटाना चाहते हैं?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("नहीं"),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await FirebaseFirestore.instance.collection('products').doc(docId).delete();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("'$productName' सफलतापूर्वक हटा दिया गया है!"), backgroundColor: Colors.green),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("हटाने में एरर आया: $e"), backgroundColor: Colors.red),
                );
              }
            },
            child: const Text("हाँ, हटाएं", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text("🛍️ स्टोर का सामान मैनेज करें", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.pink,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          // 🔍 100 लिस्ट अपग्रेड: अमेज़न स्टाइल एडमिन क्विक सर्च बार
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.white,
            child: TextField(
              controller: _adminSearchController,
              onChanged: (value) {
                setState(() {
                  _adminSearchQuery = value.toLowerCase().trim();
                });
              },
              decoration: InputDecoration(
                hintText: "यहाँ नाम लिखकर सामान तुरंत खोजें...",
                prefixIcon: const Icon(Icons.search, color: Colors.pink),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
          
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('products').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Colors.pink));
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text("स्टोर में कोई प्रोडक्ट नहीं मिला! 🏪", style: TextStyle(fontSize: 16, color: Colors.grey)),
                  );
                }

                final products = snapshot.data!.docs;

                // सर्च क्वेरी के हिसाब से फिल्टर करना
                final filteredProducts = products.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final name = (data['name'] ?? '').toString().toLowerCase();
                  return name.contains(_adminSearchQuery);
                }).toList();

                if (filteredProducts.isEmpty) {
                  return const Center(child: Text("इस नाम का कोई सामान स्टोर में नहीं है!", style: TextStyle(color: Colors.grey)));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: filteredProducts.length,
                  itemBuilder: (context, index) {
                    final docId = filteredProducts[index].id;
                    final data = filteredProducts[index].data() as Map<String, dynamic>;
                    
                    final name = data['name'] ?? 'No Name';
                    final price = data['price']?.toString() ?? '0';
                    final mrp = data['mrp']?.toString() ?? price;
                    final image = data['image'] ?? 'https://picsum.photos/200';
                    final stock = data['stock']?.toString() ?? '0';
                    int stockNum = int.tryParse(stock) ?? 0;
                    
                    // ⚡ 100 लिस्ट अपग्रेड: फ्लैश सेल की लाइव स्थिति जानना
                    bool isFlashSale = data['isFlashSale'] ?? false;

                    // ⚠️ 100 लिस्ट अपग्रेड: लो स्टॉक होने पर कार्ड का बॉर्डर चेतावनी रंग में बदलेगा
                    bool isLowStock = stockNum <= 5;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15), 
                        side: BorderSide(
                          color: isLowStock ? Colors.red.shade300 : Colors.grey.shade200,
                          width: isLowStock ? 1.5 : 1,
                        ),
                      ),
                      elevation: 1,
                      color: isLowStock ? Colors.red.shade50 : Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                // 📸 प्रोडक्ट की फोटो
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.network(
                                    image,
                                    width: 65,
                                    height: 65,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) => const Icon(Icons.image, size: 65, color: Colors.grey),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                
                                // 📝 नाम और कीमतों का विवरण
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87), maxLines: 1, overflow: TextOverflow.ellipsis),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Text("₹$price", style: const TextStyle(fontSize: 14, color: Colors.green, fontWeight: FontWeight.bold)),
                                          const SizedBox(width: 8),
                                          Text("₹$mrp", style: const TextStyle(fontSize: 12, color: Colors.grey, decoration: TextDecoration.lineThrough)),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      // 📦 आउट ऑफ स्टॉक लाइव चेकर टैग
                                      stockNum <= 0
                                          ? const Text("Out of Stock ⚠️ तुरंत माल मंगाएं", style: TextStyle(fontSize: 12, color: Colors.red, fontWeight: FontWeight.bold))
                                          : Text("स्टॉक: $stock पीस ${isLowStock ? '(⚠️ लो-स्टॉक)' : ''}", style: TextStyle(fontSize: 12, color: isLowStock ? Colors.red.shade700 : Colors.blueGrey.shade600, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ),
                                
                                // 🛠️ एक्शन बटन्स: एडिट और डिलीट
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit_note, color: Colors.blue, size: 28),
                                      onPressed: () => _showEditDialog(context, docId, name, price, mrp, stock),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: Colors.red, size: 24),
                                      onPressed: () => _deleteProduct(context, docId, name),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            
                            const Divider(height: 15),
                            
                            // ⚡ 100 लिस्ट अपग्रेड: सीधे यहीं से किसी भी प्रोडक्ट को फ्लैश सेल में ऑन/ऑफ करने का स्विच (Point 54)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.bolt, color: Colors.amber, size: 18),
                                    const SizedBox(width: 5),
                                    Text(
                                      "होम स्क्रीन Flash Sale में दिखाएं?",
                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.grey.shade700),
                                    ),
                                  ],
                                ),
                                SizedBox(
                                  height: 24,
                                  child: Switch(
                                    activeColor: Colors.pink,
                                    value: isFlashSale,
                                    onChanged: (bool newValue) async {
                                      try {
                                        await FirebaseFirestore.instance.collection('products').doc(docId).update({
                                          'isFlashSale': newValue,
                                        });
                                      } catch (e) {
                                        debugPrint("Flash Sale Switch Error: $e");
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}