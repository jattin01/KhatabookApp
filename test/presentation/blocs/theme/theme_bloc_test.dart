import 'package:hisabwalla/core/errors/failure.dart';
import 'package:hisabwalla/presentation/blocs/theme/theme_bloc.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/test_mocks.dart';

void main() {
  late MockGetThemeModeUseCase getThemeModeUseCase;
  late MockUpdateThemeModeUseCase updateThemeModeUseCase;

  setUp(() {
    getThemeModeUseCase = MockGetThemeModeUseCase();
    updateThemeModeUseCase = MockUpdateThemeModeUseCase();
  });

  ThemeBloc buildBloc() => ThemeBloc(
        getThemeModeUseCase: getThemeModeUseCase,
        updateThemeModeUseCase: updateThemeModeUseCase,
      );

  group('ThemeBloc', () {
    blocTest<ThemeBloc, ThemeState>(
      'happy path loads persisted theme',
      build: () {
        when(() => getThemeModeUseCase())
            .thenAnswer((_) async => const Right(ThemeMode.dark));
        return buildBloc();
      },
      act: (ThemeBloc bloc) => bloc.add(const ThemeStarted()),
      expect: () => <ThemeState>[
        const ThemeLoading(themeMode: ThemeMode.system),
        const ThemeSuccess(themeMode: ThemeMode.dark),
      ],
    );

    blocTest<ThemeBloc, ThemeState>(
      'network failure equivalent emits failure',
      build: () {
        when(() => getThemeModeUseCase())
            .thenAnswer((_) async => const Left(CacheFailure()));
        return buildBloc();
      },
      act: (ThemeBloc bloc) => bloc.add(const ThemeStarted()),
      expect: () => <ThemeState>[
        const ThemeLoading(themeMode: ThemeMode.system),
        const ThemeFailure(
          themeMode: ThemeMode.system,
          message: 'We could not load saved information right now.',
        ),
      ],
    );

    blocTest<ThemeBloc, ThemeState>(
      'empty response equivalent resolves to system theme',
      build: () {
        when(() => getThemeModeUseCase())
            .thenAnswer((_) async => const Right(ThemeMode.system));
        return buildBloc();
      },
      act: (ThemeBloc bloc) => bloc.add(const ThemeStarted()),
      expect: () => <ThemeState>[
        const ThemeLoading(themeMode: ThemeMode.system),
        const ThemeSuccess(themeMode: ThemeMode.system),
      ],
    );

    blocTest<ThemeBloc, ThemeState>(
      'loading state transition toggles theme',
      build: () {
        when(() => updateThemeModeUseCase(ThemeMode.dark))
            .thenAnswer((_) async => const Right(ThemeMode.dark));
        return buildBloc();
      },
      act: (ThemeBloc bloc) => bloc.add(const ThemeToggled()),
      expect: () => <ThemeState>[
        const ThemeLoading(themeMode: ThemeMode.dark),
        const ThemeSuccess(themeMode: ThemeMode.dark),
      ],
    );

    blocTest<ThemeBloc, ThemeState>(
      'selecting a mode applies and persists it',
      build: () {
        when(() => updateThemeModeUseCase(ThemeMode.light))
            .thenAnswer((_) async => const Right(ThemeMode.light));
        return buildBloc();
      },
      act: (ThemeBloc bloc) =>
          bloc.add(const ThemeModeSelected(ThemeMode.light)),
      expect: () => <ThemeState>[
        const ThemeLoading(themeMode: ThemeMode.light),
        const ThemeSuccess(themeMode: ThemeMode.light),
      ],
    );

    blocTest<ThemeBloc, ThemeState>(
      'selecting the current mode does nothing',
      build: buildBloc,
      act: (ThemeBloc bloc) =>
          bloc.add(const ThemeModeSelected(ThemeMode.system)),
      expect: () => <ThemeState>[],
      verify: (_) =>
          verifyNever(() => updateThemeModeUseCase(ThemeMode.system)),
    );

    blocTest<ThemeBloc, ThemeState>(
      'failed save rolls back to the previous mode',
      build: () {
        when(() => updateThemeModeUseCase(ThemeMode.dark))
            .thenAnswer((_) async => const Left(CacheFailure()));
        return buildBloc();
      },
      act: (ThemeBloc bloc) =>
          bloc.add(const ThemeModeSelected(ThemeMode.dark)),
      expect: () => <ThemeState>[
        const ThemeLoading(themeMode: ThemeMode.dark),
        const ThemeFailure(
          themeMode: ThemeMode.system,
          message: 'We could not load saved information right now.',
        ),
      ],
    );
  });
}
