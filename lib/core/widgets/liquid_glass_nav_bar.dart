import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class LiquidNavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const LiquidNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}

/// Floating Pill Bottom Navigation Bar bergaya Android / Material.
/// Kapsul putih mengambang dengan pill aktif biru muda lembut,
/// ikon & label di tengah, serta dukungan tap & geser (drag) tanpa overflow.
class LiquidGlassNavBar extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<LiquidNavItem> items;
  final Color accentColor;
  final bool showLabels;

  const LiquidGlassNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    this.accentColor = const Color(0xFF1D63ED),
    this.showLabels = true,
  });

  @override
  State<LiquidGlassNavBar> createState() => _LiquidGlassNavBarState();
}

class _LiquidGlassNavBarState extends State<LiquidGlassNavBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _positionAnim;

  double _lensPosition = 0.0;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _lensPosition = widget.currentIndex.toDouble();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    _positionAnim = AlwaysStoppedAnimation(_lensPosition);
  }

  @override
  void didUpdateWidget(covariant LiquidGlassNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isDragging && oldWidget.currentIndex != widget.currentIndex) {
      _animateLensTo(widget.currentIndex.toDouble());
    }
  }

  void _animateLensTo(double target) {
    final start = _lensPosition;
    _positionAnim = Tween<double>(begin: start, end: target).animate(
      CurvedAnimation(
        parent: _animController,
        curve: Curves.easeOutCubic,
      ),
    )..addListener(() {
        setState(() {
          _lensPosition = _positionAnim.value;
        });
      });
    _animController
      ..reset()
      ..forward();
  }

  void _handleDragStart(DragStartDetails details) {
    _animController.stop();
    setState(() => _isDragging = true);
    HapticFeedback.selectionClick();
  }

  void _handleDragUpdate(DragUpdateDetails details, double itemWidth) {
    if (itemWidth <= 0) return;
    final maxIndex = (widget.items.length - 1).toDouble();
    final nextPos =
        (_lensPosition + (details.delta.dx / itemWidth)).clamp(0.0, maxIndex);

    if (nextPos.round() != _lensPosition.round()) {
      HapticFeedback.selectionClick();
    }

    setState(() {
      _lensPosition = nextPos;
    });
  }

  void _handleDragEnd(DragEndDetails details) {
    final targetIndex =
        _lensPosition.round().clamp(0, widget.items.length - 1);
    setState(() => _isDragging = false);
    _animateLensTo(targetIndex.toDouble());
    if (targetIndex != widget.currentIndex) {
      widget.onTap(targetIndex);
    }
  }

  void _handleTapItem(int index) {
    HapticFeedback.lightImpact();
    _animateLensTo(index.toDouble());
    if (index != widget.currentIndex) {
      widget.onTap(index);
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.items.length;
    final barHeight = widget.showLabels ? 68.0 : 56.0;
    final pillRadius = BorderRadius.circular(barHeight / 2);

    // Pakai warna biru Android default jika accentColor terlalu gelap/berbeda,
    // atau gunakan accentColor dengan tint lembut untuk indikator aktif.
    final activeColor = widget.accentColor;
    final activeFill = Color.lerp(Colors.white, activeColor, 0.14)!;
    final activeBorder = Color.lerp(Colors.white, activeColor, 0.28)!;
    const inactiveColor = Color(0xFF4B5563);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 14),
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: LayoutBuilder(
              builder: (context, constraints) {
                const pad = 6.0;
                final usableWidth = (constraints.maxWidth - (pad * 2))
                    .clamp(0.0, double.infinity);
                final itemWidth = usableWidth / count;
                final pillWidth = (itemWidth - 2.0).clamp(0.0, double.infinity);
                final lensLeft = pad + (_lensPosition * itemWidth) + 1.0;

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: _handleDragStart,
                  onHorizontalDragUpdate: (d) =>
                      _handleDragUpdate(d, itemWidth),
                  onHorizontalDragEnd: _handleDragEnd,
                  child: Container(
                    height: barHeight,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBFBFD),
                      borderRadius: pillRadius,
                      border: Border.all(
                        color: const Color(0xFFE5E7EB),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(20),
                          blurRadius: 18,
                          spreadRadius: 0,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        // Indikator kapsul aktif bergaya Android
                        Positioned(
                          left: lensLeft,
                          top: pad,
                          bottom: pad,
                          width: pillWidth,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            decoration: BoxDecoration(
                              color: activeFill,
                              borderRadius: BorderRadius.circular(
                                (barHeight - pad * 2) / 2,
                              ),
                              border: Border.all(
                                color: activeBorder,
                                width: 1,
                              ),
                            ),
                          ),
                        ),

                        // Item ikon + label
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: pad),
                          child: Row(
                            children: List.generate(count, (i) {
                              final item = widget.items[i];
                              final proximity =
                                  (1.0 - (_lensPosition - i).abs())
                                      .clamp(0.0, 1.0);
                              final isSelected = proximity > 0.5;
                              final itemColor = Color.lerp(
                                inactiveColor,
                                activeColor,
                                proximity,
                              )!;

                              return Expanded(
                                child: Semantics(
                                  button: true,
                                  selected: i == widget.currentIndex,
                                  label: item.label,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => _handleTapItem(i),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          isSelected
                                              ? item.selectedIcon
                                              : item.icon,
                                          size: 22,
                                          color: itemColor,
                                        ),
                                        if (widget.showLabels) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            item.label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              height: 1.1,
                                              fontWeight: isSelected
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: itemColor,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}