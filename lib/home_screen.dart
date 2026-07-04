import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async'; 
import 'package:speech_to_text/speech_to_text.dart' as stt; 
import 'cart_screen.dart';
import 'product_details.dart';
import 'main.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController(); 
  String _searchQuery = ""; 
  String _selectedCategory = "All"; 
  Timer? _countdownTimer;
  Duration _timeLeft = const Duration();
  bool _isSaleActive = false;
  String _saleTitle = "⚡ सीमित समय ऑफर (Flash Sale)";

  late stt.SpeechToText _speech;
  bool _isListening = false;

  // ❤️ क्लाउड सिंक इंजन: विशलिस्ट आइटम्स को ट्रैक करने के लिए आईडी लिस्ट
  List<String> _wishlistProductIds = [];

  final List<String> _categoriesList = ["All", "Diapers", "Toys", "Clothing", "Skincare", "General"];

  final List<Map<String, String>> _promoBanners = [
    {
      "title": "🍼 डायपर महासेल ऑफर!",
      "sub": "MamyPoko और Pampers पर फ्लैट 20% की छूट सीधे बेतिया में।",
      "colors": "pink-purple"
    },
    {
      "title": "🎉 विंटर बेबी क्लोथिंग कलेक्शन",
      "sub": "सर्दियों के नए फैंसी कपड़ों पर ₹100 की सीधी बचत।",
      "colors": "blue-indigo"
    },
    {
      "title": "🧸 खिलौनों की दुनिया",
      "sub": "सुरक्षित और नॉन-टॉक्सिक बेबी टॉयज पर खास डील्स उपलब्ध हैं।",
      "colors": "orange-red"
    }
  ];
  int _currentBannerIndex = 0;
  late PageController _pageController;
  Timer? _bannerAutoSliderTimer;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText(); 
    _startFlashSaleTimer();
    _fetchLiveWishlist(); // ❤️ विशलिस्ट लोड करने का लाइव इंजन शुरू
    
    _pageController = PageController(initialPage: 0);
    _bannerAutoSliderTimer = Timer.periodic(const Duration(seconds: 4), (Timer timer) {
      if (_currentBannerIndex < _promoBanners.length - 1) {
        _currentBannerIndex++;
      } else {
        _currentBannerIndex = 0;
      }
      if (_pageController.hasClients) {
        _pageController.animateToPage(
          _currentBannerIndex,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeIn,
        );
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _bannerAutoSliderTimer?.cancel();
    _pageController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // ❤️ 100 लिस्ट अपग्रेड: क्लाउड फायरस्टोर से पसंदीदा सामान का रीयल-टाइम डेटा लोड करना
  void _fetchLiveWishlist() {
    String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    FirebaseFirestore.instance
        .collection('Users')
        .doc(uid)
        .collection('my_wishlist')
        .snapshots()
        .listen((snapshot) {
      if (mounted) {
        setState(() {
          _wishlistProductIds = snapshot.docs.map((doc) => doc.id).toList();
          // ग्लोबल स्प्रिंग बार को भी अपडेट रखें ताकि बॉटम बार काउंट लाइव बदले
          globalWishlistItems = _wishlistProductIds;
        });
      }
    });
  }

  // ❤️ 100 लिस्ट अपग्रेड: अमेज़न स्टाइल विशलिस्ट टॉगल इंजन (0% डेटा लॉस)
  void _toggleWishlistInFirestore(Map<String, dynamic> prod) async {
    String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("कृपया पहले अकाउंट लॉगिन करें!"), backgroundColor: Colors.orange),
      );
      return;
    }

    String pId = prod["id"].toString();
    var wishlistRef = FirebaseFirestore.instance.collection('Users').doc(uid).collection('my_wishlist').doc(pId);

    if (_wishlistProductIds.contains(pId)) {
      await wishlistRef.delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❤️ पसंदीदा सूची (Wishlist) से हटाया गया"), duration: Duration(seconds: 1)),
      );
    } else {
      await wishlistRef.set({
        'id': pId,
        'name': prod["name"],
        'price': prod["price"],
        'image': prod["image"],
        'addedAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("💖 पसंदीदा सूची में सुरक्षित जोड़ दिया गया!"), backgroundColor: Colors.pink, duration: Duration(seconds: 1)),
      );
    }
  }

  // 🎙️ अनुज भाई का ओरिजिनल वॉयस सर्च इंजन (100% सुरक्षित)
  void _listenVoice() async {
    if (!_isListening) {
      bool available = await _speech.initialize(
        onStatus: (val) {
          if (val == 'done' || val == 'notListening') {
            setState(() => _isListening = false);
          }
        },
        onError: (val) => setState(() => _isListening = false),
      );
      
      if (available) {
        setState(() => _isListening = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("🎙️ बोलिए अनुज भाई, मैं सुन रही हूँ..."), 
            backgroundColor: Colors.pink, 
            duration: Duration(seconds: 2)
          ),
        );
        _speech.listen(
          onResult: (val) {
            setState(() {
              _searchController.text = val.recognizedWords; 
              _searchQuery = val.recognizedWords.toLowerCase(); 
            });
          },
        );
      }
    } else {
      setState(() => _isListening = false);
      _speech.stop();
    }
  }

  void _startFlashSaleTimer() {
    FirebaseFirestore.instance
        .collection('flash_sale')
        .doc('current_sale')
        .snapshots()
        .listen((snapshot) {
      if (snapshot.exists && snapshot.data() != null) {
        var data = snapshot.data()!;
        bool active = data['isActive'] ?? false;
        Timestamp? endTimeStamp = data['endTime'];
        String title = data['title'] ?? "⚡ आज की फ्लैश सेल";

        if (active && endTimeStamp != null) {
          DateTime endTime = endTimeStamp.toDate();
          _countdownTimer?.cancel();

          _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
            final now = DateTime.now();
            final difference = endTime.difference(now);

            if (difference.isNegative) {
              timer.cancel();
              setState(() { _isSaleActive = false; });
            } else {
              setState(() {
                _timeLeft = difference;
                _isSaleActive = true;
                _saleTitle = title;
              });
            }
          });
        } else {
          setState(() => _isSaleActive = false);
        }
      } else {
        setState(() => _isSaleActive = false);
      }
    });
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return "${twoDigits(duration.inHours)}:$twoDigitMinutes:$twoDigitSeconds";
  }

  // ✨ 100 लिस्ट अपग्रेड: फ्लिपकार्ट-ब्लिंकिट स्टाइल शिमर स्केलेटन लोडिंग ढांचा विजेट
  Widget _buildShimmerSkeleton() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 4,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 14, childAspectRatio: 0.62),
      itemBuilder: (context, index) {
        return Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Container(decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10)))),
              const SizedBox(height: 10),
              Container(width: 100, height: 12, color: Colors.grey.shade100),
              const SizedBox(height: 6),
              Container(width: 60, height: 14, color: Colors.grey.shade100),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDynamicPromoSlider() {
    return Container(
      height: 140,
      margin: const EdgeInsets.only(bottom: 15),
      child: PageView.builder(
        controller: _pageController,
        itemCount: _promoBanners.length,
        onPageChanged: (index) {
          setState(() { _currentBannerIndex = index; });
        },
        itemBuilder: (context, index) {
          var banner = _promoBanners[index];
          LinearGradient gradientColor = const LinearGradient(colors: [Colors.pink, Colors.purple]);
          
          if (banner["colors"] == "blue-indigo") {
            gradientColor = LinearGradient(colors: [Colors.blue.shade700, Colors.indigo.shade900]);
          } else if (banner["colors"] == "orange-red") {
            gradientColor = LinearGradient(colors: [Colors.orange.shade700, Colors.red.shade900]);
          }

          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: gradientColor,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 6, offset: const Offset(0, 3))],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(banner["title"]!, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 5),
                      Text(banner["sub"]!, style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w400)),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                        child: const Text("SHOP NOW", style: TextStyle(color: Colors.black87, fontSize: 10, fontWeight: FontWeight.bold)),
                      )
                    ],
                  ),
                ),
                const Icon(Icons.celebration, color: Colors.white30, size: 70),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFlashSaleWidget() {
    if (!_isSaleActive) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Colors.red.shade800, Colors.orange.shade600]),
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.bolt, color: Colors.yellow, size: 22),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        _saleTitle,
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                child: Row(
                  children: [
                    const Icon(Icons.access_time_filled, color: Colors.red, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      _formatDuration(_timeLeft),
                      style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 185,
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('products').where('isFlashSale', isEqualTo: true).snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text("सेल लोड हो रही है...", style: TextStyle(color: Colors.white70)));
                }

                var saleProducts = snapshot.data!.docs.map((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  return {
                    "id": data["id"] ?? doc.id,
                    "name": data["name"] ?? "No Name",
                    "mrp": data["mrp"]?.toString() ?? data["price"]?.toString() ?? "0", 
                    "price": data["price"]?.toString() ?? "0",
                    "image": data["image"] ?? "https://picsum.photos/200",
                    "stock": int.tryParse(data["stock"]?.toString() ?? "0") ?? 0,
                    "category": data["category"] ?? "General",
                  };
                }).toList();

                return ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: saleProducts.length,
                  itemBuilder: (context, index) {
                    var product = saleProducts[index];
                    double mrpNum = double.tryParse(product["mrp"]) ?? 0.0;
                    double priceNum = double.tryParse(product["price"]) ?? 0.0;
                    int discount = mrpNum > priceNum ? (((mrpNum - priceNum) / mrpNum) * 100).round() : 0;
                    bool isWishlisted = _wishlistProductIds.contains(product["id"]);

                    return GestureDetector(
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(builder: (context) => ProductDetails(product: product, cartItems: cartItems))).then((value) => setState(() {}));
                      },
                      child: Container(
                        width: 130,
                        margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(
                          color: Colors.white, 
                          borderRadius: BorderRadius.circular(15),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 2))]
                        ),
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          children: [
                            Expanded(
                              child: Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: Image.network(product["image"], fit: BoxFit.cover, width: double.infinity, height: double.infinity),
                                  ),
                                  if (discount > 0)
                                    Positioned(
                                      top: 0, left: 0,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                        decoration: const BoxDecoration(
                                          gradient: LinearGradient(colors: [Colors.red, Colors.pink]),
                                          borderRadius: BorderRadius.only(topLeft: Radius.circular(10), bottomRight: Radius.circular(10)),
                                        ),
                                        child: Text("$discount% OFF", style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                                      ),
                                    ),
                                  Positioned(
                                    top: 0, right: 0,
                                    child: GestureDetector(
                                      onTap: () => _toggleWishlistInFirestore(product),
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(color: Colors.white.withOpacity(0.8), shape: BoxShape.circle),
                                        child: Icon(isWishlisted ? Icons.favorite : Icons.favorite_border, color: Colors.red, size: 16),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(product["name"], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text("₹${product["price"]}", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 13)),
                                const SizedBox(width: 5),
                                Text("₹${product["mrp"]}", style: const TextStyle(color: Colors.grey, decoration: TextDecoration.lineThrough, fontSize: 10)),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.child_care, color: Colors.white, size: 26),
            SizedBox(width: 8),
            Text("Baby Care Bettiah", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
          ],
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Colors.pink, Colors.purple]),
          ),
        ),
        elevation: 4,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart_outlined, size: 26, color: Colors.white),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const CartScreen()),
                  ).then((value) { setState(() {}); });
                },
              ),
              if (cartItems.isNotEmpty)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: Colors.yellow, shape: BoxShape.circle),
                    child: Text(
                      cartItems.length.toString(), 
                      style: const TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold)
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(12),
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              boxShadow: [BoxShadow(color: Colors.pink.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (value) { setState(() { _searchQuery = value.toLowerCase(); }); },
              decoration: InputDecoration(
                hintText: "खोजें खिलौने, डायपर और बेबी केयर सामान...", 
                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                prefixIcon: const Icon(Icons.search, color: Colors.pink), 
                suffixIcon: IconButton(
                  icon: Icon(
                    _isListening ? Icons.mic : Icons.mic_none, 
                    color: _isListening ? Colors.red : Colors.pink,
                    size: 26,
                  ),
                  onPressed: _listenVoice,
                ),
                fillColor: Colors.white,
                filled: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 15),
          
          // 🏷️ श्रेणियों का क्षैतिज स्क्रॉल सेलेक्ट बार (Horizontal Select Bar)
          SizedBox(
            height: 45,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _categoriesList.length,
              itemBuilder: (context, index) {
                String catName = _categoriesList[index];
                bool isSelected = _selectedCategory == catName;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(catName, style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? Colors.white : Colors.black87)),
                    selected: isSelected,
                    selectedColor: Colors.pink,
                    backgroundColor: Colors.white,
                    elevation: isSelected ? 3 : 1,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    onSelected: (bool selected) {
                      setState(() { _selectedCategory = catName; });
                    },
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 15),

          _buildDynamicPromoSlider(),

          _buildFlashSaleWidget(),
          
          // 🔥 अमेज़न-ब्लिंकिट लुक अपग्रेड बैनर: ₹149 से ऊपर के आर्डर पर मुफ़्त डिलीवरी
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Colors.blue.shade800, Colors.purple.shade600]),
              borderRadius: BorderRadius.circular(15),
              boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.2), blurRadius: 6, offset: const Offset(0, 3))],
            ),
            child: const Row(
              children: [
                Icon(Icons.local_shipping, color: Colors.white, size: 32),
                SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("बेतिया स्पेशल डिलीवरी! 🎉", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      SizedBox(height: 2),
                      Text("₹149 से ऊपर के आर्डर पर मुफ़्त होम डिलीवरी का आनंद लें।", style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                )
              ],
            ),
          ),
          const SizedBox(height: 25),

          const Text("🔥 Popular Products", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
          const SizedBox(height: 15),
          
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('products').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                // 🌟 प्रीमियम अपग्रेड: सादे चक्र की जगह एनिमेटेड शिमर ढांचा
                return _buildShimmerSkeleton();
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text("दुकान में अभी कोई सामान नहीं है! 🏪", style: TextStyle(fontSize: 16, color: Colors.grey)));
              }

              var allProducts = snapshot.data!.docs.map((doc) {
                var data = doc.data() as Map<String, dynamic>;
                return {
                  "id": data["id"] ?? doc.id,
                  "name": data["name"] ?? "No Name",
                  "mrp": data["mrp"]?.toString() ?? data["price"]?.toString() ?? "0", 
                  "price": data["price"]?.toString() ?? "0",
                  "image": data["image"] ?? "https://picsum.photos/200",
                  "stock": int.tryParse(data["stock"]?.toString() ?? "0") ?? 0,
                  "category": data["category"] ?? "General",
                };
              }).toList();

              var filteredProducts = allProducts.where((product) {
                bool matchesSearch = product["name"].toString().toLowerCase().contains(_searchQuery);
                bool matchesCategory = _selectedCategory == "All" || product["category"] == _selectedCategory;
                return matchesSearch && matchesCategory;
              }).toList();

              if (filteredProducts.isEmpty) {
                return const Center(child: Padding(
                  padding: EdgeInsets.only(top: 30),
                  child: Text("खोजे गए नाम का कोई सामान नहीं मिला! 📭", style: TextStyle(color: Colors.grey)),
                ));
              }

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(), 
                itemCount: filteredProducts.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2, 
                  crossAxisSpacing: 12, 
                  mainAxisSpacing: 14, 
                  childAspectRatio: 0.61 
                ),
                itemBuilder: (context, index) {
                  var currentProduct = filteredProducts[index];
                  
                  double mrpNum = double.tryParse(currentProduct["mrp"]) ?? 0.0;
                  double priceNum = double.tryParse(currentProduct["price"]) ?? 0.0;
                  int discountPercent = mrpNum > priceNum ? (((mrpNum - priceNum) / mrpNum) * 100).round() : 0;

                  int cartIndex = cartItems.indexWhere((item) => item["name"] == currentProduct["name"]);
                  int currentQuantity = cartIndex >= 0 ? cartItems[cartIndex]["quantity"] : 0;
                  bool isWishlisted = _wishlistProductIds.contains(currentProduct["id"].toString());

                  return GestureDetector(
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => ProductDetails(product: currentProduct, cartItems: cartItems))).then((value) { setState(() {}); });
                    },
                    child: Card(
                      color: Colors.white,
                      margin: EdgeInsets.zero,
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: Container(
                                      color: Colors.grey.shade50,
                                      width: double.infinity,
                                      height: double.infinity,
                                      child: Image.network(
                                        currentProduct["image"], 
                                        fit: BoxFit.contain, 
                                        errorBuilder: (context, error, stackTrace) => const Icon(Icons.image, size: 50, color: Colors.grey),
                                      ),
                                    ),
                                  ),
                                  if (discountPercent > 0)
                                    Positioned(
                                      top: 0, left: 0,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                        decoration: const BoxDecoration(
                                          gradient: LinearGradient(colors: [Colors.pink, Colors.purple]),
                                          borderRadius: BorderRadius.only(topLeft: Radius.circular(10), bottomRight: Radius.circular(10)),
                                        ),
                                        child: Text("$discountPercent% OFF", style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                                      ),
                                    ),
                                  Positioned(
                                    top: 4, right: 4,
                                    child: GestureDetector(
                                      onTap: () => _toggleWishlistInFirestore(currentProduct),
                                      child: Container(
                                        padding: const EdgeInsets.all(5),
                                        decoration: const BoxDecoration(
                                          color: Colors.white, 
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          isWishlisted ? Icons.favorite : Icons.favorite_border, 
                                          color: Colors.red, 
                                          size: 18
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(currentProduct["name"], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87), maxLines: 1, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 4),
                            
                            Row(
                              children: [
                                Text("₹${priceNum.toStringAsFixed(0)}", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 14)),
                                const SizedBox(width: 5),
                                if (discountPercent > 0) ...[
                                  Text(
                                    "₹${mrpNum.toStringAsFixed(0)}",
                                    style: const TextStyle(color: Colors.grey, decoration: TextDecoration.lineThrough, fontSize: 11),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              currentProduct["stock"] <= 0 ? "❌ Out of Stock" : "📦 स्टॉक: ${currentProduct["stock"]} पीस", 
                              style: TextStyle(fontSize: 11, color: currentProduct["stock"] <= 0 ? Colors.red : Colors.blueGrey, fontWeight: FontWeight.w500)
                            ),
                            const SizedBox(height: 8),
                            
                            currentQuantity == 0
                                ? SizedBox(
                                    width: double.infinity,
                                    height: 34,
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.pink, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                                      onPressed: currentProduct["stock"] <= 0 ? null : () {
                                        setState(() {
                                          cartItems.add({
                                            "name": currentProduct["name"],
                                            "price": currentProduct["price"],
                                            "image": currentProduct["image"], 
                                            "quantity": 1
                                          });
                                        });
                                      },
                                      child: Text(currentProduct["stock"] <= 0 ? "स्टॉक नहीं है" : "जोड़ें (Add)", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                                    ),
                                  )
                                : Container(
                                    width: double.infinity,
                                    height: 34,
                                    decoration: BoxDecoration(color: Colors.pink, borderRadius: BorderRadius.circular(10)),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        IconButton(
                                          padding: EdgeInsets.zero,
                                          icon: const Icon(Icons.remove, color: Colors.white, size: 16),
                                          onPressed: () {
                                            setState(() {
                                              if (cartItems[cartIndex]["quantity"] > 1) {
                                                cartItems[cartIndex]["quantity"]--;
                                              } else {
                                                cartItems.removeAt(cartIndex);
                                              }
                                            });
                                          },
                                        ),
                                        Text("$currentQuantity", style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                                        IconButton(
                                          padding: EdgeInsets.zero,
                                          icon: const Icon(Icons.add, color: Colors.white, size: 16),
                                          onPressed: () {
                                            setState(() { cartItems[cartIndex]["quantity"]++; });
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}