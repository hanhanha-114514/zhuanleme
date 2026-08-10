import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../app_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models.dart';

class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key, required this.child, this.immersive = false});

  final Widget child;
  final bool immersive;

  @override
  Widget build(BuildContext context) {
    final preferences = AppScope.of(context).preferences;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: dark ? AppColors.night : AppColors.lightSurface),
        if (preferences.backgroundKind == BackgroundKind.image &&
            preferences.backgroundPath != null)
          _LocalImage(path: preferences.backgroundPath!)
        else if (preferences.backgroundKind == BackgroundKind.video &&
            preferences.backgroundPath != null &&
            !preferences.reduceMotion)
          _LocalVideo(path: preferences.backgroundPath!)
        else
          const _GradientAtmosphere(),
        if (immersive || preferences.backgroundKind != BackgroundKind.gradient)
          ColoredBox(color: Colors.black.withValues(alpha: dark ? 0.28 : 0.18)),
        child,
      ],
    );
  }
}

class _LocalImage extends StatelessWidget {
  const _LocalImage({required this.path});
  final String path;

  @override
  Widget build(BuildContext context) => Image.file(
    File(path),
    fit: BoxFit.cover,
    errorBuilder: (_, _, _) => const _GradientAtmosphere(),
  );
}

class _LocalVideo extends StatefulWidget {
  const _LocalVideo({required this.path});
  final String path;

  @override
  State<_LocalVideo> createState() => _LocalVideoState();
}

class _LocalVideoState extends State<_LocalVideo> {
  late final Player _player;
  late final VideoController _controller;

  @override
  void initState() {
    super.initState();
    _player = Player();
    _controller = VideoController(_player);
    _player.setPlaylistMode(PlaylistMode.loop);
    _player.setVolume(0);
    _player.open(Media(widget.path));
  }

  @override
  void didUpdateWidget(covariant _LocalVideo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) _player.open(Media(widget.path));
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Video(
    controller: _controller,
    fit: BoxFit.cover,
    controls: NoVideoControls,
  );
}

class _GradientAtmosphere extends StatelessWidget {
  const _GradientAtmosphere();

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF07131A), Color(0xFF0C1017), Color(0xFF101624)]
              : const [Color(0xFFF1FBF6), Color(0xFFF2F7FF), Color(0xFFF7F4FF)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            left: -100,
            top: -70,
            child: _GlowOrb(
              color: AppColors.mint.withValues(alpha: dark ? 0.19 : 0.28),
              size: 340,
            ),
          ),
          Positioned(
            right: -120,
            top: 170,
            child: _GlowOrb(
              color: AppColors.sky.withValues(alpha: dark ? 0.17 : 0.23),
              size: 390,
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.color, required this.size});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => ImageFiltered(
    imageFilter: ImageFilter.blur(sigmaX: 52, sigmaY: 52),
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    ),
  );
}

class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 24,
    this.opacity,
    this.onTap,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final double? opacity;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduced = AppScope.of(context).preferences.reduceMotion;
    final borderRadius = BorderRadius.circular(radius);
    final interactiveChild = Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: borderRadius,
        onTap: onTap,
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return Theme.of(
              context,
            ).colorScheme.primary.withValues(alpha: 0.14);
          }
          if (states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.focused)) {
            return Theme.of(
              context,
            ).colorScheme.primary.withValues(alpha: 0.08);
          }
          return null;
        }),
        child: Padding(padding: padding, child: child),
      ),
    );
    final content = Container(
      decoration: BoxDecoration(
        color: (dark ? Colors.white : Colors.white).withValues(
          alpha: opacity ?? (dark ? 0.09 : 0.58),
        ),
        borderRadius: borderRadius,
        border: Border.all(
          color: Colors.white.withValues(alpha: dark ? 0.13 : 0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.16 : 0.06),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: interactiveChild,
    );
    final glass = ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: reduced ? 8 : 24,
          sigmaY: reduced ? 8 : 24,
        ),
        child: content,
      ),
    );
    return onTap == null ? glass : Semantics(button: true, child: glass);
  }
}

class GlassNavigationItem {
  const GlassNavigationItem(this.icon, this.selectedIcon, this.label);
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

class LiquidGlassNavigation extends StatelessWidget {
  const LiquidGlassNavigation({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
  });

  final List<GlassNavigationItem> items;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = AppScope.of(context).preferences.reduceMotion;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
            child: Container(
              height: 68,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: dark ? 0.1 : 0.6),
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                  color: Colors.white.withValues(alpha: dark ? 0.15 : 0.56),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: dark ? 0.22 : 0.09),
                    blurRadius: 30,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Material(
                type: MaterialType.transparency,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final segment = constraints.maxWidth / items.length;
                    return Stack(
                      children: [
                        AnimatedPositioned(
                          duration: Duration(
                            milliseconds: reduceMotion ? 80 : 320,
                          ),
                          curve: reduceMotion
                              ? Curves.linear
                              : Curves.easeOutBack,
                          left: segment * index,
                          top: 0,
                          bottom: 0,
                          width: segment,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    AppColors.mint.withValues(alpha: 0.26),
                                    AppColors.sky.withValues(alpha: 0.18),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.34),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Row(
                          children: List.generate(items.length, (itemIndex) {
                            final item = items[itemIndex];
                            final selected = itemIndex == index;
                            return Expanded(
                              child: Semantics(
                                selected: selected,
                                button: true,
                                label: item.label,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    onChanged(itemIndex);
                                  },
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        selected
                                            ? item.selectedIcon
                                            : item.icon,
                                        size: 23,
                                        color: selected
                                            ? Theme.of(
                                                context,
                                              ).colorScheme.primary
                                            : Theme.of(
                                                context,
                                              ).colorScheme.onSurfaceVariant,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item.label,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: selected
                                              ? Theme.of(
                                                  context,
                                                ).colorScheme.primary
                                              : Theme.of(
                                                  context,
                                                ).colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MetricTile extends StatelessWidget {
  const MetricTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => GlassSurface(
    padding: const EdgeInsets.all(16),
    radius: 20,
    child: Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.mint.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: AppColors.mintStrong, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

String formatMoney(double cents, {bool symbol = true}) {
  final value = (cents / 100).toStringAsFixed(2);
  return symbol ? '¥$value' : value;
}

String formatCountdown(int totalSeconds) {
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
}

String chineseDate(DateTime date) {
  const weekdays = ['一', '二', '三', '四', '五', '六', '日'];
  return '${date.month}月${date.day}日 · 星期${weekdays[date.weekday - 1]}';
}
