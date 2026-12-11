import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/log_in/hive_helper/auth_hive_helper.dart';

import '../repository/coaching_repository.dart';

@immutable
class CoachingMessage {
  const CoachingMessage({
    required this.text,
    required this.fromCoach,
    this.callNote = false,
  });

  final String text;
  final bool fromCoach;
  final bool callNote;
}

@immutable
class BarProduct {
  const BarProduct({
    required this.name,
    required this.description,
    required this.category,
    required this.emoji,
    required this.price,
    this.available = true,
  });

  final String name;
  final String description;
  final String category;
  final String emoji;
  final int price;
  final bool available;
}

@immutable
class BarOrderLine {
  const BarOrderLine({required this.product, required this.quantity});

  final BarProduct product;
  final int quantity;
}

@immutable
class CoachingContact {
  const CoachingContact({
    required this.id,
    required this.name,
    required this.initial,
    required this.type,
    required this.status,
    required this.preview,
  });

  final String id;
  final String name;
  final String initial;
  final String type;
  final String status;
  final String preview;
}

class CoachingState extends Cubit<int> {
  CoachingState({CoachingRepository? repository})
      : repository = repository,
        super(0) {
    if (repository != null) {
      _loadedMemberId = repository.memberId;
      _restore();
    }
    unawaited(ensureActiveMemberLoaded());
  }

  CoachingRepository? repository;
  String? _loadedMemberId;
  String? _loadingMemberId;
  Future<void>? _loadFuture;
  int _localRevision = 0;

  Future<void> ensureActiveMemberLoaded() {
    final memberId = AuthHiveHelper.memberId.trim();
    if (memberId.isEmpty || _loadedMemberId == memberId) {
      return Future<void>.value();
    }
    if (_loadingMemberId == memberId && _loadFuture != null) {
      return _loadFuture!;
    }

    final revisionAtStart = _localRevision;
    _loadingMemberId = memberId;
    late final Future<void> request;
    request = _loadMember(memberId, revisionAtStart).whenComplete(() {
      if (identical(_loadFuture, request)) {
        _loadFuture = null;
        _loadingMemberId = null;
      }
    });
    _loadFuture = request;
    return request;
  }

