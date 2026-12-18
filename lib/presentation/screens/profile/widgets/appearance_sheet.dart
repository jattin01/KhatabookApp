import 'package:hisabwalla/app/themes/app_dimensions.dart';
import 'package:hisabwalla/core/utils/extensions/context_extension.dart';
import 'package:hisabwalla/presentation/blocs/theme/theme_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// User-facing label for a [ThemeMode].
String themeModeLabel(ThemeMode mode) => switch (mode) {
      ThemeMode.system => 'System default',
      ThemeMode.light => 'Light',
      ThemeMode.dark => 'Dark',
    };

/// Opens the appearance picker (System / Light / Dark).
Future<void> showAppearanceSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => BlocProvider<ThemeBloc>.value(
      value: context.read<ThemeBloc>(),
      child: const _AppearanceSheet(),
    ),
  );
}

class _AppearanceSheet extends StatelessWidget {
  const _AppearanceSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppDimensions.spaceLG),
        child: BlocBuilder<ThemeBloc, ThemeState>(
          buildWhen: (ThemeState a, ThemeState b) => a.themeMode != b.themeMode,
          builder: (BuildContext context, ThemeState state) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.pagePadding,
                ),
                child: Text('Appearance', style: context.textStyles.title),
              ),
              const SizedBox(height: AppDimensions.spaceSM),
              for (final ThemeMode mode in ThemeMode.values)
                _AppearanceOption(
                  mode: mode,
                  selected: state.themeMode == mode,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppearanceOption extends StatelessWidget {
  const _AppearanceOption({required this.mode, required this.selected});

  final ThemeMode mode;
  final bool selected;

  IconData get _icon => switch (mode) {
        ThemeMode.system => Icons.brightness_auto_outlined,
        ThemeMode.light => Icons.light_mode_outlined,
        ThemeMode.dark => Icons.dark_mode_outlined,
      };

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(_icon),
      title: Text(themeModeLabel(mode)),
      subtitle: mode == ThemeMode.system
          ? const Text('Follow your phone setting')
          : null,
      trailing: selected
          ? Icon(Icons.check_circle, color: context.colors.primary)
          : null,
      selected: selected,
      selectedColor: context.colors.primary,
      onTap: () =>
          context.read<ThemeBloc>().add(ThemeModeSelected(mode)),
    );
  }
}
