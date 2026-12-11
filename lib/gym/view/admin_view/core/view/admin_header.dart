import 'package:flutter/material.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/log_in/hive_helper/auth_hive_helper.dart';

class AdminHeader extends StatelessWidget {
  const AdminHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFFDE0DC),
            borderRadius: BorderRadius.circular(20),
          ),
          alignment: Alignment.center,
          child: Text(
            AuthHiveHelper.initials,
            style: const TextStyle(
              color: Color(0xFFF4877B),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AuthHiveHelper.userName,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const Text(
              "",
              style: TextStyle(fontSize: 11, color: Color(0xFF6B7886)),
            ),
          ],
        ),
      ],
    );
  }
}