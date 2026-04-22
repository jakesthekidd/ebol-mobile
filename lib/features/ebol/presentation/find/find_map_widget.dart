import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/mock_find_data.dart';
import '../../domain/shipper_model.dart';
import 'find_providers.dart';

class FindMapWidget extends ConsumerWidget {
  const FindMapWidget({
    super.key,
    required this.onShipperSelected,
  });

  final void Function(Shipper shipper) onShipperSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locationsAsync = ref.watch(locationsProvider);

    // Use live locations when available; fall back to mock while DB is empty.
    final shippers = locationsAsync.when(
      data: (live) => live.isNotEmpty ? live : kMockShippers,
      loading: () => kMockShippers,
      error: (_, __) => kMockShippers,
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: FlutterMap(
        options: MapOptions(
          initialCenter: kMockUserLocation,
          initialZoom: 14.0,
          minZoom: 10.0,
          maxZoom: 18.0,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.ebol.mobile',
          ),
          MarkerLayer(
            markers: [
              _buildUserMarker(),
              ...shippers.map((shipper) => _buildShipperMarker(shipper)),
            ],
          ),
        ],
      ),
    );
  }

  Marker _buildUserMarker() {
    return Marker(
      point: kMockUserLocation,
      width: 48,
      height: 48,
      alignment: Alignment.center,
      child: Semantics(
        label: 'Your current location on the map',
        child: Center(
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Marker _buildShipperMarker(Shipper shipper) {
    return Marker(
      point: LatLng(shipper.latitude, shipper.longitude),
      width: 160,
      height: 72,
      alignment: Alignment.topCenter,
      child: Semantics(
        button: true,
        label:
            '${shipper.name}, ${shipper.address}. Double tap to find shipments',
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () => onShipperSelected(shipper),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    constraints: const BoxConstraints(maxWidth: 132),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.82),
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.18),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Text(
                      shipper.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  CustomPaint(
                    size: const Size(12, 8),
                    painter: _TrianglePainter(color: AppColors.primary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TrianglePainter extends CustomPainter {
  const _TrianglePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = ui.Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
