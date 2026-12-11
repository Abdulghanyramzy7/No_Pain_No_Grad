import 'package:flutter/material.dart';

import '../../../../core/view/widgets/coaching_widgets.dart';

class ContractCard extends StatelessWidget {
  const ContractCard({
    this.daysLeft,
    this.endDate,
    super.key,
  });

  final int? daysLeft;
  final String? endDate;

  @override
  Widget build(BuildContext context) => UiCard(
        borderColor: const Color(0x99F4877B),
        child: Column(
          children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Contract',
                  style: TextStyle(color: Color(0xFF6B7886), fontSize: 10),
                ),
                StatusPill('Active', positive: true),
              ],
            ),
            const SizedBox(height: 5),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: FittedBox(
                    alignment: Alignment.centerLeft,
                    fit: BoxFit.scaleDown,
                    child: Text(
                      daysLeft?.toString() ?? '—',
                      style: const TextStyle(
                        color: Color(0xFFF4877B),
                        fontSize: 38,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'days left',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            const ClipRRect(
              borderRadius: BorderRadius.all(Radius.circular(9)),
              child: LinearProgressIndicator(
                value: 0.59,
                minHeight: 5,
                backgroundColor: Color(0xFFE3ECEA),
                color: Color(0xFF5FD0BF),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      endDate == null
                          ? 'End date unavailable'
                          : 'Ends $endDate',
                      style: const TextStyle(
                        color: Color(0xFF6B7886),
                        fontSize: 8,
                      ),
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      'Managed by admin',
                      textAlign: TextAlign.right,
                      style: TextStyle(color: Color(0xFF6B7886), fontSize: 8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
