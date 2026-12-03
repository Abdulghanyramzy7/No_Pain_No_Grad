import 'package:flutter/widgets.dart';

class MemberCoachController {
  MemberCoachController() : messageController = TextEditingController();

  final TextEditingController messageController;

  void clear() => messageController.clear();

  void dispose() {
    messageController.dispose();
  }
}