  Future<void> _loadMember(String memberId, int revisionAtStart) async {
    try {
      final loadedRepository = await CoachingRepository.load(memberId);
      if (isClosed || AuthHiveHelper.memberId.trim() != memberId) return;

      repository = loadedRepository;
      _loadedMemberId = memberId;
      if (_localRevision == revisionAtStart) {
        _restore();
        emit(state + 1);
      } else {
        await _persist();
      }
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'Coaching Firestore loading',
        ),
      );
    }
  }

  Future<void> flush() => _persist();

  Future<void> _persist() async {
    await ensureActiveMemberLoaded();
    final store = repository;
    if (store == null || isClosed) return;
    try {
      await store.saveSnapshot({
        'loads': _loads,
        'coachExerciseLoads': _coachExerciseLoads,
        'memberMessages': _encodeMessages(_memberMessages),
        'clientMessages': _encodeMessages(_clientMessages),
        'conversations': {
          for (final entry in _conversations.entries)
            entry.key: _encodeMessages(entry.value),
        },
        'acceptingBookings': _acceptingBookings,
        'requestDecision': _requestDecision,
        'barCart': _barCart,
        'barOrder': _barOrder?.map(_encodeOrderLine).toList(),
        'barOrderNumber': _barOrderNumber,
        'barOrderStatus': _barOrderStatus,
      });
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'Coaching Firestore persistence',
        ),
      );
    }
  }

  void _changed() {
    if (isClosed) return;
    _localRevision++;
    emit(state + 1);
    unawaited(_persist());
  }

  void _restore() {
    final snapshot = repository?.loadSnapshot();
    if (snapshot == null) return;
    final savedLoads = snapshot['loads'];
    if (savedLoads is List && savedLoads.length == _loads.length) {
      for (var i = 0; i < _loads.length; i++) {
        final value = savedLoads[i];
        if (value is num) _loads[i] = value.toDouble();
      }
    }
    final savedCoachLoads = snapshot['coachExerciseLoads'];
    if (savedCoachLoads is Map) {
      for (final entry in savedCoachLoads.entries) {
        if (entry.key is String && entry.value is num) {
          _coachExerciseLoads[entry.key as String] = (entry.value as num)
              .toDouble();
        }
      }
    }
    _restoreMessages(snapshot['memberMessages'], _memberMessages);
    _restoreMessages(snapshot['clientMessages'], _clientMessages);
    final savedConversations = snapshot['conversations'];
    if (savedConversations is Map) {
      for (final entry in savedConversations.entries) {
        if (entry.key is String && entry.value is List) {
          _conversations[entry.key as String] = _decodeMessages(entry.value);
        }
      }
    }
    if (snapshot['acceptingBookings'] is bool) {
      _acceptingBookings = snapshot['acceptingBookings'] as bool;
    }
    final savedDecision = snapshot['requestDecision'];
    if (savedDecision is String) _requestDecision = savedDecision;
    final savedCart = snapshot['barCart'];
    if (savedCart is Map) {
      for (final entry in savedCart.entries) {
        if (entry.key is String &&
            entry.value is num &&
            (entry.value as num) > 0 &&
            _barProducts.any((product) => product.name == entry.key)) {
          _barCart[entry.key as String] = (entry.value as num).toInt();
        }
      }
    }
    final savedOrder = snapshot['barOrder'];
    if (savedOrder is List) _barOrder = _decodeOrder(savedOrder);
    if (snapshot['barOrderNumber'] is num) {
      _barOrderNumber = (snapshot['barOrderNumber'] as num).toInt();
    }
    if (snapshot['barOrderStatus'] is String) {
      _barOrderStatus = snapshot['barOrderStatus'] as String;
    }
  }

  static List<Map<String, Object?>> _encodeMessages(
    List<CoachingMessage> messages,
  ) => [
    for (final message in messages)
      {
        'text': message.text,
        'fromCoach': message.fromCoach,
        'callNote': message.callNote,
      },
  ];

  static List<CoachingMessage> _decodeMessages(Object? raw) {
    if (raw is! List) return [];
    return [
      for (final value in raw)
        if (value is Map && value['text'] is String)
          CoachingMessage(
            text: value['text'] as String,
            fromCoach: value['fromCoach'] is bool
                ? value['fromCoach'] as bool
                : false,
            callNote: value['callNote'] is bool
                ? value['callNote'] as bool
                : false,
          ),
    ];
  }

  static void _restoreMessages(Object? raw, List<CoachingMessage> target) {
    final decoded = _decodeMessages(raw);
    if (decoded.isNotEmpty) {
      target
        ..clear()
        ..addAll(decoded);
    }
  }

  Map<String, Object?> _encodeOrderLine(BarOrderLine line) => {
    'product': line.product.name,
    'quantity': line.quantity,
  };

  List<BarOrderLine> _decodeOrder(List raw) => [
    for (final value in raw)
      if (value is Map &&
          value['product'] is String &&
          value['quantity'] is num)
        for (final product in _barProducts)
          if (product.name == value['product'])
            BarOrderLine(
              product: product,
              quantity: (value['quantity'] as num).toInt(),
            ),
  ];

  final List<CoachingContact> _chatContacts = const [
    CoachingContact(
      id: 'client-ahmed',
      name: 'Ahmed M.',
      initial: 'A',
      type: 'Client',
      status: 'Online',
      preview: 'Shoulder feels tight on incline.',
    ),
    CoachingContact(
      id: 'client-sara',
      name: 'Sara K.',
      initial: 'S',
      type: 'Client',
      status: 'Online',
      preview: 'Thanks, I will try the updated plan.',
    ),
    CoachingContact(
      id: 'client-omar',
      name: 'Omar H.',
      initial: 'O',
      type: 'Client',
      status: 'In gym',
      preview: 'Can we review my back session?',
    ),
    CoachingContact(
      id: 'client-nour',
      name: 'Nour A.',
      initial: 'N',
      type: 'Client',
      status: 'Offline',
      preview: 'Video check sent.',
    ),
    CoachingContact(
      id: 'client-youssef',
      name: 'Youssef T.',
      initial: 'Y',
      type: 'Client',
      status: 'In gym',
      preview: 'See you at training.',
    ),
    CoachingContact(
      id: 'coach-khaled',
      name: 'Coach Khaled',
      initial: 'K',
      type: 'Coach',
      status: 'Online',
      preview: 'Are you free to cover my 6 PM session?',
    ),
    CoachingContact(
      id: 'coach-rana',
      name: 'Coach Rana',
      initial: 'R',
      type: 'Coach',
      status: 'Online',
      preview: 'I shared the mobility warm-up.',
    ),
    CoachingContact(
      id: 'coach-hady',
      name: 'Coach Hady',
      initial: 'H',
      type: 'Coach',
      status: 'Busy',
      preview: 'Let us sync after class.',
    ),
    CoachingContact(
      id: 'coach-maya',
      name: 'Coach Maya',
      initial: 'M',
      type: 'Coach',
      status: 'Offline',
      preview: 'Thanks for the program notes.',
    ),
  ];
  final List<BarProduct> _barProducts = const [
    BarProduct(
      name: 'Protein Shake',
      description: 'Chocolate · 30 g protein',
      category: 'Shakes',
      emoji: '🥤',
      price: 70,
    ),
    BarProduct(
      name: 'Banana Oat Shake',
      description: 'Peanut butter',
      category: 'Shakes',
      emoji: '🍌',
      price: 60,
    ),
    BarProduct(
      name: 'Chicken Meal',
      description: 'Rice & vegetables',
      category: 'Meals',
      emoji: '🍗',
      price: 120,
    ),
    BarProduct(
      name: 'Protein Bar',
      description: 'Back at 6 PM',
      category: 'Supplements',
      emoji: '🍫',
      price: 40,
      available: false,
    ),
  ];
  final Map<String, int> _barCart = {};
  List<BarOrderLine>? _barOrder;
  int _barOrderNumber = 213;
  String _barOrderStatus = 'Preparing';

  final List<double> _loads = [65, 50, 22];
  final Map<String, double> _coachExerciseLoads = {
    'Bench Press': 60,
    'Shoulder Press': 30,
    'Barbell Row': 50,
    'Lat Pulldown': 45,
    'Squat': 80,
    'Romanian Deadlift': 60,
  };
  final List<CoachingMessage> _memberMessages = [
    const CoachingMessage(
      text: 'Nice work today. Add 2.5 kg next week if the last set felt easy.',
      fromCoach: true,
    ),
    const CoachingMessage(
      text: 'My shoulder feels tight on incline.',
      fromCoach: false,
    ),
    const CoachingMessage(
      text: 'Drop 2 kg and send me one set on video.',
      fromCoach: true,
    ),
  ];

  final List<CoachingMessage> _clientMessages = [
    const CoachingMessage(
      text: 'Shoulder feels tight on incline.',
      fromCoach: false,
    ),
    const CoachingMessage(
      text: 'Drop 2 kg and send me one set on video.',
      fromCoach: true,
    ),
    const CoachingMessage(text: '▶ Form check · 0:24', fromCoach: false),
    const CoachingMessage(
      text: '☎ Voice call · 6 min',
      fromCoach: false,
      callNote: true,
    ),
    const CoachingMessage(
      text: 'Looks good. Keep elbows tucked. Plan updated ✓',
      fromCoach: true,
    ),
  ];
  late final Map<String, List<CoachingMessage>> _conversations = {
    'client-ahmed': _clientMessages,
    'client-sara': [
      const CoachingMessage(
        text: 'How did the new leg plan feel?',
        fromCoach: true,
      ),
      const CoachingMessage(
        text: 'Thanks, I will try the updated plan.',
        fromCoach: false,
      ),
    ],
    'client-omar': [
      const CoachingMessage(
        text: 'Can we review my back session?',
        fromCoach: false,
      ),
    ],
    'client-nour': [
      const CoachingMessage(text: 'Video check sent.', fromCoach: false),
    ],
    'client-youssef': [
      const CoachingMessage(text: 'See you at training.', fromCoach: false),
    ],
    'coach-khaled': [
      const CoachingMessage(
        text: 'Are you free to cover my 6 PM session?',
        fromCoach: false,
      ),
    ],
    'coach-rana': [
      const CoachingMessage(
        text: 'I shared the mobility warm-up.',
        fromCoach: false,
      ),
    ],
    'coach-hady': [
      const CoachingMessage(text: 'Let us sync after class.', fromCoach: false),
    ],
    'coach-maya': [
      const CoachingMessage(
        text: 'Thanks for the program notes.',
        fromCoach: false,
      ),
    ],
  };

  bool _acceptingBookings = true;
  String? _requestDecision;

  List<double> get loads => List.unmodifiable(_loads);
  List<CoachingContact> get chatContacts => List.unmodifiable(_chatContacts);
  Map<String, double> get coachExerciseLoads =>
      Map.unmodifiable(_coachExerciseLoads);
  List<CoachingMessage> get memberMessages =>
      List.unmodifiable(_memberMessages);
  List<CoachingMessage> get clientMessages =>
      List.unmodifiable(_clientMessages);
  bool get acceptingBookings => _acceptingBookings;
  String? get requestDecision => _requestDecision;
  List<BarProduct> get barProducts => List.unmodifiable(_barProducts);
  List<BarOrderLine> get barCart => [
    for (final product in _barProducts)
      if ((_barCart[product.name] ?? 0) > 0)
        BarOrderLine(product: product, quantity: _barCart[product.name]!),
  ];
  List<BarOrderLine>? get barOrder =>
      _barOrder == null ? null : List.unmodifiable(_barOrder!);
  int get barCartCount => _barCart.values.fold(0, (sum, count) => sum + count);
  int get barCartTotal =>
      barCart.fold(0, (sum, line) => sum + line.product.price * line.quantity);
  int get barOrderNumber => _barOrderNumber;
  int get barOrderTotal => _barOrder == null
      ? 0
      : _barOrder!.fold(
          0,
          (sum, line) => sum + line.product.price * line.quantity,
        );
  String get barOrderStatus => _barOrderStatus;

  List<CoachingMessage> conversationMessages(String contactId) =>
      List.unmodifiable(_conversations[contactId] ?? const []);

  void addConversationMessage(String contactId, String text) {
    final trimmed = text.trim();
    final messages = _conversations[contactId];
    if (trimmed.isEmpty || messages == null) return;
    messages.add(CoachingMessage(text: trimmed, fromCoach: true));
    _changed();
  }

  void addBarProduct(BarProduct product) {
    if (!product.available) return;
    _barCart.update(
      product.name,
      (quantity) => quantity + 1,
      ifAbsent: () => 1,
    );
    _changed();
  }

  void changeBarQuantity(BarProduct product, int delta) {
    final quantity = (_barCart[product.name] ?? 0) + delta;
    if (quantity <= 0) {
      _barCart.remove(product.name);
    } else {
      _barCart[product.name] = quantity;
    }
    _changed();
  }

  bool reserveBarOrder() {
    if (_barCart.isEmpty) return false;
    _barOrder = barCart;
    _barCart.clear();
    _barOrderNumber++;
    _barOrderStatus = 'Preparing';
    _changed();
    return true;
  }

  void cancelBarOrder() {
    _barOrder = null;
    _changed();
  }

  void advanceBarOrder() {
    _barOrderStatus = switch (_barOrderStatus) {
      'Placed' => 'Preparing',
      'Preparing' => 'Ready for pickup',
      'Ready for pickup' => 'Picked up',
      _ => 'Picked up',
    };
    _changed();
  }

  void adjustLoad(int index, double delta) {
    if (index < 0 || index >= _loads.length) return;
    _loads[index] = (_loads[index] + delta).clamp(0, 1000).toDouble();
    _changed();
  }

  void adjustCoachExerciseLoad(String exercise, double delta) {
    final current = _coachExerciseLoads[exercise];
    if (current == null) return;
    _coachExerciseLoads[exercise] = (current + delta).clamp(0, 1000).toDouble();
    _changed();
  }

  void addMemberMessage(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _memberMessages.add(CoachingMessage(text: trimmed, fromCoach: false));
    _changed();
  }

  void addClientMessage(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _clientMessages.add(CoachingMessage(text: trimmed, fromCoach: true));
    _changed();
  }

  void toggleBookings() {
    _acceptingBookings = !_acceptingBookings;
    _changed();
  }

  void decideRequest(String decision) {
    _requestDecision = decision;
    _changed();
  }
}
