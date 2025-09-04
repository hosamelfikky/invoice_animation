import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Drop-in widget that animates a receipt slipping out from the top of the page
/// like a real printer. Includes a subtle paper look (gradient, shadow,
/// perforated edge) and a top printer slot.
///
/// Usage:
/// ```dart
/// ReceiptPrinter(
///   isPrinting: true, // toggle to play the animation
///   child: YourReceiptContent(),
/// )
/// ```
class ReceiptPrinter extends StatefulWidget {
  const ReceiptPrinter({
    super.key,
    required this.child,
    this.isPrinting = false,
    this.duration = const Duration(milliseconds: 1600),
    this.paperWidthFactor = 0.92,
    this.paperMaxHeight,
    this.backgroundColor,
  });

  /// The content of the receipt (your widgets/text).
  final Widget child;

  /// When true, the paper animates down. When false, it retracts up.
  final bool isPrinting;

  /// Total duration of the print/retract animation.
  final Duration duration;

  /// Fraction of available width used by the paper (0..1).
  final double paperWidthFactor;

  /// Optional maximum paper height. If null, it will size to its child's height
  /// but reveal progressively via animation.
  final double? paperMaxHeight;

  /// Scaffold/background color behind the paper (used for perforation cutouts).
  final Color? backgroundColor;

  @override
  State<ReceiptPrinter> createState() => _ReceiptPrinterState();
}

class _ReceiptPrinterState extends State<ReceiptPrinter> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _reveal; // 0..1 height reveal
  late final Animation<double> _sway; // slight rotation sway

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration);

    _reveal = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.0, 0.92, curve: Curves.easeOutCubic),
      reverseCurve: const Interval(0.08, 1.0, curve: Curves.easeInCubic),
    );

    _sway = Tween<double>(begin: -0.006, end: 0.0).animate(
      CurvedAnimation(parent: _ctrl, curve: const Interval(0.2, 0.7, curve: Curves.easeOutBack), reverseCurve: const Interval(0.0, 0.4, curve: Curves.easeIn)),
    );

    // Kick off initial state
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.isPrinting ? _ctrl.forward() : _ctrl.reverse();
    });
  }

  @override
  void didUpdateWidget(covariant ReceiptPrinter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPrinting != oldWidget.isPrinting) {
      if (widget.isPrinting) {
        _ctrl.forward();
      } else {
        _ctrl.reverse();
      }
    }
    if (widget.duration != oldWidget.duration) {
      _ctrl.duration = widget.duration;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bg = widget.backgroundColor ?? Theme.of(context).scaffoldBackgroundColor;

    return LayoutBuilder(
      builder: (context, constraints) {
        final slotHeight = 18.0;

        return Stack(
          children: [
            // Top printer slot
            Align(alignment: Alignment.topCenter, child: _PrinterSlot(height: slotHeight)),

            // Paper
            Align(
              alignment: Alignment.topCenter,
              child: FractionallySizedBox(
                widthFactor: widget.paperWidthFactor,
                child: AnimatedBuilder(
                  animation: _ctrl,
                  builder: (context, _) {
                    return Transform.rotate(
                      angle: _sway.value,
                      alignment: Alignment.topCenter,
                      child: ClipRect(
                        child: Align(
                          alignment: Alignment.topCenter,
                          heightFactor: _reveal.value.clamp(0.0, 1.0),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              // Limit max height optionally; content can be taller but will be revealed
                              maxHeight: widget.paperMaxHeight ?? constraints.maxHeight * 0.86,
                            ),
                            child: _Paper(bg: bg, child: widget.child),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PrinterSlot extends StatelessWidget {
  const _PrinterSlot({required this.height});
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black.withValues(alpha: 0.60), Colors.black.withValues(alpha: 0.85)],
        ),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 20, spreadRadius: 0, offset: const Offset(0, 10))],
      ),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          height: 3,
          margin: const EdgeInsets.symmetric(horizontal: 90),
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.75), borderRadius: BorderRadius.circular(2)),
        ),
      ),
    );
  }
}

class _Paper extends StatelessWidget {
  const _Paper({required this.bg, required this.child});
  final Color bg;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 2), // slight offset from slot
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(6),
          topRight: Radius.circular(6),
          bottomLeft: Radius.circular(18),
          bottomRight: Radius.circular(18),
        ),
        color: const Color(0xFFFEFEFD),
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFFFFF), Color(0xFFFAFAFA)]),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 24, offset: const Offset(0, 14)),
          BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 3, offset: const Offset(0, 1)),
          BoxShadow(color: Colors.black.withValues(alpha: 0.6), blurRadius: 80, offset: const Offset(0, 3)),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(6),
          topRight: Radius.circular(6),
          bottomLeft: Radius.circular(18),
          bottomRight: Radius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Perforated edge
            SizedBox(height: 18, width: double.infinity, child: CustomPaint(painter: _PerforationPainter(background: bg, holeRadius: 3.6, gap: 8, inset: 14))),

            // Gloss highlight (subtle)
            Container(
              height: 6,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white.withValues(alpha: 0.55), Colors.white.withValues(alpha: 0.0)],
                ),
              ),
            ),

            // Actual receipt content
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

