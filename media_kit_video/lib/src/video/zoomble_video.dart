import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ZoomableVideo extends StatefulWidget {
  final Widget child;
  final Positioned Function(BuildContext context, double scale)?
      zoomIndicatorBuilder;

  const ZoomableVideo({
    required this.child,
    this.zoomIndicatorBuilder,
    super.key,
  });

  @override
  State<ZoomableVideo> createState() => _ZoomableVideoState();
}

class _ZoomableVideoState extends State<ZoomableVideo> {
  final TransformationController _transformationController =
      TransformationController();
  Timer? _hideZoomIndicatorTimer;
  bool _showZoomIndicator = false;
  bool _hasVibratedAtMin = false;
  bool _hasVibratedAtMax = false;

  static const double _minScale = 1.0;
  static const double _maxScale = 8.0;

  @override
  void dispose() {
    _transformationController.dispose();
    _hideZoomIndicatorTimer?.cancel();
    super.dispose();
  }

  void _onInteractionStart(ScaleStartDetails details) {
    debugPrint('🔍 Zoom started');
    setState(() => _showZoomIndicator = true);
    _hideZoomIndicatorTimer?.cancel();
  }

  void _onInteractionUpdate(ScaleUpdateDetails details) {
    final currentScale = _transformationController.value.getMaxScaleOnAxis();
    setState(() => _showZoomIndicator = true);
    _hideZoomIndicatorTimer?.cancel();
    _handleScaleVibration(currentScale);
  }

  void _onInteractionEnd(ScaleEndDetails details) {
    final scale = _transformationController.value.getMaxScaleOnAxis();
    debugPrint('✅ Zoom: ${(scale * 100).toInt()}%');

    _hideZoomIndicatorTimer?.cancel();
    _hideZoomIndicatorTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) {
        setState(() => _showZoomIndicator = false);
      }
    });
  }

  void _handleScaleVibration(double currentScale) {
    if (currentScale <= _minScale && !_hasVibratedAtMin) {
      debugPrint('📍 MIN');
      HapticFeedback.lightImpact();
      _hasVibratedAtMin = true;
      _hasVibratedAtMax = false;
    } else if (currentScale >= _maxScale && !_hasVibratedAtMax) {
      debugPrint('📍 MAX');
      HapticFeedback.heavyImpact();
      _hasVibratedAtMax = true;
      _hasVibratedAtMin = false;
    } else if (currentScale > _minScale + 0.1 &&
        currentScale < _maxScale - 0.1) {
      _hasVibratedAtMin = false;
      _hasVibratedAtMax = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: Stack(
        children: [
          InteractiveViewer(
            transformationController: _transformationController,
            minScale: _minScale,
            maxScale: _maxScale,
            onInteractionStart: _onInteractionStart,
            onInteractionUpdate: _onInteractionUpdate,
            onInteractionEnd: _onInteractionEnd,
            child: widget.child,
          ),
          if (_showZoomIndicator)
            // _ZoomIndicator(
            //   transformationController: _transformationController,
            // ),
            ValueListenableBuilder<Matrix4>(
              valueListenable: _transformationController,
              builder: (context, value, child) {
                final scale = value.getMaxScaleOnAxis();
                // Используем кастомный билд или дефолтный индикатор
                if (widget.zoomIndicatorBuilder != null) {
                  return widget.zoomIndicatorBuilder!(context, scale);
                } else {
                  return _ZoomIndicator(
                    scale: scale,
                  );
                }
              },
            ),
        ],
      ),
    );
  }
}

/// Индикатор зума
class _ZoomIndicator extends StatelessWidget {
  final double scale;

  const _ZoomIndicator({
    required this.scale,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 8,
      left: 8,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Center(
            child: Text(
              '${(scale * 100).toInt()}%',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
