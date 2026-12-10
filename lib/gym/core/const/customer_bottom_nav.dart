import 'package:flutter/material.dart';
import 'package:no_pain_no_grad/gym/core/services/firestore_service.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/coach/view/trainers_list_page.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/gym_bar/bar_view/bar_page.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/home.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/profile.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/weights/weights.dart';

class CustomerBottomNavBar extends StatefulWidget {
  final int currentIndex;
  final VoidCallback? onCoachTapWhenOnChat;

  const CustomerBottomNavBar({
    super.key,
    required this.currentIndex,
    this.onCoachTapWhenOnChat,
  });

  @override
  State<CustomerBottomNavBar> createState() => _CustomerBottomNavBarState();
}

class _CustomerBottomNavBarState extends State<CustomerBottomNavBar> {
  bool barActive = true;

  @override
  void initState() {
    super.initState();
    _loadBarStatus();
  }

  Future<void> _loadBarStatus() async {
    final active = await FirestoreService().getBarService();
    if (mounted && active != null) {
      setState(() => barActive = active);
    }
  }

  int get _coachIndex => barActive ? 3 : 2;

  int get _safeIndex {
    if (!barActive && widget.currentIndex > 2) return widget.currentIndex - 1;
    return widget.currentIndex;
  }

  void _onTap(BuildContext context, int index) {
    if (index == _safeIndex) {
      if (index == _coachIndex && widget.onCoachTapWhenOnChat != null) {
        widget.onCoachTapWhenOnChat!();
      }
      return;
    }

    final Widget targetPage = switch (index) {
      0 => const CustomerHome(),
      1 => const WeightsScreen(),
      2 => barActive ? const BarPage() : const TrainersListPage(),
      3 => barActive ? const TrainersListPage() : const ProfileScreen(),
      _ => const ProfileScreen(),
    };

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => targetPage),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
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
        currentIndex: _safeIndex,
        backgroundColor: Colors.white,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFFF4877B),
        unselectedItemColor: const Color(0xFF8C98A4),
        selectedLabelStyle:
            const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
        unselectedLabelStyle: const TextStyle(fontSize: 11),
        onTap: (index) => _onTap(context, index),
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
    );
  }
}
