import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

class ReceiptManagerScreen extends StatefulWidget {
  const ReceiptManagerScreen({super.key});

  @override
  State<ReceiptManagerScreen> createState() => _ReceiptManagerScreenState();
}

class _ReceiptManagerScreenState extends State<ReceiptManagerScreen> {
  final supabase = Supabase.instance.client;
  final picker = ImagePicker();
  final dio = Dio();

  final amountController = TextEditingController();

  bool isUploading = false;
  bool isLoadingRates = true;

  List<Map<String, dynamic>> receipts = [];

  Map<String, dynamic> rates = {};
  String selectedCurrency = 'USD';

  final bucketName = 'budget-receipts';

  @override
  void initState() {
    super.initState();
    loadReceipts();
    loadExchangeRates();
  }

  // 1. Load user's receipts from Supabase
  Future<void> loadReceipts() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final response = await supabase
          .from('receipts')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      if (!mounted) return;

      setState(() {
        receipts = List<Map<String, dynamic>>.from(response);
      });
    } catch (e) {
      showMessage('Error loading receipts: $e');
    }
  }

  // 2. Upload receipt image to Supabase Storage
  Future<void> uploadReceipt(ImageSource source) async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    try {
      final XFile? image = await picker.pickImage(
        source: source,
        imageQuality: 80,
      );

      if (image == null) return;

      final originalBytes = await image.readAsBytes();

      final decodedImage = img.decodeImage(originalBytes);

      if (decodedImage == null) {
        showMessage('Invalid image file');
        return;
      }

      final bytes = img.encodeJpg(decodedImage, quality: 80);

      if (bytes.length > 5 * 1024 * 1024) {
        showMessage('Image must be smaller than 5 MB');
        return;
      }

      setState(() => isUploading = true);

      final fileName = '${const Uuid().v4()}.jpg';
      final filePath = '${user.id}/$fileName';

      await supabase.storage
          .from(bucketName)
          .uploadBinary(
            filePath,
            bytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: false,
            ),
          );

      await supabase.from('receipts').insert({
        'user_id': user.id,
        'file_name': fileName,
        'file_path': filePath,
      });

      showMessage('Receipt uploaded successfully');

      await loadReceipts();
    } catch (e) {
      showMessage('Upload failed: $e');
    } finally {
      if (mounted) {
        setState(() => isUploading = false);
      }
    }
  }

  // 3. Generate a temporary URL for private images
  Future<String> getReceiptUrl(String path) async {
    return await supabase.storage.from(bucketName).createSignedUrl(path, 3600);
  }

  // 4. Delete receipt from database and storage
  Future<void> deleteReceipt(Map<String, dynamic> item) async {
    try {
      await supabase.storage.from(bucketName).remove([item['file_path']]);

      await supabase.from('receipts').delete().eq('id', item['id']);

      showMessage('Receipt deleted');

      await loadReceipts();
    } catch (e) {
      showMessage('Delete failed: $e');
    }
  }

  // 5. Fetch exchange rates using Dio
  Future<void> loadExchangeRates() async {
    setState(() => isLoadingRates = true);

    try {
      final response = await dio.get('https://open.er-api.com/v6/latest/PKR');

      if (response.data['result'] == 'success') {
        if (!mounted) return;

        setState(() {
          rates = Map<String, dynamic>.from(response.data['rates']);
          isLoadingRates = false;
        });
      } else {
        throw Exception('Exchange rate API returned an error');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoadingRates = false);
      showMessage('API error: $e');
    }
  }

  // 6. Currency conversion
  double convertCurrency() {
    final amount = double.tryParse(amountController.text) ?? 0;

    final rate = (rates[selectedCurrency] as num?)?.toDouble() ?? 0;

    return amount * rate;
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    amountController.dispose();
    dio.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF212121),

      appBar: AppBar(
        backgroundColor: const Color(0xFF212121),
        foregroundColor: Colors.white,
        title: const Text('Receipt Manager & Budget Tools'),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // RECEIPT MANAGER
            const Text(
              'My Receipts',
              style: TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 15),

            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF303030),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.cloud_upload,
                    color: Color(0xFF10A37F),
                    size: 45,
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    'Upload your expense receipts',
                    style: TextStyle(color: Colors.white),
                  ),

                  const SizedBox(height: 15),

                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: isUploading
                              ? null
                              : () => uploadReceipt(ImageSource.gallery),
                          icon: const Icon(Icons.image),
                          label: const Text('Gallery'),
                        ),
                      ),

                      const SizedBox(width: 10),

                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: isUploading
                              ? null
                              : () => uploadReceipt(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt),
                          label: const Text('Camera'),
                        ),
                      ),
                    ],
                  ),

                  if (isUploading)
                    const Padding(
                      padding: EdgeInsets.all(10),
                      child: CircularProgressIndicator(),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              'Uploaded Receipts',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            if (receipts.isEmpty)
              const Text(
                'No receipts uploaded yet.',
                style: TextStyle(color: Colors.grey),
              )
            else
              ...receipts.map((item) {
                return Card(
                  color: const Color(0xFF303030),
                  child: ListTile(
                    leading: FutureBuilder<String>(
                      future: getReceiptUrl(item['file_path']),
                      builder: (context, snapshot) {
                        if (snapshot.hasData) {
                          return Image.network(
                            snapshot.data!,
                            width: 50,
                            height: 50,
                            fit: BoxFit.cover,
                          );
                        }

                        return const Icon(
                          Icons.receipt,
                          color: Color(0xFF10A37F),
                        );
                      },
                    ),

                    title: Text(
                      item['file_name'],
                      style: const TextStyle(color: Colors.white),
                    ),

                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.redAccent),
                      onPressed: () => deleteReceipt(item),
                    ),
                  ),
                );
              }),

            const SizedBox(height: 30),

            // DIO API CURRENCY CONVERTER
            const Text(
              'Currency Converter',
              style: TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 15),

            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF303030),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Convert PKR into another currency',
                    style: TextStyle(color: Colors.grey),
                  ),

                  const SizedBox(height: 15),

                  TextField(
                    controller: amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Amount in PKR',
                      labelStyle: TextStyle(color: Colors.grey),
                      enabledBorder: OutlineInputBorder(),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),

                  const SizedBox(height: 15),

                  DropdownButtonFormField<String>(
                    value: selectedCurrency,
                    dropdownColor: const Color(0xFF303030),
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Target Currency',
                      labelStyle: TextStyle(color: Colors.grey),
                    ),
                    items: ['USD', 'EUR', 'GBP', 'AED', 'SAR'].map((currency) {
                      return DropdownMenuItem(
                        value: currency,
                        child: Text(currency),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => selectedCurrency = value);
                      }
                    },
                  ),

                  const SizedBox(height: 20),

                  if (isLoadingRates)
                    const Center(child: CircularProgressIndicator())
                  else if (rates.isNotEmpty)
                    Text(
                      'Converted Amount: '
                      '${convertCurrency().toStringAsFixed(2)} '
                      '$selectedCurrency',
                      style: const TextStyle(
                        color: Color(0xFF10A37F),
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  else
                    const Text(
                      'Exchange rates unavailable. Try refreshing.',
                      style: TextStyle(color: Colors.redAccent),
                    ),

                  const SizedBox(height: 15),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: loadExchangeRates,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Refresh Exchange Rates'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
