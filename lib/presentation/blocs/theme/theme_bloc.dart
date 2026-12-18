import 'package:hisabwalla/domain/usecases/get_theme_mode_usecase.dart';
import 'package:hisabwalla/domain/usecases/update_theme_mode_usecase.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'theme_event.dart';
part 'theme_state.dart';

/// Manages theme preference loading and persistence.
class ThemeBloc extends Bloc<ThemeEvent, ThemeState> {
  /// Creates the bloc.
  ThemeBloc({
    required GetThemeModeUseCase getThemeModeUseCase,
    required UpdateThemeModeUseCase updateThemeModeUseCase,
  })  : _getThemeModeUseCase = getThemeModeUseCase,
        _updateThemeModeUseCase = updateThemeModeUseCase,
        super(const ThemeInitial()) {
    on<ThemeStarted>(_onStarted);
    on<ThemeToggled>(_onToggled);
    on<ThemeModeSelected>(_onModeSelected);
  }

  final GetThemeModeUseCase _getThemeModeUseCase;
  final UpdateThemeModeUseCase _updateThemeModeUseCase;

  Future<void> _onStarted(
    ThemeStarted event,
    Emitter<ThemeState> emit,
  ) async {
    emit(ThemeLoading(themeMode: state.themeMode));
    final result = await _getThemeModeUseCase();
    result.fold(
      (failure) => emit(
        ThemeFailure(themeMode: state.themeMode, message: failure.message),
      ),
      (themeMode) => emit(ThemeSuccess(themeMode: themeMode)),
    );
  }

  Future<void> _onToggled(
    ThemeToggled event,
    Emitter<ThemeState> emit,
  ) async {
    final ThemeMode nextMode =
        state.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    await _applyMode(nextMode, emit);
  }

  Future<void> _onModeSelected(
    ThemeModeSelected event,
    Emitter<ThemeState> emit,
  ) async {
    if (event.themeMode == state.themeMode) return;
    await _applyMode(event.themeMode, emit);
  }

  /// Applies [mode] immediately, persists it, and rolls back on failure.
  Future<void> _applyMode(ThemeMode mode, Emitter<ThemeState> emit) async {
    final ThemeMode previous = state.themeMode;
    emit(ThemeLoading(themeMode: mode));
    final result = await _updateThemeModeUseCase(mode);
    result.fold(
      (failure) => emit(
        ThemeFailure(themeMode: previous, message: failure.message),
      ),
      (themeMode) => emit(ThemeSuccess(themeMode: themeMode)),
    );
  }
}
