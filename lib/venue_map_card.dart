import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'glass_theme.dart';
import 'maps_link.dart';
import 'strings.dart';
import 'widgets.dart';

/// خريطة صغيرة لصفحة المكان: بلاطات OpenStreetMap، من غير مفتاح ومن غير كارت.
/// الدوس عليها بيفتح المكان نفسه على خرائط جوجل.
///
/// لو الإحداثيات مش متسجلة، بترجع كارت عنوان نصي بس، ولينك خرائط جوجل بيفضل شغال
/// بالعنوان المكتوب.
class VenueMapCard extends StatelessWidget {
  const VenueMapCard({
    super.key,
    required this.address,
    this.lat,
    this.lng,
    this.height = 132,
    this.previewImage,
  });

  final String address;
  final double? lat;
  final double? lng;
  final double height;

  /// للاختبارات والمعاينات بس: صورة بلاطات محفوظة بدل الشبكة.
  final ImageProvider? previewImage;

  bool get _hasPoint => lat != null && lng != null;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    if (!_hasPoint) {
      // مفيش إحداثيات: العنوان لوحده، ويفتح خرائط جوجل بالنص.
      if (address.trim().isEmpty) return const SizedBox.shrink();
      return AddressRow(address: address, icon: Icons.map_outlined);
    }
    final point = LatLng(lat!, lng!);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => openInMaps(context, address: address, lat: lat, lng: lng),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: height,
            child: Stack(fit: StackFit.expand, children: [
              if (previewImage != null)
                Image(image: previewImage!, fit: BoxFit.cover)
              else
                FlutterMap(
                  options: MapOptions(
                    initialCenter: point,
                    initialZoom: 15.5,
                    interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.daira.app',
                      maxNativeZoom: 19,
                    ),
                    const RichAttributionWidget(
                      alignment: AttributionAlignment.bottomRight,
                      attributions: [TextSourceAttribution('OpenStreetMap')],
                    ),
                  ],
                ),
              // الدبوس في النص
              IgnorePointer(
                child: Center(
                  child: Icon(Icons.location_on_rounded, size: 34, color: kPink),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
