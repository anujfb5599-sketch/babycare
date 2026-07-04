import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'product_details.dart';
import 'main.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  String? _currentUid;

  @override
  void initState() {
    super.initState();
    _currentUid = FirebaseAuth.instance.currentUser?.uid;
  }

  @override
  Widget build(BuildContext context) {
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;

    if (_currentUid == null) {
      return const Scaffold(
        body: Center(
          child: Text("कृपया पसंदीदा सामान देखने के लिए लॉगिन करें!"),
        ),
      );
    }

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF121212) : Colors.grey.shade50,
      appBar: AppBar(
        title: const Text("मेरी पसंदीदा सूची (Wishlist) ❤️", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Colors.pink, Colors.purple]),
          ),
        ),
        elevation: 2,
      ),
      body: StreamBuilder<QuerySnapshot>(
        // 🌟 सीधे फ़ायरबेस के अंदर ग्राहक की अपनी विशलिस्ट तिजोरी से डेटा खींचना
        stream: FirebaseFirestore.instance
            .collection('Users')
            .doc(_currentUid)
            .collection('my_wishlist')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.pink));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.favorite_border, size: 70, color: Colors.grey.shade400),
                  const SizedBox(height: 15),
                  Text(
                    "आपकी विशलिस्ट खाली है! 📑",
                    style: TextStyle(fontSize: 16, color: Colors.grey.shade600, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 5),
                  const Text("होम स्क्रीन पर प्रोडक्ट्स के दिल ❤️ आइकॉन पर क्लिक करके जोड़ें।", style: TextStyle(fontSize: 11, color: Colors.grey)),
                ],
              ),
            );
          }

          var wishlistProducts = snapshot.data!.docs.map((doc) {
            var data = doc.data() as Map<String, dynamic>;
            return {
              "id": doc.id,
              "name": data["name"] ?? "No Name",
              "price": data["price"]?.toString() ?? "0",
              "image": data["image"] ?? "https://picsum.photos/200",
            };
          }).toList();

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            physics: const BouncingScrollPhysics(),
            itemCount: wishlistProducts.length,
            itemBuilder: (context, index) {
              var product = wishlistProducts[index];

              return Card(
                color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                elevation: 2,
                child: ListTile(
                  contentPadding: const EdgeInsets.all(10),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      product["image"],
                      width: 60,
                      height: 60,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(Icons.image, size: 60),
                    ),
                  ),
                  title: Text(
                    product["name"],
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      "₹${product["price"]}",
                      style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 🛍️ सीधे यहीं से डिटेल्स देखने और कार्ट में जोड़ने का रास्ता
                      IconButton(
                        icon: const Icon(Icons.shopping_bag_outlined, color: Colors.pink),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ProductDetails(product: product, cartItems: cartItems),
                            ),
                          );
                        },
                      ),
                      // ❌ विशलिस्ट से तुरंत हटाने का बटन
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () async {
                          await FirebaseFirestore.instance
                              .collection('Users')
                              .doc(_currentUid)
                              .collection('my_wishlist')
                              .doc(product["id"])
                              .delete();
                        },
                      ),
                    ],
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