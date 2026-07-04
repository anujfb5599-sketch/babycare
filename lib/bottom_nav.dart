import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'cart_screen.dart';
import 'profile_screen.dart';
import 'wishlist_screen.dart'; // 🌟 नया अपग्रेड: विशलिस्ट स्क्रीन को जोड़ा गया
import 'main.dart'; // ग्लोबल कार्ट लिस्ट और विशलिस्ट लिस्ट के लिए

class BottomNav extends StatefulWidget {
  const BottomNav({super.key});

  @override
  State<BottomNav> createState() => _BottomNavState();
}

class _BottomNavState extends State<BottomNav> {
  int currentIndex = 0;

  // 🛍️ 100 लिस्ट महा अपग्रेड: हर बार क्लिक करने पर ताज़ा डेटा लोड करने के लिए 4 स्क्रीन का सेट
  List<Widget> getScreens() {
    return [
      const HomeScreen(),
      const WishlistScreen(), // ❤️ नया टैब: पसंदीदा सामान की लाइव स्क्रीन
      const CartScreen(),
      const ProfileScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    // ऐप के लाइट/डार्क थीम का रंग ऑटो-डिटेक्ट करने के लिए
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: IndexedStack(
        index: currentIndex,
        children: getScreens(),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: isDarkMode ? Colors.black54 : Colors.grey.withOpacity(0.2),
              blurRadius: 10,
              spreadRadius: 2,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: currentIndex,
          onTap: (index) {
            setState(() {
              currentIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed, // 4 आइटम्स के लिए फिक्स्ड टाइप अनिवार्य है
          selectedItemColor: Colors.pink,
          unselectedItemColor: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
          backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 11),
          elevation: 0,
          items: [
            // 🏠 टैब 1: होम स्क्रीन
            const BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home, color: Colors.pink),
              label: "होम",
            ),

            // ❤️ टैब 2: विशलिस्ट स्क्रीन (लाइव चमचमाता काउंट बैज इंजन)
            BottomNavigationBarItem(
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.favorite_border),
                  if (globalWishlistItems.isNotEmpty) 
                    Positioned(
                      right: -6,
                      top: -6,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.pink,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white, width: 1),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          '${globalWishlistItems.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
              activeIcon: const Icon(Icons.favorite, color: Colors.pink),
              label: "विशलिस्ट",
            ),

            // 🛒 टैब 3: कार्ट स्क्रीन (लाइव ऑटो-काउंट बैज इंजन)
            BottomNavigationBarItem(
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.shopping_cart_outlined),
                  if (cartItems.isNotEmpty) 
                    Positioned(
                      right: -6,
                      top: -6,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white, width: 1),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          '${cartItems.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
              activeIcon: const Icon(Icons.shopping_cart, color: Colors.pink),
              label: "कार्ट",
            ),

            // 👤 टैब 4: प्रोफाइल स्क्रीन
            const BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person, color: Colors.pink),
              label: "प्रोफ़ाइल",
            ),
          ],
        ),
      ),
    );
  }
}