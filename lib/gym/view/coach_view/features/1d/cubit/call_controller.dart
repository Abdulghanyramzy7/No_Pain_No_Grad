import 'package:flutter_bloc/flutter_bloc.dart';

import 'dart:async';

class CallState {
  const CallState({
    this.mode = 'Video',
    this.muted = false,
    this.cameraOn = true,
  });

  final String mode;
  final bool muted;
  final bool cameraOn;

  CallState copyWith({String? mode, bool? muted, bool? cameraOn}) => CallState(
    mode: mode ?? this.mode,
    muted: muted ?? this.muted,
    cameraOn: cameraOn ?? this.cameraOn,
  );
}

class CallController extends Cubit<CallState> {
  CallController() : super(const CallState());
  String get mode => state.mode;
  bool get muted => state.muted;
  bool get cameraOn => state.cameraOn;

  void setMode(String value) {
    if (mode == value) return;
    emit(state.copyWith(mode: value));
  }

  void toggleMuted() {
    emit(state.copyWith(muted: !state.muted));
  }

  void toggleCamera() {
    emit(state.copyWith(cameraOn: !state.cameraOn));
  }

  void dispose() => unawaited(close());
}
