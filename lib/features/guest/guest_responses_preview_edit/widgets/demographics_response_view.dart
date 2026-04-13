import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:trax_guest_portal/models/demographic_response_model.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';

class DemographicsResponseView extends StatelessWidget {
  final DemographicResponseModel response;
  final Map<String, String> optionLabels;

  const DemographicsResponseView({
    super.key,
    required this.response,
    this.optionLabels = const {},
  });

  @override
  Widget build(BuildContext context) {
    if (response.answers.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          'No responses yet',
          style: GoogleFonts.poppins(
            color: AppColors.secondary,
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: response.answers.asMap().entries.map((entry) {
        final index = entry.key;
        final answer = entry.value;
        final accent = _palette[index % _palette.length];
        final questionTitle = answer.questionText.trim().isNotEmpty
            ? answer.questionText.trim()
            : 'Question ${index + 1}';
        final formattedAnswer = _formatAnswer(answer).trim().isNotEmpty
            ? _formatAnswer(answer).trim()
            : 'No answer provided';

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: accent.secondaryBackground,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accent.border, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: accent.shadow,
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: accent.background,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: accent.badge,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.question_answer_rounded,
                        size: 20,
                        color: accent.accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Question ${index + 1}',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: accent.accent,
                              letterSpacing: 0.35,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            questionTitle,
                            style: GoogleFonts.poppins(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: accent.answerSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: accent.border, width: 1.2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your answer',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formattedAnswer,
                        style: GoogleFonts.poppins(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  String _formatAnswer(DemographicAnswer a) {
    final v = a.answer;
    if (v == null) return 'No answer provided';

    if (v is bool) return v ? 'Yes' : 'No';

    if (v is String) {
      final key = v.trim();
      if (key.isEmpty) return 'No answer provided';
      return optionLabels[key] ?? key;
    }

    if (v is Map) {
      final m = Map<String, dynamic>.from(v);

      final label = (m['label'] ?? m['text'] ?? '').toString().trim();
      final value = (m['value'] ?? '').toString().trim();
      final optionId = (m['optionId'] ?? '').toString().trim();
      final freeText = (m['freeText'] ?? '').toString().trim();

      final base = label.isNotEmpty
          ? label
          : value.isNotEmpty
              ? value
              : optionId.isNotEmpty
                  ? (optionLabels[optionId] ?? optionId)
                  : m.toString();

      if (freeText.isNotEmpty) return '$base - $freeText';
      return base;
    }

    if (v is List) {
      final items = <String>[];

      for (final item in v) {
        if (item == null) continue;

        if (item is Map) {
          final m = Map<String, dynamic>.from(item);

          final label = (m['label'] ?? m['text'] ?? '').toString().trim();
          final value = (m['value'] ?? '').toString().trim();
          final optionId = (m['optionId'] ?? '').toString().trim();
          final freeText = (m['freeText'] ?? '').toString().trim();

          String base = label.isNotEmpty
              ? label
              : value.isNotEmpty
                  ? value
                  : optionId.isNotEmpty
                      ? (optionLabels[optionId] ?? optionId)
                      : m.toString();

          if (freeText.isNotEmpty) base = '$base - $freeText';
          items.add(base);
        } else if (item is String) {
          final key = item.trim();
          if (key.isNotEmpty) items.add(optionLabels[key] ?? key);
        } else if (item is bool) {
          items.add(item ? 'Yes' : 'No');
        } else {
          items.add(item.toString());
        }
      }

      if (items.isEmpty) return 'No answer provided';
      return items.join(', ');
    }

    return v.toString();
  }
}

class _QuestionAccentPalette {
  final Color background;
  final Color secondaryBackground;
  final Color answerSurface;
  final Color badge;
  final Color accent;
  final Color border;
  final Color shadow;

  const _QuestionAccentPalette({
    required this.background,
    required this.secondaryBackground,
    required this.answerSurface,
    required this.badge,
    required this.accent,
    required this.border,
    required this.shadow,
  });
}

const List<_QuestionAccentPalette> _palette = [
  _QuestionAccentPalette(
    background: Color(0xFFEEF4FF),
    secondaryBackground: Color(0xFFF9FBFF),
    answerSurface: Color(0xFFFFFFFF),
    badge: Color(0xFFE3EBFF),
    accent: Color(0xFF315EFB),
    border: Color(0xFFD5E2FF),
    shadow: Color(0x18315EFB),
  ),
  _QuestionAccentPalette(
    background: Color(0xFFFFF3E8),
    secondaryBackground: Color(0xFFFFFAF5),
    answerSurface: Color(0xFFFFFFFF),
    badge: Color(0xFFFFE3CB),
    accent: Color(0xFFE37A2F),
    border: Color(0xFFF8DABC),
    shadow: Color(0x18E37A2F),
  ),
  _QuestionAccentPalette(
    background: Color(0xFFEEF8F3),
    secondaryBackground: Color(0xFFF7FCF9),
    answerSurface: Color(0xFFFFFFFF),
    badge: Color(0xFFD8F1E4),
    accent: Color(0xFF229A62),
    border: Color(0xFFCDEBDC),
    shadow: Color(0x18229A62),
  ),
  _QuestionAccentPalette(
    background: Color(0xFFFFF1F8),
    secondaryBackground: Color(0xFFFFF8FC),
    answerSurface: Color(0xFFFFFFFF),
    badge: Color(0xFFFADDEE),
    accent: Color(0xFFD94D93),
    border: Color(0xFFF3D1E3),
    shadow: Color(0x18D94D93),
  ),
];