class _PerforationPainter extends CustomPainter {
  _PerforationPainter({required this.background, required this.holeRadius, required this.gap, required this.inset});

  final Color background;
  final double holeRadius;
  final double gap; // distance between hole centers
  final double inset; // left/right inset before starting holes

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height - holeRadius - 2;
    final paint =
        Paint()
          ..color = background
          ..style = PaintingStyle.fill;

    double x = inset.toDouble();
    while (x < size.width - inset) {
      canvas.drawCircle(Offset(x, y), holeRadius, paint);
      x += gap;
    }

    // Light divider line to hint the tear
    final divider =
        Paint()
          ..color = const Color(0x11000000)
          ..strokeWidth = 1;
    canvas.drawLine(Offset(0, size.height - 0.5), Offset(size.width, size.height - 0.5), divider);
  }

  @override
  bool shouldRepaint(covariant _PerforationPainter oldDelegate) {
    return background != oldDelegate.background || holeRadius != oldDelegate.holeRadius || gap != oldDelegate.gap || inset != oldDelegate.inset;
  }
}

/// ---- DEMO BELOW (Optional) ----
/// Drop this into any page to see it in action.
class ReceiptPrinterDemoPage extends StatefulWidget {
  const ReceiptPrinterDemoPage({super.key});

  @override
  State<ReceiptPrinterDemoPage> createState() => _ReceiptPrinterDemoPageState();
}

class _ReceiptPrinterDemoPageState extends State<ReceiptPrinterDemoPage> {
  bool _printing = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(title: const Text('Receipt Printer Demo')),
      body: SafeArea(
        child: Stack(
          children: [
            // Content under the paper just to show depth
            Positioned.fill(child: Center(child: Text('Background content', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.black45)))),

            // The printer animation itself
            Positioned.fill(child: ReceiptPrinter(isPrinting: _printing, paperMaxHeight: MediaQuery.sizeOf(context).height, child: const _SampleReceipt())),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => setState(() => _printing = !_printing),
        label: Text(_printing ? 'Retract' : 'Print'),
        icon: const Icon(Icons.print),
      ),
    );
  }
}

class _SampleReceipt extends StatelessWidget {
  const _SampleReceipt();

  final List<Map<String, dynamic>> items = const [
    {"name": "Lrg SPCKnFIT", "qty": 2, "total": 85.08},
    {"name": "McChicken", "qty": 10, "total": 46.49},
    {"name": "McChicken", "qty": 5, "total": 46.49},
    {"name": "McFizz blue Passion", "qty": 1, "total": 23.68},
    {"name": "Lrg SPCKnFIT", "qty": 2, "total": 85.08},
    {"name": "McChicken", "qty": 10, "total": 46.49},
    {"name": "McChicken", "qty": 5, "total": 46.49},
    {"name": "McFizz blue Passion", "qty": 1, "total": 23.68},
  ];

  @override
  Widget build(BuildContext context) {
    TextStyle bold = const TextStyle(fontSize: 14, fontWeight: FontWeight.bold);
    TextStyle normal = const TextStyle(fontSize: 14);
    TextStyle mono = const TextStyle(fontFeatures: [FontFeature.tabularFigures()]);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Logo + name
          Column(
            children: [
              Icon(Icons.receipt_long, size: 40, color: Colors.green.shade700),
              const SizedBox(height: 4),
              Text('specter', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green.shade700)),
              const SizedBox(height: 4),
              const Text('Original Restaurant', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 20),

          // Order details
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [Text('Your order number is'), SizedBox(height: 4), Text('Date : 02/06/2025'), SizedBox(height: 4), Text('Location : Dammam')],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: const [Text('251', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), SizedBox(height: 4), Text('Time : 05:44 pm')],
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(thickness: 1),
          const SizedBox(height: 8),

          // Table header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Expanded(child: Text('ITEM', style: TextStyle(fontWeight: FontWeight.bold))),
              SizedBox(width: 10),
              Text('QTY', style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(width: 40),
              Text('TOTAL', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 8),

          // Dynamic items
          ...items.map((item) => _itemRow(item["name"].toString(), item["qty"].toString(), item["total"].toStringAsFixed(2), normal, mono)),

          const SizedBox(height: 8),
          const Divider(thickness: 1),

          // Cash + change
          _kv('Cash', '300', mono),
          _kv('Change', '58.02', mono),
          const SizedBox(height: 8),

          // Total
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [const Text('Takeout Total', style: TextStyle(fontWeight: FontWeight.bold)), Text('241.98', style: bold.merge(mono))],
          ),
          const SizedBox(height: 20),

          // QR Code
          Center(
            child: Column(
              children: [
                QrImageView(data: 'https://specter.example/receipt/251', version: QrVersions.auto, size: 150.0),
                const SizedBox(height: 8),
                const Text('THANK YOU!'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemRow(String name, String qty, String total, TextStyle normal, TextStyle mono) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(name, style: normal)),
          SizedBox(width: 10),
          Text(qty, style: normal, textAlign: TextAlign.center),
          SizedBox(width: 40),
          Text(total, style: mono, textAlign: TextAlign.right),
        ],
      ),
    );
  }

  Widget _kv(String k, String v, TextStyle mono) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(k), Text(v, style: mono)]),
    );
  }
}
