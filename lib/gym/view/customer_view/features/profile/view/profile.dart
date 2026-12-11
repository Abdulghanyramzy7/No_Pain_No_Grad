import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:no_pain_no_grad/gym/core/services/firestore_service.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/core/repository/coach_bar_availability.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/coach/view/trainers_list_page.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/gym_bar/view/bar_page.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/gym_bar/view/cart_page.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/home/view/home.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/log_in/hive_helper/auth_hive_helper.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/weights/view/weights.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic> user = {};
  StreamSubscription<bool>? _barServiceSub;

  @override
  void initState() {
    super.initState();
    _loadUser();
    _watchBarStatus();
  }

  int ordersCount = 0;
  bool barActive = true;

  Future<void> _loadUser() async {
    final data = await FirestoreService().getUserById(AuthHiveHelper.memberId);
    final orders =
        await FirestoreService().getOrdersCount(AuthHiveHelper.memberId);
    if (data != null && mounted) {
      setState(() {
        user = data;
        ordersCount = orders;
      });
    }
  }

  void _watchBarStatus() {
    _barServiceSub = coachBarAvailabilityStream().listen(
      (active) {
        if (!mounted) return;
        setState(() => barActive = active);
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!mounted) return;
        setState(() => barActive = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to verify bar availability: $error')),
        );
      },
    );
  }

  @override
  void dispose() {
    _barServiceSub?.cancel();
    super.dispose();
  }

  late int _currentIndex;
  @override
  Widget build(BuildContext context) {
    var index = 3; // الـ index يبدأ بـ 3 لأننا واقفين على صفحة الـ Coach
    _currentIndex = index;

    final info =
        user.isEmpty ? null : FirestoreService().subscriptionInfo(user);
    final daysLeft = info?.daysLeft ?? 0;
    final progress = (info == null || info.totalDays == 0)
        ? 0.0
        : (daysLeft / info.totalDays).clamp(0.0, 1.0);
    const monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    final renewText = info == null
        ? 'Renewal date not available'
        : 'Renews ${monthNames[info.renewal.month - 1]} ${info.renewal.day}, ${info.renewal.year}';

    return Scaffold(
      body: Container(
        height: double.infinity,
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.fromARGB(255, 152, 238, 224),
              Color.fromRGBO(182, 239, 228, 1),
              Color.fromARGB(255, 209, 238, 231),
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding:
                const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Profile',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF102A33),
                      ),
                    ),
                    // زر الإعدادات فقط (تم إلغاء الـ 3 نقط)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.all(8),
                      child: const Icon(
                        Icons.settings_outlined,
                        color: Color(0xFF102A33),
                        size: 22,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 40),

                Row(
                  children: [
                    CircleAvatar(
                      radius: 35,
                      backgroundColor: const Color(0xFFCCE8E3),
                      child: Text(
                        (user['name'] ?? ' ').toString().isEmpty
                            ? ' '
                            : (user['name'] ?? ' ').toString()[0].toUpperCase(),
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFE58872),
                        ),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user['name'] ?? '...',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF102A33),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Member ID · ${user['id'] ?? ''}',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 40),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFE89E8D).withOpacity(0.5),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD3F2EC),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Text(
                            (user['status'] ?? 'active').toString(),
                            style: const TextStyle(
                              color: Color(0xFF2C8C77),
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),

                      // Days Left Row
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            daysLeft.toString(),
                            style: const TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFE58872),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'days left',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF102A33),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          backgroundColor: Colors.grey.shade200,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Color(0xFF38B29B),
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),

                      Text(
                        renewText,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Ask the front desk to renew',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                // 4. Quick Stats Cards (Visits, Workouts, Orders)
                Row(
                  children: [
                    _buildStatCard(
                        (user['daysUsed'] ?? 0).toString(), 'Visits'),
                    const SizedBox(width: 10),
                    _buildStatCard('28', 'Workouts'),
                    if (barActive) ...[
                      const SizedBox(width: 10),
                      _buildStatCard(ordersCount.toString(), 'Orders'),
                    ],
                  ],
                ),
                const SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Body measurements',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF102A33),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _editMeasurements,
                      icon: const Icon(
                        Icons.edit,
                        size: 18,
                        color: Color(0xFF2C8C77),
                      ),
                      label: const Text(
                        'Edit',
                        style: TextStyle(color: Color(0xFF2C8C77)),
                      ),
                    ),
                  ],
                ),
                // 5. Body Measurements Section (Weight & Height)
                Row(
                  children: [
                    Expanded(
                      child: _buildMeasurementCard(
                          'Weight', _fmt(user['weight'], 'kg')),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildMeasurementCard(
                          'Height',
                          _fmt(user['height'],
                              'cm')), // استبدال الـ Bench PR بالـ Height
                    ),
                  ],
                ),
                const SizedBox(height: 15),

                // 6. Navigation Options List
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        title: const Text(
                          'Weights log',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF102A33),
                          ),
                        ),
                        trailing:
                            const Icon(Icons.chevron_right, color: Colors.grey),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => const WeightsScreen()),
                          );
                        },
                      ),
                      if (barActive) ...[
                        const Divider(height: 1, indent: 16, endIndent: 16),
                        ListTile(
                          title: const Text(
                            'My orders',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF102A33),
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right,
                              color: Colors.grey),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const UserCartPage()),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),

      // شريط التنقل السفلي مع ربطه بصفحة البار وباقي الصفحات
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: barActive ? 4 : 3,
          backgroundColor: Colors.white,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: const Color(0xFFF4877B),
          unselectedItemColor: const Color(0xFF8C98A4),
          selectedLabelStyle:
              const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
          unselectedLabelStyle: const TextStyle(fontSize: 11),
          onTap: (index) {
            final pages = <Widget>[
              const CustomerHome(),
              const WeightsScreen(),
              if (barActive) const BarPage(),
              const TrainersListPage(),
              const ProfileScreen(),
            ];
            Get.off(() => pages[index]);
          },
          items: <BottomNavigationBarItem>[
            const BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              label: 'Home',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.fitness_center),
              label: 'Train',
            ),
            if (barActive)
              const BottomNavigationBarItem(
                icon: Icon(Icons.local_drink_rounded),
                label: 'Bar',
              ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              label: 'Coach',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.settings_outlined),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editMeasurements() async {
    final weightController = TextEditingController(
      text: (user['weight'] ?? '').toString(),
    );
    final heightController = TextEditingController(
      text: (user['height'] ?? '').toString(),
    );

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Edit measurements'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: weightController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Weight (kg)'),
              ),
              TextField(
                controller: heightController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Height (cm)'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                final w = double.tryParse(weightController.text.trim());
                final h = double.tryParse(heightController.text.trim());

                if (w == null || h == null) {
                  return;
                }

                await FirestoreService().updateUserFields(
                  AuthHiveHelper.memberId,
                  {'weight': w, 'height': h},
                );

                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }

                await _loadUser();
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  String _fmt(dynamic v, String unit) {
    if (v is! num) return '-';
    final s = v % 1 == 0 ? v.toInt().toString() : v.toString();
    return '$s $unit';
  }

  // ودجت كروت الإحصائيات الصغيرة (Visits, Workouts, Orders)
  Widget _buildStatCard(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF102A33),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ودجت كروت القياسات (Weight, Height)
  Widget _buildMeasurementCard(String title, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF102A33),
            ),
          ),
        ],
      ),
    );
  }
}
