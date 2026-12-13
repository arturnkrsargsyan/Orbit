import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit/presentation/insights/widgets/person_link.dart';
import 'package:orbit_core/orbit_core.dart';

/// Wish against reality: people you'd like to be closer to, and how often
/// you've actually met lately (Stage 08 answers).
class CloserWishesCard extends StatelessWidget {
  const CloserWishesCard({required this.wishes, super.key});

  final List<CloserWish> wishes;

  @override
  Widget build(BuildContext context) {
    return InsightCard(
      title: 'Closer wishes',
      subtitle: 'People you’d like to be closer to',
      children: [
        for (final wish in wishes)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PersonLink(person: wish.person),
              Text(
                'Closeness ${wish.person.closeness.value}, you’d like '
                '${wish.person.desiredCloseness!.value} · '
                '${_seen(wish.frequency)}',
                style: context.text.bodySmall?.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
            ],
          ),
      ],
    );
  }

  static String _seen(PersonFrequency f) {
    final usual = f.usualPerPeriod;
    return '${InsightTexts.count(f.recent, 'time')} in the last ${f.period} '
        'days${usual == null ? '' : ', usually about ${usual.round()}'}';
  }
}
