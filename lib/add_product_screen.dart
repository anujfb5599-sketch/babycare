import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart'; 
import 'package:image_picker/image_picker.dart'; 
import 'dart:io'; 

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>(); 
  
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _mrpController = TextEditingController(); 
  final TextEditingController _priceController = TextEditingController(); 
  final TextEditingController _stockController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController(); 

  final List<String> _categoriesList = ["Diapers", "Toys", "Clothing", "Skincare", "General"];
  String _selectedCategory = "General"; 

  String _imageUrl1 = "";
  String _imageUrl2 = "";
  String _imageUrl3 = "";
  String _imageUrl4 = "";
  String _imageUrl5 = "";

  final ImagePicker _picker = ImagePicker(); 
  bool _isLoading = false;
  String _uploadStatusText = ""; 

  bool _isUploading1 = false;
  bool _isUploading2 = false;
  bool _isUploading3 = false;
  bool _isUploading4 = false;
  bool _isUploading5 = false;

  // 🖼️ 100% वर्किंग सर्वर इमेज अपलोड इंजन (बाइट्स स्ट्रीम अपग्रेड)
  Future<String> _uploadImageToFirebase(File imageFile, String fieldName) async {
    try {
      String safeFieldName = fieldName.replaceAll(" ", "_");
      String fileName = "products/${DateTime.now().millisecondsSinceEpoch}_$safeFieldName.jpg";
      
      // 🌟 फिक्स: रूट बकेट रिफरेंस को सुरक्षित तरीके से इनिशियलाइज़ किया
      FirebaseStorage storage = FirebaseStorage.instance;
      Reference storageRef = storage.ref().child(fileName);
      
      // 🌟 महा अपग्रेड फिक्स: फ़ाइल को बाइट्स में पढ़कर अपलोड करना (ताकि रूल्स या परमिशन ब्लॉक न हो)
      final bytes = await imageFile.readAsBytes();
      SettableMetadata metadata = SettableMetadata(contentType: 'image/jpeg');
      
      UploadTask uploadTask = storageRef.putData(bytes, metadata);
      
      TaskSnapshot snapshot = await uploadTask;
      String downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      debugPrint("❌ फायरबेस स्टोरेज अपलोड एरर: $e");
      return "";
    }
  }

  Future<void> _pickImage(int fieldIndex) async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library, color: Colors.pink),
                title: const Text("गैलरी से फोटो चुनें", style: TextStyle(fontWeight: FontWeight.bold)),
                onTap: () async {
                  Navigator.pop(context);
                  final XFile? image = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
                  if (image != null) {
                    _processAndUpload(File(image.path), fieldIndex);
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Colors.blue),
                title: const Text("कैमरा से लाइव फोटो खींचें", style: TextStyle(fontWeight: FontWeight.bold)),
                onTap: () async {
                  Navigator.pop(context);
                  final XFile? image = await _picker.pickImage(source: ImageSource.camera, imageQuality: 70);
                  if (image != null) {
                    _processAndUpload(File(image.path), fieldIndex);
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _processAndUpload(File file, int index) async {
    setState(() {
      if (index == 1) _isUploading1 = true;
      if (index == 2) _isUploading2 = true;
      if (index == 3) _isUploading3 = true;
      if (index == 4) _isUploading4 = true;
      if (index == 5) _isUploading5 = true;
      _uploadStatusText = "📸 फोटो $index अपलोड हो रही है...";
    });

    String liveUrl = await _uploadImageToFirebase(file, "Photo$index");
    
    setState(() {
      if (index == 1) _isUploading1 = false;
      if (index == 2) _isUploading2 = false;
      if (index == 3) _isUploading3 = false;
      if (index == 4) _isUploading4 = false;
      if (index == 5) _isUploading5 = false;
      _uploadStatusText = "";
    });

    if (liveUrl.isNotEmpty) {
      setState(() {
        if (index == 1) _imageUrl1 = liveUrl;
        if (index == 2) _imageUrl2 = liveUrl;
        if (index == 3) _imageUrl3 = liveUrl;
        if (index == 4) _imageUrl4 = liveUrl;
        if (index == 5) _imageUrl5 = liveUrl;
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("✓ फोटो $index सर्ver पर सुरक्षित सिंक हो गई! ☁️"), backgroundColor: Colors.green),
      );
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❌ फोटो अपलोड फेल हुई, इंटरनेट या फायरबेस रूल्स चेक करें।"), backgroundColor: Colors.red),
      );
    }
  }

  void _uploadProduct() async {
    if (!_formKey.currentState!.validate()) return;

    String name = _nameController.text.trim();
    String mrpStr = _mrpController.text.trim();
    String priceStr = _priceController.text.trim();
    String stockStr = _stockController.text.trim();
    String description = _descriptionController.text.trim();

    if (_imageUrl1.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("कृपया मुख्य फोटो 1 ज़रूर अपलोड करें! 🖼️"), backgroundColor: Colors.orange),
      );
      return;
    }

    double mrp = double.tryParse(mrpStr) ?? 0.0;
    double price = double.tryParse(priceStr) ?? 0.0;
    int stock = int.tryParse(stockStr) ?? 0;

    if (price > mrp) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("ऑफर प्राइस असली MRP से कम होना चाहिए! ⚠️"), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() { _isLoading = true; _uploadStatusText = "📦 उत्पाद डेटाबेस में दर्ज हो रहा है..."; });

    List<String> imageUrlsList = [];
    if (_imageUrl1.isNotEmpty) imageUrlsList.add(_imageUrl1);
    if (_imageUrl2.isNotEmpty) imageUrlsList.add(_imageUrl2);
    if (_imageUrl3.isNotEmpty) imageUrlsList.add(_imageUrl3);
    if (_imageUrl4.isNotEmpty) imageUrlsList.add(_imageUrl4);
    if (_imageUrl5.isNotEmpty) imageUrlsList.add(_imageUrl5);

    try {
      String productId = FirebaseFirestore.instance.collection('products').doc().id;

      await FirebaseFirestore.instance.collection('products').doc(productId).set({
        'id': productId,
        'name': name,
        'mrp': mrp,
        'price': price,
        'stock': stock,
        'category': _selectedCategory, 
        'description': description.isEmpty ? "Best quality baby product for your child. Specially designed keeping baby's sensitive skin in mind." : description, 
        'image': _imageUrl1, 
        'images': imageUrlsList, 
        'isFlashSale': false, 
        'sold': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("🎉 नया प्रोडक्ट बेतिया स्टोर पर लाइव हो गया!"), backgroundColor: Colors.green),
      );

      _nameController.clear();
      _mrpController.clear();
      _priceController.clear();
      _stockController.clear();
      _descriptionController.clear();
      
      setState(() {
        _imageUrl1 = ""; _imageUrl2 = ""; _imageUrl3 = ""; _imageUrl4 = ""; _imageUrl5 = "";
        _isLoading = false;
        _uploadStatusText = "";
      });
      Navigator.pop(context);

    } catch (e) {
      setState(() { _isLoading = false; _uploadStatusText = ""; });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("अपलोड फेल हुआ: $e"), backgroundColor: Colors.red),
      );
    }
  }

  Widget _buildImageField(String label, String imageUrl, int index, IconData icon, Color iconColor, bool isSpecificUploading) {
    return GestureDetector(
      onTap: (_isLoading || isSpecificUploading) ? null : () => _pickImage(index),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: imageUrl.isNotEmpty ? Colors.pink.shade300 : Colors.grey.shade300, width: imageUrl.isNotEmpty ? 1.5 : 1),
        ),
        child: Row(
          children: [
            isSpecificUploading 
                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.pink))
                : Icon(icon, color: imageUrl.isNotEmpty ? Colors.pink : iconColor, size: 24),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: imageUrl.isNotEmpty ? Colors.pink : Colors.black87)),
                  const SizedBox(height: 2),
                  Text(
                    isSpecificUploading 
                        ? "क्लाउड पर सिंक हो रहा है..." 
                        : (imageUrl.isNotEmpty ? "✓ इमेज क्लाउड पर अपलोड है" : "क्लिक करके कैमरा या गैलरी खोलें"),
                    style: TextStyle(fontSize: 11, color: imageUrl.isNotEmpty ? Colors.green : (isSpecificUploading ? Colors.orange : Colors.grey)),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (imageUrl.isNotEmpty && !isSpecificUploading)
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(imageUrl, width: 45, height: 45, fit: BoxFit.cover),
              )
            else 
              Icon(Icons.add_photo_alternate_outlined, color: Colors.grey.shade400, size: 26),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("📦 नया प्रोडक्ट जोड़ें", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)), 
        backgroundColor: Colors.pink,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("📝 Produkt की जानकारी भरें", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 15),
                  
                  TextFormField(
                    controller: _nameController,
                    validator: (val) => val!.isEmpty ? "कृपया प्रोडक्ट का नाम लिखें" : null,
                    decoration: InputDecoration(labelText: "प्रोडक्ट का नाम", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: const Icon(Icons.shopping_bag, color: Colors.pink)),
                  ),
                  const SizedBox(height: 15),

                  InputDecorator(
                    decoration: InputDecoration(labelText: "प्रोडक्ट की कैटेगरी चुनें", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: const Icon(Icons.category, color: Colors.pink)),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedCategory,
                        isExpanded: true,
                        dropdownColor: Colors.white,
                        items: _categoriesList.map((String category) {
                          return DropdownMenuItem<String>(
                            value: category,
                            child: Text(category, style: const TextStyle(fontWeight: FontWeight.w500)),
                          );
                        }).toList(),
                        onChanged: (String? newValue) {
                          if (newValue != null) {
                            setState(() { _selectedCategory = newValue; });
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                  
                  TextFormField(
                    controller: _mrpController,
                    keyboardType: TextInputType.number,
                    validator: (val) => val!.isEmpty ? "असली MRP दर्ज करें" : null,
                    decoration: InputDecoration(labelText: "असली कीमत (MRP जैसे: 699)", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: const Icon(Icons.money_off, color: Colors.pink)),
                  ),
                  const SizedBox(height: 15),
                  
                  TextFormField(
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    validator: (val) => val!.isEmpty ? "ऑफर वाली सेलिंग कीमत दर्ज करें" : null,
                    decoration: InputDecoration(labelText: "ऑफर वाली कीमत (जैसे: 499)", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: const Icon(Icons.currency_rupee, color: Colors.pink)),
                  ),
                  const SizedBox(height: 15),
                  
                  TextFormField(
                    controller: _stockController,
                    keyboardType: TextInputType.number,
                    validator: (val) => val!.isEmpty ? "स्टॉक की मात्रा लिखें" : null,
                    decoration: InputDecoration(labelText: "स्टॉक की मात्रा (Available Pieces)", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: const Icon(Icons.inventory, color: Colors.pink)),
                  ),
                  const SizedBox(height: 15),

                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 3,
                    decoration: InputDecoration(labelText: "प्रोडक्ट का पूरा विवरण (Description)", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: const Icon(Icons.description, color: Colors.pink)),
                  ),
                  
                  const SizedBox(height: 25),
                  const Divider(thickness: 1, color: Colors.grey),
                  const SizedBox(height: 10),
                  const Text("🖼️ Produkt के फोटो अपलोड करें (अधिकतम 5 फोटो)", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.pink)),
                  const SizedBox(height: 15),
                  
                  _buildImageField("मुख्य फोटो 1 (ज़रूरी *)", _imageUrl1, 1, Icons.image, Colors.pink, _isUploading1),
                  const SizedBox(height: 12),
                  _buildImageField("अतिरिक्त फोटो 2 (ऑप्शनल)", _imageUrl2, 2, Icons.image_search, Colors.blueGrey, _isUploading2),
                  const SizedBox(height: 12),
                  _buildImageField("अतिरिक्त फोटो 3 (ऑप्शनल)", _imageUrl3, 3, Icons.image_search, Colors.blueGrey, _isUploading3),
                  const SizedBox(height: 12),
                  _buildImageField("अतिरिक्त फोटो 4 (ऑप्शनल)", _imageUrl4, 4, Icons.image_search, Colors.blueGrey, _isUploading4),
                  const SizedBox(height: 12),
                  _buildImageField("अतिरिक्त फोटो 5 (ऑप्शनल)", _imageUrl5, 5, Icons.image_search, Colors.blueGrey, _isUploading5),
                  
                  const SizedBox(height: 35),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.pink, 
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        elevation: 2,
                      ),
                      onPressed: _isLoading ? null : _uploadProduct,
                      child: const Text("न्यू बेबी केयर बेतिया दुकान पर लाइव करें", style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.45),
              child: Center(
                child: Card(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 25),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(color: Colors.pink),
                        const SizedBox(height: 20),
                        Text(
                          _uploadStatusText.isEmpty ? "कृपया प्रतीक्षा करें..." : _uploadStatusText,
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
                          textAlign: TextAlign.center, 
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}