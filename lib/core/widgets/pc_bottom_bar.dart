import 'package:flutter/material.dart';

import '../theme/pc_tokens.dart';
import 'pc_card.dart';
import 'pc_tap.dart';
import 'pc_icons.dart';

class PcBarItem {
  const PcBarItem({required this.icon, required this.label});

  final PcIconData icon;
  final String label;
}

/// Bottom bar: a solid band in the page colour with no fade above it. A
/// hairline along its top edge shows only while page content runs under the
/// bar, as reported by [PcEdgeFade]. Every tile shares one size and baseline.
class PcBottomBar extends StatelessWidget {
  const PcBottomBar({super.key, required this.items, required this.index, required this.onTap});

  static const tilesHeight = PcSize.navTile + 10;

  /// Space screens leave at the bottom so their last item rests just above
  /// the bar. Under the shell's `Scaffold(extendBody: true)` a page's bottom
  /// padding already covers the bar (tiles plus safe area), so this adds one
  /// spacing step to it.
  static double contentInset(BuildContext context) => MediaQuery.paddingOf(context).bottom + PcSpace.md;

  /// Whether the visible tab page has content under the bar. [PcEdgeFade]
  /// keeps this up to date for the page on screen.
  static final contentBehind = ValueNotifier<bool>(false);

  final List<PcBarItem> items;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    // Solid page colour behind the tiles and down through the home indicator
    // strip, with no fade above it. Taps anywhere on the bar stay on the bar.
    final c = context.pc;
    final hairline = 1 / MediaQuery.devicePixelRatioOf(context);
    return ColoredBox(
      color: c.page,
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.only(bottom: bottom),
            child: SizedBox(
              height: tilesHeight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: PcSpace.xl),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    for (var i = 0; i < items.length; i++)
                      _Tile(item: items[i], selected: i == index, onTap: () => onTap(i)),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: hairline,
            child: ValueListenableBuilder<bool>(
              valueListenable: contentBehind,
              builder: (context, behind, _) => AnimatedOpacity(
                opacity: behind ? 1 : 0,
                duration: context.reduceMotion ? Duration.zero : PcMotion.quick,
                child: ColoredBox(color: c.separator),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fades a tab page out toward the top edge, under the status bar, along a
/// smootherstep curve: transparent at the top edge, opaque
/// [topBelowStatusBar] below the status bar. It eases in over the first
/// [topBelowStatusBar] of scrolling, so at rest the header sits right under
/// the status bar, unfaded. The bottom has no fade: the tab bar is solid.
class PcEdgeFade extends StatefulWidget {
  const PcEdgeFade({super.key, required this.child});

  /// The page's vertical scroll view.
  final Widget child;

  /// How far below the status bar the top fade reaches.
  static const topBelowStatusBar = 44.0;

  /// Top padding for scroll content on tab pages.
  static double topContentInset(BuildContext context) => MediaQuery.paddingOf(context).top;

  static double smootherstep(double t) => t * t * t * (t * (t * 6 - 15) + 10);

  static const steps = 16;

  @override
  State<PcEdgeFade> createState() => _PcEdgeFadeState();
}

class _PcEdgeFadeState extends State<PcEdgeFade> {
  double _top = 0;
  bool _behind = false;

  /// Only the tab on screen reports to the bar; hidden tabs in the shell's
  /// IndexedStack run with tickers muted.
  bool _visible = true;

  void _report() {
    if (_visible) PcBottomBar.contentBehind.value = _behind;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.valuesOf(context).enabled;
    // Runs again when the tab comes back on screen, so the bar shows this
    // page's state. Notifying listeners must wait until after the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _report();
    });
  }

  bool _onMetrics(ScrollMetrics m, int depth) {
    if (depth != 0 || m.axis != Axis.vertical || !m.hasContentDimensions) return false;
    final top = (m.extentBefore / PcEdgeFade.topBelowStatusBar).clamp(0.0, 1.0);
    if (top != _top) setState(() => _top = top);
    final behind = m.extentAfter > 0;
    if (behind != _behind) {
      _behind = behind;
      _report();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final topFade = MediaQuery.paddingOf(context).top + PcEdgeFade.topBelowStatusBar;
    final top = _top;
    const steps = PcEdgeFade.steps;
    double curve(int i) => PcEdgeFade.smootherstep(i / steps);

    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) => _onMetrics(n.metrics, n.depth),
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) => _onMetrics(n.metrics, n.depth),
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (rect) {
            final h = rect.height;
            final topEnd = (topFade / h).clamp(0.0, 1.0);
            return LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [for (var i = 0; i <= steps; i++) topEnd * i / steps, 1],
              colors: [
                for (var i = 0; i <= steps; i++) Color.fromRGBO(0, 0, 0, 1 - top * (1 - curve(i))),
                const Color(0xFF000000),
              ],
            ).createShader(rect);
          },
          child: widget.child,
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.item, required this.selected, required this.onTap});

  final PcBarItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.pc;
    final bg = selected ? c.selectedTint : const Color(0x00000000);
    return Semantics(
      selected: selected,
      label: item.label,
      button: true,
      child: PcTap(
        onTap: onTap,
        child: Container(
          width: PcSize.navTile,
          height: PcSize.navTile,
          decoration: pcShape(bg, PcRadius.navTile),
          child: PcIcon(item.icon, size: PcSize.navIcon, color: selected ? c.textPrimary : c.textTertiary),
        ),
      ),
    );
  }
}
