import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async'; // 🌟 नया: StreamSubscription का एरर हटाने के लिए यह पैकेज जोड़ा गया है
import 'cart_screen.dart';
import 'address_screen.dart'; // Direct 'Buy Now' रूट के लिए
import 'main.dart'; // ग्लोबल विशलिस्ट और कार्ट वेरिएबल्स के लिए

class ProductDetails extends StatefulWidget {
  final Map<String, dynamic> product; 
  final List<Map<String, dynamic>> cartItems; 

  const ProductDetails({
    super.key,
    required this.product,
    required this.cartItems,
  });

  @override
  State<ProductDetails> createState() => _ProductDetailsState();
}

class _ProductDetailsState extends State<ProductDetails> {
  int _currentImageIndex = 0; 
  bool _isProductWishlisted = false; // ❤️ लाइव विशलिस्ट स्थिति ट्रैक करने का वेरिएबल
  StreamSubscription<DocumentSnapshot>? _wishlistSubscription;

  // 🌟 नकली लाइव रिव्यूज डेटाबेस (Commercial Customer Trust Build-up)
  final List<Map<String, dynamic>> _mockReviews = [
    {"name": "राजीव रंजन (बेतिया)", "rating": 5, "comment": "बहुत ही बढ़िया क्वालिटी है भाई! बेतिया स्टोर से सिर्फ 35 मिनट में डिलीवरी मिल गई। 👌"},
    {"name": "अंजली गुप्ता", "rating": 4, "comment": "सामान एकदम असली और chemical-free है। मेरे बच्चे के लिए बेस्ट है।"},
  ];

  @override
  void initState() {
    super.initState();
    _checkLiveWishlistStatus(); // ❤️ डिटेल्स पेज खुलते ही क्लाउड से चेक करेगा कि यह फेवरेट है या नहीं
  }

  @override
  void dispose() {
    _wishlistSubscription?.cancel();
    super.dispose();
  }

  // ❤️ 100 लिस्ट महा अपग्रेड: फायरस्टोर से इस विशिष्ट प्रोडक्ट का विशलिस्ट कनेक्शन चेक करना
  void _checkLiveWishlistStatus() {
    String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    String pId = widget.product["id"].toString();

    _wishlistSubscription = FirebaseFirestore.instance
        .collection('Users')
        .doc(uid)
        .collection('my_wishlist')
        .doc(pId)
        .snapshots()
        .listen((docSnapshot) {
      if (mounted) {
        setState(() {
          _isProductWishlisted = docSnapshot.exists;
        });
      }
    });
  }

