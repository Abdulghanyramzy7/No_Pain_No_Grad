import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/view/widgets/coaching_widgets.dart';
import '../../../core/view/widgets/phone_mockup.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/features/8d/cubit/coach_directory_controller.dart';
import './widgets/coach_directory_widgets.dart';

class Screen8D extends StatefulWidget {
  const Screen8D({this.large = false, super.key});

  final bool large;

  @override
  State<Screen8D> createState() => _Screen8DState();
}

class _Screen8DState extends State<Screen8D> {
  final _controller = CoachDirectoryController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CoachDirectoryController, int>(
      bloc: _controller,
      builder: (context, state) => PhoneMockup(
        screenId: '8D',
        title: 'Coaches',
        large: widget.large,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ScreenHeading('Coaches', trailing: StatusPill('COACH')),
            TextField(
              controller: _controller.queryController,
              onChanged: (_) => _controller.refreshSearch(),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search, size: 18),
                hintText: 'Search coaches',
                hintStyle: TextStyle(fontSize: 11),
              ),
            ),
            const SizedBox(height: 10),
            if (_controller.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_controller.errorMessage != null)
              UiCard(child: Text(_controller.errorMessage!))
            else ...[
              for (final coach in _controller.visibleCoaches)
                CoachDirectoryCard(
                  coach: coach,
                  onMessage: () => showAppNotice(
                    context,
                    'Chat is unavailable until the chats schema is approved.',
                  ),
                ),
              if (_controller.visibleCoaches.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'No coaches found.',
                      style: TextStyle(color: Color(0xFF6B7886), fontSize: 11),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
