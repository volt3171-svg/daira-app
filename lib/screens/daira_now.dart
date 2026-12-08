import 'package:flutter/material.dart';
import '../widgets.dart';
import '../strings.dart';

/// كارت «دايرتك دلوقتي»: بيذاكروا · بيلعبوا، بالصور الحقيقية من السيرفر.
class DairaNowCard extends StatelessWidget {
  final Map? now;
  const DairaNowCard({super.key, this.now});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final study = (now?['studying'] as num?)?.toInt() ?? 0;
    final play = (now?['playing'] as num?)?.toInt() ?? 0;
    final people = ((now?['people'] as List?) ?? const []).cast<Map>();
    final line = (study == 0 && play == 0)
        ? T('nobody_studying')
        : [if (study > 0) TP('n_studying', {'n': arNum(study)}), if (play > 0) TP('n_playing', {'n': arNum(play)})].join(' · ');
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
      decoration: BoxDecoration(color: cardColorOf(context), borderRadius: BorderRadius.circular(22)),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(T('your_daira_now'), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(line, style: TextStyle(fontSize: 13, color: t.hintColor)),
          ]),
        ),
        if (people.isNotEmpty)
          SizedBox(
            width: 38.0 + (people.length - 1) * 24,
            height: 42,
            child: Stack(children: [
              for (var i = 0; i < people.length; i++)
                Positioned(
                  left: i * 24.0,
                  top: 0,
                  child: Stack(children: [
                    Container(
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: cardColorOf(context), width: 2)),
                      child: Avatar(photo: people[i]['photo'], name: '${people[i]['name'] ?? ''}', size: 38),
                    ),
                    Positioned(
                      left: 0,
                      bottom: 0,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: people[i]['state'] == 'play' ? kPink : kMint,
                          shape: BoxShape.circle,
                          border: Border.all(color: cardColorOf(context), width: 2),
                        ),
                      ),
                    ),
                  ]),
                ),
            ]),
          ),
      ]),
    );
  }
}