  // ❤️ 100 लिस्ट महा अपग्रेड: दिल आइकॉन दबाते ही सीधे फायरस्टोर की तिजोरी में सिंक करने का लॉजिक
  void _toggleProductWishlist() async {
    String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("📢 कृपया पहले अपना अकाउंट लॉगिन करें!"), backgroundColor: Colors.orange),
      );
      return;
    }

    String pId = widget.product["id"].toString();
    var wishlistDocRef = FirebaseFirestore.instance.collection('Users').doc(uid).collection('my_wishlist').doc(pId);

    if (_isProductWishlisted) {
      await wishlistDocRef.delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❤️ पसंदीदा सूची (Wishlist) से हटाया गया"), duration: Duration(seconds: 1)),
      );
    } else {
      List<dynamic> imgs = [];
      if (widget.product["images"] != null && (widget.product["images"] as List).isNotEmpty) {
        imgs = widget.product["images"];
      } else {
        imgs = [widget.product["image"] ?? "https://picsum.photos/200"];
      }

      await wishlistDocRef.set({
        'id': pId,
        'name': widget.product["name"],
        'price': widget.product["price"],
        'image': imgs[0],
        'addedAt': FieldValue.serverTimestamp(),
      });
      
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("💖 विशलिस्ट में सुरक्षित जोड़ दिया गया!"), backgroundColor: Colors.pink, duration: Duration(seconds: 1)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;

    double mrpNum = double.tryParse(widget.product["mrp"]?.toString() ?? "") ?? 
                    double.tryParse(widget.product["price"]?.toString() ?? "0") ?? 0.0;
    double priceNum = double.tryParse(widget.product["price"]?.toString() ?? "0") ?? 0.0;
    int discountPercent = mrpNum > priceNum ? (((mrpNum - priceNum) / mrpNum) * 100).round() : 0;

    int cartIndex = widget.cartItems.indexWhere((item) => item["name"] == widget.product["name"]);
    int currentQuantity = cartIndex >= 0 ? widget.cartItems[cartIndex]["quantity"] : 0;
    
    int totalStock = int.tryParse(widget.product["stock"]?.toString() ?? "0") ?? 0;

    List<dynamic> productImages = [];
    if (widget.product["images"] != null && (widget.product["images"] as List).isNotEmpty) {
      productImages = widget.product["images"];
    } else {
      productImages = [widget.product["image"] ?? "https://picsum.photos/200"];
    }

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF121212) : Colors.white,
      appBar: AppBar(
        title: Text(widget.product["name"] ?? "Product Details", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16)),
        backgroundColor: Colors.pink, 
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          // ❤️ महा अपग्रेड: अमेज़न स्टाइल विशलिस्ट बटन ऊपर कोने में फिट
          IconButton(
            icon: Icon(_isProductWishlisted ? Icons.favorite : Icons.favorite_border, color: _isProductWishlisted ? Colors.yellow : Colors.white, size: 24),
            onPressed: _toggleProductWishlist,
          ),
          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined, size: 24),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const CartScreen())).then((value) => setState(() {}));
            },
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 📸 अमेज़न स्टाइल बड़ा मल्टीपल इमेज फ्रेम विथ सॉफ्ट शैडो
            Container(
              height: 340, 
              width: double.infinity,
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 5))],
              ),
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  PageView.builder(
                    itemCount: productImages.length,
                    onPageChanged: (index) { setState(() { _currentImageIndex = index; }); },
                    itemBuilder: (context, index) {
                      return Container(
                        padding: const EdgeInsets.all(16),
                        child: Image.network(
                          productImages[index],
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) => const Icon(Icons.image, size: 100, color: Colors.grey),
                        ),
                      );
                    },
                  ),
                  // 🎯 डॉट इंडिकेटर की पोजीशन फोटो के ठीक ऊपर फिक्स की
                  Positioned(
                    bottom: 15,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        productImages.length,
                        (index) => AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: _currentImageIndex == index ? 16 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: _currentImageIndex == index ? Colors.pink : Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // बाकी के डिटेल्स का मुख्य पैडिंग绕 एरिया
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 🚚 टैग: 45-Min Fast Delivery टैग
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(8)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.flash_on, color: Colors.green.shade700, size: 16),
                        const SizedBox(width: 4),
                        Text("45 MIN EXPRESS DELIVERY (बेतिया LOCAL)", style: TextStyle(color: Colors.green.shade700, fontSize: 11, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 📝 )प्रोडक्ट का नाम
                  Text(widget.product["name"] ?? "", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : Colors.black87)),
                  const SizedBox(height: 8),
                  
                  // ⭐ स्टार रेटिंग समरी हेड
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(6)),
                        child: const Row(
                          children: [
                            Text("4.8", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                            SizedBox(width: 2),
                            Icon(Icons.star, color: Colors.white, size: 12),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text("24 रेटिंग्स एवं 2 रिव्यूज", style: TextStyle(fontSize: 12, color: Colors.blueGrey, fontWeight: FontWeight.w500)),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // 💵 कीमतें
                  Row(
                    children: [
                      Text("₹${priceNum.toStringAsFixed(0)}", style: const TextStyle(fontSize: 26, color: Colors.green, fontWeight: FontWeight.bold)),
                      const SizedBox(width: 10),
                      if (discountPercent > 0) ...[
                        Text("₹${mrpNum.toStringAsFixed(0)}", style: const TextStyle(fontSize: 16, color: Colors.grey, decoration: TextDecoration.lineThrough)),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(6)),
                          child: Text("$discountPercent% OFF", style: const TextStyle(fontSize: 12, color: Colors.red, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    totalStock <= 0 ? "❌ Out of Stock" : "📦 स्टॉक में उपलब्ध: $totalStock पीस", 
                    style: TextStyle(color: totalStock <= 0 ? Colors.red : Colors.blueGrey, fontSize: 12, fontWeight: FontWeight.w500)
                  ),
                  
                  const Divider(height: 35, thickness: 1),

                  // 📖 विवरण (Product Description)
                  const Text("Product Description", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.pink)),
                  const SizedBox(height: 6),
                  Text(
                    widget.product["description"] ?? "Best quality baby product for your child. Specially designed keeping baby's sensitive skin in mind. 100% safe and chemical-free.",
                    style: TextStyle(fontSize: 14, color: isDarkMode ? Colors.grey.shade400 : Colors.black54, height: 1.4),
                  ),
                  
                  const Divider(height: 35, thickness: 1),

                  // 🌟 ग्राहक रेटिंग एवं समीक्षा डिब्बा (Customer Ratings & Reviews)
                  const Text("💬 ग्राहक समीक्षा (Ratings & Reviews)", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.pink)),
                  const SizedBox(height: 12),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _mockReviews.length,
                    itemBuilder: (context, index) {
                      var rev = _mockReviews[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.grey.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: isDarkMode ? Colors.transparent : Colors.grey.shade100)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(rev["name"], style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: isDarkMode ? Colors.white : Colors.black87)),
                                Row(
                                  children: List.generate(5, (starIndex) => Icon(Icons.star, color: starIndex < rev["rating"] ? Colors.amber : Colors.grey, size: 13)),
                                )
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(rev["comment"], style: TextStyle(fontSize: 12, color: isDarkMode ? Colors.grey.shade400 : Colors.black54)),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 15),

                  // 🛡️ सुरक्षा और ट्रस्ट बॉक्स
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.grey.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: isDarkMode ? Colors.transparent : Colors.grey.shade200)),
                    child: const Row(
                      children: [
                        Icon(Icons.verified_user, color: Colors.pink, size: 24),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text("100% सुरक्षित और असली बेबी प्रोडक्ट। हमारे यहाँ पश्चिम चंपारण (बेतिया) में सभी सामानों की शुद्धता की पूरी गारंटी है।", style: TextStyle(fontSize: 11, color: Colors.black54)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 120), // एक्स्ट्रा स्क्रॉल स्पेस
                ],
              ),
            ),
          ],
        ),
      ),
      
      // 'Buy Now' और 'Add to Cart' का तैरता हुआ प्रीमियम फ्लिपकार्ट स्टाइल डबल बटन पट्टी
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(left: 16, right: 16, bottom: 18, top: 6), 
          child: Row(
            children: [
              // बटन 1: कार्ट में जोड़ें / प्लस-माइनस काउंटर
              Expanded(
                child: currentQuantity == 0
                    ? SizedBox(
                        height: 50,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.pink, side: const BorderSide(color: Colors.pink, width: 1.5),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: totalStock <= 0 ? null : () {
                            setState(() {
                              widget.cartItems.add({"name": widget.product["name"], "price": widget.product["price"], "image": productImages[0], "quantity": 1});
                            });
                          },
                          child: const Text("कार्ट में जोड़ें", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                        ),
                      )
                    : Container(
                        height: 50,
                        decoration: BoxDecoration(color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.pink.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.pink)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(icon: const Icon(Icons.remove, color: Colors.pink, size: 20), onPressed: () { setState(() { if (widget.cartItems[cartIndex]["quantity"] > 1) { widget.cartItems[cartIndex]["quantity"]--; } else { widget.cartItems.removeAt(cartIndex); } }); }),
                            Text("$currentQuantity", style: const TextStyle(color: Colors.pink, fontSize: 16, fontWeight: FontWeight.bold)),
                            IconButton(icon: const Icon(Icons.add, color: Colors.pink, size: 20), onPressed: () { setState(() { widget.cartItems[cartIndex]["quantity"]++; }); }),
                          ],
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              
              // बटन 2: फ्लिपकार्ट स्टाइल डायरेक्ट 'BUY NOW' सुपर फास्ट बटन
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.pink,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 3,
                    ),
                    onPressed: totalStock <= 0 ? null : () {
                      if (currentQuantity == 0) {
                        widget.cartItems.add({"name": widget.product["name"], "price": widget.product["price"], "image": productImages[0], "quantity": 1});
                      }
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => AddressScreen(finalPrice: priceNum)),
                      ).then((value) => setState(() {}));
                    },
                    child: Text(
                      totalStock <= 0 ? "स्टॉक नहीं है" : "अभी खरीदें (Buy Now)", 
                      style: const TextStyle(fontSize: 15, color: Colors.white, fontWeight: FontWeight.bold)
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}