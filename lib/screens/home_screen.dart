import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../screens/forex_sentiment_screen.dart';
import 'receipt_manager_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final supabase = Supabase.instance.client;

  final Color background = const Color(0xFF212121);
  final Color card = const Color(0xFF303030);
  final Color green = const Color(0xFF10A37F);
  final Color red = const Color(0xFFFF6B6B);

  bool isLoading = true;

  double totalIncome = 0;
  double totalExpenses = 0;
  double balance = 0;

  List<Map<String, dynamic>> transactions = [];

  @override
  void initState() {
    super.initState();
    loadDashboard();
  }

  // Load monthly transactions
  Future<void> loadDashboard() async {
    final user = supabase.auth.currentUser;

    if (user == null) {
      setState(() => isLoading = false);
      return;
    }

    setState(() => isLoading = true);

    try {
      final now = DateTime.now();

      final start = DateTime(now.year, now.month, 1);
      final end = DateTime(now.year, now.month + 1, 1);

      final response = await supabase
          .from('transactions')
          .select()
          .eq('user_id', user.id)
          .gte('transaction_date', start.toUtc().toIso8601String())
          .lt('transaction_date', end.toUtc().toIso8601String())
          .order('transaction_date', ascending: false);

      final data = List<Map<String, dynamic>>.from(response);

      double income = 0;
      double expenses = 0;

      for (var item in data) {
        double amount = (item['amount'] as num).toDouble();

        if (item['type'] == 'income') {
          income += amount;
        } else {
          expenses += amount;
        }
      }

      if (!mounted) return;

      setState(() {
        transactions = data;
        totalIncome = income;
        totalExpenses = expenses;
        balance = income - expenses;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error loading data: $e')));
    }
  }

  // Add transaction
  Future<void> addTransaction() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => const AddTransactionDialog(),
    );

    if (result == null) return;

    final user = supabase.auth.currentUser;

    if (user == null) return;

    try {
      await supabase.from('transactions').insert({
        'user_id': user.id,
        'title': result['title'],
        'amount': result['amount'],
        'category': result['category'],
        'type': result['type'],
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Transaction added')));

      await loadDashboard();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  // Logout
  Future<void> signOut() async {
    await supabase.auth.signOut();

    if (!mounted) return;

    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  String formatAmount(double amount) {
    return 'Rs ${amount.toStringAsFixed(2)}';
  }

  // Summary card
  Widget summaryCard(String title, double amount, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 10),
            Text(
              formatAmount(amount),
              style: TextStyle(
                color: color,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Transaction item
  Widget transactionTile(Map<String, dynamic> item) {
    final isIncome = item['type'] == 'income';

    final amount = (item['amount'] as num).toDouble();

    final date = DateTime.parse(item['transaction_date']).toLocal();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            isIncome ? Icons.arrow_downward : Icons.arrow_upward,
            color: isIncome ? green : red,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['title'] ?? 'Transaction',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${item['category']} • '
                  '${date.day}/${date.month}/${date.year}',
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),

          Text(
            '${isIncome ? '+' : '-'}${formatAmount(amount)}',
            style: TextStyle(
              color: isIncome ? green : red,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = supabase.auth.currentUser;
    final name = user?.userMetadata?['full_name'] ?? 'User';

    return Scaffold(
      backgroundColor: background,

      floatingActionButton: FloatingActionButton.extended(
        onPressed: addTransaction,
        backgroundColor: green,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Add Transaction',
          style: TextStyle(color: Colors.white),
        ),
      ),

      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: loadDashboard,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Budget Planner',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Welcome, $name',
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ReceiptManagerScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.receipt_long, color: Colors.white),
                    ),
                    IconButton(
                      tooltip: 'Forex Market Sentiment',
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ForexSentimentScreen(),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.currency_exchange,
                        color: Color(0xFF10A37F),
                      ),
                    ),
                    IconButton(
                      onPressed: signOut,
                      icon: const Icon(Icons.logout, color: Colors.white),
                    ),
                  ],
                ),

                const SizedBox(height: 25),

                // Balance
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: green,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Available Balance',
                        style: TextStyle(color: Colors.white),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        formatAmount(balance),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                const Text(
                  'Monthly Overview',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 15),

                // Income and Expenses
                Row(
                  children: [
                    summaryCard('Income', totalIncome, green),
                    const SizedBox(width: 12),
                    summaryCard('Expenses', totalExpenses, red),
                  ],
                ),

                const SizedBox(height: 30),

                // Transactions
                const Text(
                  'Recent Transactions',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 15),

                if (isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (transactions.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(25),
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'No transactions yet. Add your first transaction.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                else
                  ...transactions.take(10).map(transactionTile),

                const SizedBox(height: 80),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AddTransactionDialog extends StatefulWidget {
  const AddTransactionDialog({super.key});

  @override
  State<AddTransactionDialog> createState() => _AddTransactionDialogState();
}

class _AddTransactionDialogState extends State<AddTransactionDialog> {
  final titleController = TextEditingController();
  final amountController = TextEditingController();

  String selectedType = 'expense';
  String selectedCategory = 'Food';

  final categories = [
    'Food',
    'Transport',
    'Shopping',
    'Bills',
    'Education',
    'Health',
    'Salary',
    'Other',
  ];

  @override
  void dispose() {
    titleController.dispose();
    amountController.dispose();
    super.dispose();
  }

  void saveTransaction() {
    final title = titleController.text.trim();
    final amount = double.tryParse(amountController.text.trim());

    if (title.isEmpty || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter valid transaction details')),
      );
      return;
    }

    Navigator.pop(context, {
      'title': title,
      'amount': amount,
      'category': selectedCategory,
      'type': selectedType,
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF303030),
      title: const Text(
        'Add Transaction',
        style: TextStyle(color: Colors.white),
      ),

      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Title',
                labelStyle: TextStyle(color: Colors.grey),
              ),
            ),

            const SizedBox(height: 15),

            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Amount (Rs)',
                labelStyle: TextStyle(color: Colors.grey),
              ),
            ),

            const SizedBox(height: 15),

            DropdownButtonFormField<String>(
              value: selectedType,
              dropdownColor: const Color(0xFF303030),
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Transaction Type',
                labelStyle: TextStyle(color: Colors.grey),
              ),
              items: const [
                DropdownMenuItem(value: 'income', child: Text('Income')),
                DropdownMenuItem(value: 'expense', child: Text('Expense')),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => selectedType = value);
                }
              },
            ),

            const SizedBox(height: 15),

            DropdownButtonFormField<String>(
              value: selectedCategory,
              dropdownColor: const Color(0xFF303030),
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Category',
                labelStyle: TextStyle(color: Colors.grey),
              ),
              items: categories.map((category) {
                return DropdownMenuItem(value: category, child: Text(category));
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => selectedCategory = value);
                }
              },
            ),
          ],
        ),
      ),

      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),

        ElevatedButton(
          onPressed: saveTransaction,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF10A37F),
          ),
          child: const Text('Save', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}
