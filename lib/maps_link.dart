import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'strings.dart';
import 'widgets.dart';

/// فتح عنوان على خرائط جوجل من غير أي مفتاح ولا حساب دفع.
///
/// Google Maps URLs رسمياً مش محتاجة API key ولا فاتورة:
/// https://www.google.com/maps/search/?api=1&query=...
/// ولو التطبيق مش موجود، بنجرّب geo: intent، وبعدين بنقول للمستخدم إنها مش راضية تفتح.
Future<bool> openInMaps(BuildContext context, {String? address, double? lat, double? lng}) async {
  final hasPoint = lat != null && lng != null;
  final query = hasPoint ? '$lat,$lng' : '${address ?? ''}'.trim();
  if (query.isEmpty) return false;

  final urls = <String>[
    'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}',
    'geo:0,0?q=${Uri.encodeComponent(query)}',
  ];

  for (final u in urls) {
    try {
      final ok = await launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication);
      if (ok) return true;
    } catch (_) {
      // بنجرّب اللي بعده
    }
  }
  if (context.mounted) toast(context, T('cant_open_link'), kind: ToastKind.error);
  return false;
}

/// سطر عنوان بيتداس ويفتح الخرائط: نفس شكل باقي الصفوف، مع دبوس وسهم صغير.
class AddressRow extends StatelessWidget {
  const AddressRow({
    super.key,
    required this.address,
    this.city,
    this.lat,
    this.lng,
    this.icon = Icons.place_outlined,
    this.style,
    this.mapsQuery,
  });

  final String address;
  final String? city;
  final double? lat;
  final double? lng;
  final IconData icon;
  final TextStyle? style;

  /// النص اللي بيتفتح في خرائط جوجل. بيفضل العربي دايمًا حتى لو المعروض إنجليزي،
  /// لأن البحث المحلي بيلاقي العربي. لو فاضي، بنستخدم المعروض.
  final String? mapsQuery;

  String get _query {
    final parts = [address.trim(), '${city ?? ''}'.trim()].where((e) => e.isNotEmpty);
    return parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    if (_query.isEmpty) return const SizedBox.shrink();
    final t = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => openInMaps(context, address: (mapsQuery ?? _query).trim(), lat: lat, lng: lng),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Row(children: [
          Icon(icon, size: 16, color: kSlate),
          const SizedBox(width: 6),
          Expanded(
            child: Text(_query,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: style ?? const TextStyle(fontSize: 13)),
          ),
          const SizedBox(width: 4),
          Icon(Icons.north_east_rounded, size: 14, color: t.hintColor),
        ]),
      ),
    );
  }
}
