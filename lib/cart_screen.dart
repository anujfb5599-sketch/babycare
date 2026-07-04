import 'package:flutter/material.dart';
import 'main.dart'; 
import 'address_screen.dart'; 

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final TextEditingController _couponController = TextEditingController();
  String _appliedCoupon = "";
  double _couponDiscount = 0.0;
  String _couponError = "";
  String _couponSuccess = "";

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  // 🎟️ कूपन कोड चेक करने का जादुई फंक्शन (अपग्रेड विथ ₹149 लिमिट)
  void _applyCoupon(double currentTotalPrice) {
    String code = _couponController.text.trim().toUpperCase();
    setState(() {
      _couponError = "";
      _couponSuccess = "";
      
      if (code.isEmpty) {
        _couponError = "कृपया कूपन कोड दर्ज करें!";
        return;
      }

      if (code == "FIRST50") {
        if (currentTotalPrice >= 200) {
          _appliedCoupon = code;
          _couponDiscount = 50.0;
          _couponSuccess = "🎉 बधाई हो! FIRST50 से ₹50 की फ्लैट छूट मिली।";
        } else {
          _couponError = "यह कूपन न्यूनतम ₹200 के ऑर्डर पर लागू होता है!";
        }
      } else if (code == "FREEDELIVERY") {
        if (currentTotalPrice < 149.0) {
          _appliedCoupon = code;
          _couponDiscount = 30.0; 
          _couponSuccess = "🚚 सुपर! आपका डिलीवरी चार्ज बिल्कुल मुफ़्त कर दिया गया है।";
        } else {
          _couponError = "आपका ऑर्डर पहले से ही मुफ़्त डिलीवरी के योग्य है!";
        }
      } else {
        _couponError = "गलत कूपन कोड! कृपया सही कोड डालें।";
      }
    });
  }

  // 🧹 कूपन हटाने का फंक्शन
  void _removeCoupon() {
    setState(() {
      _couponController.clear();
      _appliedCoupon = "";
      _couponDiscount = 0.0;
      _couponError = "";
      _couponSuccess = "";
    });
  }

  @override
  Widget build(BuildContext context) {
    double totalPrice = 0;
    
    // बिल कैलकुलेशन लॉजिक (सुरक्षित और अचूक)
    for (var item in cartItems) {
      double price = double.tryParse(item['price'].toString().replaceAll('₹', '').trim()) ?? 0;
      int quantity = int.tryParse(item['quantity'].toString()) ?? 1;
      totalPrice += (price * quantity);
    }

    double deliveryCharge = 0.0;
    double processingCharge = 0.0;
    
    // 🔥 न्यू बेतिया स्टोर कमर्शियल नियम
    if (totalPrice > 0) {
      if (totalPrice < 149.0) {
        deliveryCharge = _appliedCoupon == "FREEDELIVERY" ? 0.0 : 30.0; 
        processingCharge = 5.0; 
      } else {
        deliveryCharge = 0.0;  
        processingCharge = 5.0; 
      }
    }

    double gstAmount = totalPrice * 0.18;
    double finalPrice = (totalPrice + deliveryCharge + processingCharge) - _couponDiscount;
    if (finalPrice < 0) finalPrice = 0;

    double remainingForFreeDelivery = 149.0 - totalPrice;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text("My Cart", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Colors.pink, Colors.purple]),
          ),
        ),
        elevation: 3,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: cartItems.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shopping_basket_outlined, size: 80, color: Colors.grey),
                  SizedBox(height: 15),
                  Text("आपका कार्ट खाली है! 🛒", style: TextStyle(fontSize: 18, color: Colors.grey, fontWeight: FontWeight.bold)),
                ],
              ),
            )
          : SafeArea(
              child: SingleChildScrollView( // 🌟 महा फिक्स: अब पूरी स्क्रीन आसानी से ऊपर-नीचे घसकेगी
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: [
                    // 🔥 ब्लिंकिट स्टाइल अलर्ट इंडिकेटर
                    if (totalPrice > 0 && remainingForFreeDelivery > 0 && _appliedCoupon != "FREEDELIVERY")
                      Container(
                        width: double.infinity,
                        color: Colors.amber.shade100,
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
                        child: Row(
                          children: [
                            const Icon(Icons.delivery_dining, color: Colors.amber, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                "₹${remainingForFreeDelivery.toStringAsFixed(0)} का सामान और जोड़ें और ₹30 डिलीवरी चार्ज बचाएं! 🎉",
                                style: TextStyle(color: Colors.amber.shade900, fontSize: 13, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // 🔥 मुफ़्त डिलीवरी का ग्रीन बैनर
                    if (totalPrice >= 149.0 || _appliedCoupon == "FREEDELIVERY")
                      Container(
                        width: double.infinity,
                        color: Colors.green.shade100,
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
                        child: const Row(
                          children: [
                            Icon(Icons.celebration, color: Colors.green, size: 20),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                "बधाई हो! आपको मिल रही है मुफ़्त डिलीवरी (FREE Delivery) 🚚",
                                style: TextStyle(color: Colors.green, fontSize: 13, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // 📦 कार्ट आइटम्स लिस्ट
                    ListView.builder(
                      shrinkWrap: true, // 🌟 फिक्स: स्क्रॉलव्यू के अंदर चलने के लिए जरूरी
                      physics: const NeverScrollableScrollPhysics(), // 🌟 फिक्स: डबल स्क्रॉलिंग रोकने के लिए
                      itemCount: cartItems.length,
                      itemBuilder: (context, index) {
                        final item = cartItems[index];
                        int qty = int.tryParse(item['quantity'].toString()) ?? 1;
                        double itemPrice = double.tryParse(item['price'].toString().replaceAll('₹', '').trim()) ?? 0;

                        return Card(
                          color: Colors.white,
                          margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
                          elevation: 2,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.network(
                                    item['image'] ?? "https://picsum.photos/200", 
                                    width: 65, 
                                    height: 65, 
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) => const Icon(Icons.image, size: 65, color: Colors.grey),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(item['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87)),
                                      const SizedBox(height: 5),
                                      Text(
                                        "₹${itemPrice.toStringAsFixed(0)} / पीस", 
                                        style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        "कुल: ₹${(itemPrice * qty).toStringAsFixed(0)}", 
                                        style: const TextStyle(color: Colors.pink, fontWeight: FontWeight.bold, fontSize: 14)
                                      ),
                                    ],
                                  ),
                                ),
                                
                                // ➕➖ मात्रा काउंटर
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.pink.shade50,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.remove, color: Colors.pink, size: 18),
                                        onPressed: () {
                                          setState(() {
                                            if (qty > 1) {
                                              item['quantity'] = qty - 1;
                                            } else {
                                              cartItems.removeAt(index);
                                              _removeCoupon(); 
                                            }
                                          });
                                        },
                                      ),
                                      Text("$qty", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.pink)),
                                      IconButton(
                                        icon: const Icon(Icons.add, color: Colors.pink, size: 18),
                                        onPressed: () {
                                          setState(() {
                                            item['quantity'] = qty + 1;
                                            _removeCoupon();
                                          });
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                    // 🎟️ कूपन कोड ऑफर बॉक्स
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("🎟️ कूपन कोड ऑफर (Apply Coupon)", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.purple)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 42,
                                  child: TextField(
                                    controller: _couponController,
                                    enabled: _appliedCoupon.isEmpty,
                                    decoration: InputDecoration(
                                      hintText: "जैसे: FIRST50 या FREEDELIVERY",
                                      hintStyle: const TextStyle(fontSize: 12),
                                      border: const OutlineInputBorder(borderRadius: BorderRadius.only(topLeft: Radius.circular(10), bottomLeft: Radius.circular(10))),
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                                      fillColor: _appliedCoupon.isNotEmpty ? Colors.grey.shade100 : Colors.white,
                                      filled: true,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(
                                height: 42,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _appliedCoupon.isNotEmpty ? Colors.red : Colors.purple,
                                    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.only(topRight: Radius.circular(10), bottomRight: Radius.circular(10))),
                                  ),
                                  onPressed: () {
                                    if (_appliedCoupon.isNotEmpty) {
                                      _removeCoupon();
                                    } else {
                                      _applyCoupon(totalPrice);
                                    }
                                  },
                                  child: Text(_appliedCoupon.isNotEmpty ? "हटाएं" : "लागू करें", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ],
                          ),
                          if (_couponError.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(_couponError, style: const TextStyle(color: Colors.red, fontSize: 11, fontWeight: FontWeight.w500)),
                            ),
                          if (_couponSuccess.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(_couponSuccess, style: const TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold)),
                            ),
                        ],
                      ),
                    ),

                    // 💳 जीएसटी और बिल समरी
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.only(topLeft: Radius.circular(25), topRight: Radius.circular(25)),
                        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), spreadRadius: 5, blurRadius: 10)],
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [const Text("सामान की कुल कीमत:", style: TextStyle(color: Colors.black54, fontWeight: FontWeight.w500)), Text("₹${totalPrice.toStringAsFixed(1)}", style: const TextStyle(fontWeight: FontWeight.w500, color: Colors.black87))],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [const Text("इसमें शामिल 18% GST टैक्स:", style: TextStyle(color: Colors.grey, fontSize: 12)), Text("₹${gstAmount.toStringAsFixed(1)}", style: const TextStyle(color: Colors.grey, fontSize: 12))],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text("डिलीवरी Charge (बेतिया LOCAL):", style: TextStyle(color: Colors.black54, fontWeight: FontWeight.w500)), 
                              Text(
                                deliveryCharge == 0.0 ? "FREE" : "₹${deliveryCharge.toStringAsFixed(1)}", 
                                style: TextStyle(color: deliveryCharge == 0.0 ? Colors.green : Colors.black87, fontWeight: FontWeight.bold)
                              )
                            ],
                          ),
                          if (processingCharge > 0) ...[
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [const Text("प्रोसेसिंग फीस (प्लेटफ़ॉर्म शुल्क):", style: TextStyle(color: Colors.black54, fontWeight: FontWeight.w500)), Text("₹${processingCharge.toStringAsFixed(1)}", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold))],
                        ),
                      ],
                      if (_couponDiscount > 0) ...[
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [const Text("🎟️ कूपन डिस्काउंट छूट:", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)), Text("- ₹${_couponDiscount.toStringAsFixed(1)}", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold))],
                        ),
                      ],
                      const Divider(height: 20, thickness: 1),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("कुल रकम (Total Bill):", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                          Text("₹${finalPrice.toStringAsFixed(1)}", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.pink)),
                        ],
                      ),
                      const SizedBox(height: 15),
                      
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.pink, 
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                            elevation: 3,
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => AddressScreen(finalPrice: finalPrice),
                              ),
                            ).then((value) {
                              if (value == true) {
                                setState(() {
                                  cartItems.clear(); 
                                });
                              } else {
                                setState(() {});
                              }
                            });
                          },
                          icon: const Icon(Icons.shopping_basket, color: Colors.white),
                          label: const Text("डिलीवरी का पता चुनें (Proceed to Checkout)", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
    );
  }
}