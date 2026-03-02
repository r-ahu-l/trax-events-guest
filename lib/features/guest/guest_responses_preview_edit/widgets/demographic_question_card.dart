import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:trax_guest_portal/models/host_questions.dart';
import 'package:trax_guest_portal/models/host_questions_option.dart';
import 'package:trax_guest_portal/services/cloud_functions_services.dart';
import 'demographic_constants.dart';

/// Demographic Question Card matching Traxx UI
/// Renders a single question with interactive input based on question type
class DemographicQuestionCard extends StatefulWidget {
  final DemographicQuestion question;
  final bool isActive;
  final dynamic answer;
  final TextEditingController? textController;
  final Map<String, TextEditingController> freeTextCtrls;
  final VoidCallback onTap;
  final ValueChanged<dynamic> onAnswerChanged;
  final TextEditingController Function(String key) getFreeTextController;
  final bool showValidation;
  final String? validationError;

  const DemographicQuestionCard({
    super.key,
    required this.question,
    required this.isActive,
    required this.answer,
    required this.textController,
    required this.freeTextCtrls,
    required this.onTap,
    required this.onAnswerChanged,
    required this.getFreeTextController,
    this.showValidation = false,
    this.validationError,
  });

  @override
  State<DemographicQuestionCard> createState() =>
      _DemographicQuestionCardState();
}

class _DemographicQuestionCardState extends State<DemographicQuestionCard> {
  List<DemographicQuestionOption> _options = [];
  bool _isLoadingOptions = false;
  bool _optionsLoaded = false;
  final CloudFunctionsService _cloud = Get.find<CloudFunctionsService>();

  @override
  void initState() {
    super.initState();
    _loadOptionsIfNeeded();
  }

  @override
  void didUpdateWidget(DemographicQuestionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Only reload options if the question changed
    if (oldWidget.question.questionId != widget.question.questionId) {
      _optionsLoaded = false;
      _loadOptionsIfNeeded();
    }
  }

  Future<void> _loadOptionsIfNeeded() async {
    if (_optionsLoaded || !_needsOptions()) return;

    setState(() => _isLoadingOptions = true);

    try {
      final response = await _cloud.callBackendAction(
        'getDemographicOptions',
        payload: <String, dynamic>{
          'questionIds': <String>[widget.question.questionId],
        },
      );

      final optionsByQuestion = response['optionsByQuestionId'];
      final rawOptions = optionsByQuestion is Map
          ? (optionsByQuestion[widget.question.questionId] as List? ??
              const [])
          : const [];

      if (mounted) {
        setState(() {
          _options = rawOptions
              .whereType<Map>()
              .map((entry) {
                final data = Map<String, dynamic>.from(entry);
                return DemographicQuestionOption(
                  id: (data['id'] ?? '').toString(),
                  questionId:
                      (data['questionId'] ?? widget.question.questionId)
                          .toString(),
                  label: (data['label'] ?? '').toString(),
                  value: (data['value'] ?? '').toString(),
                  optionType: (data['optionType'] ?? 'choice').toString(),
                  requiresFreeText: data['requiresFreeText'] == true,
                  isDisabled: data['isDisabled'] == true,
                  displayOrder: (data['displayOrder'] is num)
                      ? (data['displayOrder'] as num).toInt()
                      : int.tryParse('${data['displayOrder']}') ?? 0,
                );
              })
              .toList();
          _optionsLoaded = true;
        });
      }
    } catch (e) {
      debugPrint('Error loading options: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingOptions = false);
      }
    }
  }

  bool _needsOptions() {
    return widget.question.questionType == 'multiple_choice' ||
        widget.question.questionType == 'checkboxes' ||
        widget.question.questionType == 'dropdown';
  }

  String? _selectedOptionId() {
    if (widget.answer is String) {
      final s = (widget.answer as String).trim();
      if (s.isEmpty) return null;
      // Try to find by option ID first
      if (_options.any((o) => o.id == s)) return s;
      // Fall back to value match
      final byValue = _options.where((o) => o.value == s);
      if (byValue.isNotEmpty) return byValue.first.id;
      return null;
    }

    if (widget.answer is Map) {
      final m = widget.answer as Map;
      final optId = (m['optionId'] ?? '').toString().trim();
      if (optId.isNotEmpty && _options.any((o) => o.id == optId)) {
        return optId;
      }
      // Legacy value match
      final legacyVal = (m['value'] ?? '').toString().trim();
      if (legacyVal.isNotEmpty) {
        final byValue = _options.where((o) => o.value == legacyVal);
        if (byValue.isNotEmpty) return byValue.first.id;
      }
    }

    return null;
  }

  List<Map<String, dynamic>> _selectedCheckboxItems() {
    if (widget.answer is! List) return <Map<String, dynamic>>[];

    final out = <Map<String, dynamic>>[];
    for (final item in (widget.answer as List)) {
      if (item is Map) {
        out.add(Map<String, dynamic>.from(item));
      } else if (item is String) {
        out.add({'optionId': item});
      }
    }
    return out;
  }

  bool _isChecked(
      DemographicQuestionOption opt, List<Map<String, dynamic>> selected) {
    return selected.any((x) {
      final optId = (x['optionId'] ?? '').toString();
      if (optId.isNotEmpty) return optId == opt.id;

      final legacyVal = (x['value'] ?? '').toString();
      return legacyVal.isNotEmpty && legacyVal == opt.value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final titleText = widget.question.isRequired
        ? '${widget.question.questionText} *'
        : widget.question.questionText;
    final hasError = widget.showValidation && widget.validationError != null;

    return InkWell(
      onTap: widget.onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color:
                hasError ? Colors.red : (widget.isActive ? kAccent : kBorder),
            width: hasError ? 2 : (widget.isActive ? 2 : 1),
          ),
          boxShadow: [
            BoxShadow(
              color: hasError
                  ? Colors.red.withOpacity(0.15)
                  : Colors.black.withOpacity(widget.isActive ? 0.08 : 0.04),
              offset: const Offset(0, 4),
              blurRadius: 10,
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Icon(
                Icons.drag_indicator_rounded,
                size: 20,
                color: Colors.grey.shade500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              titleText,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: hasError ? Colors.red.shade700 : kTextDark,
              ),
            ),
            if (hasError) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 16,
                    color: Colors.red.shade700,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      widget.validationError!,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.red.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            _isLoadingOptions
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20.0),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: kGfPurple,
                      ),
                    ),
                  )
                : _buildInput(context),
          ],
        ),
      ),
    );
  }

  Widget _buildInput(BuildContext context) {
    // All fields should be enabled by default for editing
    final effectiveEnabled = true;

    switch (widget.question.questionType) {
      case 'short_answer':
      case 'paragraph':
        return TextField(
          key: ValueKey('text_${widget.question.questionId}'),
          controller: widget.textController,
          enabled: effectiveEnabled,
          maxLines: widget.question.questionType == 'paragraph' ? 4 : 1,
          onChanged: (v) {
            // Don't call onTap - it causes unnecessary rebuild
            widget.onAnswerChanged(v);
          },
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: kTextDark,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            hintStyle: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade400,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: kBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: kBorder),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: kAccent, width: 2),
            ),
          ),
        );

      case 'dropdown':
        final selectedId = _selectedOptionId();
        return Column(
          key: ValueKey('dropdown_${widget.question.questionId}'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              key: ValueKey(
                  'dropdown_field_${widget.question.questionId}_${_options.length}'),
              value: selectedId,
              isExpanded: true,
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: kBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: kBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: kAccent, width: 2),
                ),
              ),
              hint: Text(
                'Choose an option',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey,
                ),
              ),
              items: [
                for (final opt in _options)
                  DropdownMenuItem(
                    key: ValueKey('dropdown_item_${opt.id}'),
                    value: opt.id,
                    child: Text(
                      opt.label,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: kTextDark,
                      ),
                    ),
                  ),
              ],
              onChanged: (optId) {
                // Don't call onTap here - it causes unnecessary rebuild
                if (optId == null) {
                  widget.onAnswerChanged(null);
                  return;
                }
                final opt = _options.firstWhere((o) => o.id == optId);
                if (opt.requiresFreeText) {
                  final ctrlKey = '${widget.question.questionId}__${opt.id}';
                  widget.getFreeTextController(ctrlKey);
                  widget.onAnswerChanged({
                    'optionId': opt.id,
                    'value': opt.value,
                    'label': opt.label,
                    'requiresFreeText': true,
                    'freeText': widget.freeTextCtrls[ctrlKey]?.text ?? '',
                  });
                } else {
                  // Always pass full map structure for proper Firestore storage
                  widget.onAnswerChanged({
                    'optionId': opt.id,
                    'value': opt.value,
                    'label': opt.label,
                    'requiresFreeText': false,
                  });
                }
              },
            ),
            const SizedBox(height: 8),
            _maybeFreeTextForSingleChoice(),
          ],
        );

      case 'checkboxes':
        final selected = _selectedCheckboxItems();
        return Column(
          key: ValueKey('checkboxes_${widget.question.questionId}'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final opt in _options) _checkboxRow(opt, selected),
          ],
        );

      case 'multiple_choice':
      default:
        return Column(
          key: ValueKey('multiple_choice_${widget.question.questionId}'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final opt in _options) _radioRow(opt),
            _maybeFreeTextForSingleChoice(),
          ],
        );
    }
  }

  Widget _radioRow(DemographicQuestionOption opt) {
    final selectedId = _selectedOptionId();

    return Padding(
      key: ValueKey('radio_${opt.id}'),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Radio<String>(
              value: opt.id,
              groupValue: selectedId,
              onChanged: (v) {
                if (v == null) return;
                // Don't call onTap - it causes unnecessary rebuild
                if (opt.requiresFreeText) {
                  final ctrlKey = '${widget.question.questionId}__${opt.id}';
                  widget.getFreeTextController(ctrlKey);
                  widget.onAnswerChanged({
                    'optionId': opt.id,
                    'value': opt.value,
                    'label': opt.label,
                    'requiresFreeText': true,
                    'freeText': widget.freeTextCtrls[ctrlKey]?.text ?? '',
                  });
                } else {
                  // Always pass full map structure for proper Firestore storage
                  widget.onAnswerChanged({
                    'optionId': opt.id,
                    'value': opt.value,
                    'label': opt.label,
                    'requiresFreeText': false,
                  });
                }
              },
              activeColor: kAccent,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),
          ),
          Expanded(
            child: Text(
              opt.label,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: kTextDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _checkboxRow(
      DemographicQuestionOption opt, List<Map<String, dynamic>> selected) {
    final isChecked = _isChecked(opt, selected);
    final ctrlKey = '${widget.question.questionId}__${opt.id}';

    if (opt.requiresFreeText) {
      widget.getFreeTextController(ctrlKey);
    }

    return Column(
      key: ValueKey('checkbox_${opt.id}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              SizedBox(
                width: 32,
                child: Checkbox(
                  value: isChecked,
                  onChanged: (v) {
                    // Don't call onTap - it causes unnecessary rebuild
                    final next = List<Map<String, dynamic>>.from(selected);
                    if (v == true) {
                      if (opt.requiresFreeText) {
                        next.add({
                          'optionId': opt.id,
                          'value': opt.value,
                          'label': opt.label,
                          'requiresFreeText': true,
                          'freeText': widget.freeTextCtrls[ctrlKey]?.text ?? '',
                        });
                      } else {
                        next.add({
                          'optionId': opt.id,
                          'value': opt.value,
                          'label': opt.label,
                        });
                      }
                    } else {
                      next.removeWhere((x) {
                        final oid = (x['optionId'] ?? '').toString();
                        if (oid.isNotEmpty) return oid == opt.id;
                        final legacyVal = (x['value'] ?? '').toString();
                        return legacyVal.isNotEmpty && legacyVal == opt.value;
                      });
                    }
                    widget.onAnswerChanged(next);
                  },
                  activeColor: kAccent,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
              ),
              Expanded(
                child: Text(
                  opt.label,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: kTextDark,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (opt.requiresFreeText && isChecked)
          Padding(
            padding: const EdgeInsets.only(left: 32, bottom: 10),
            child: TextField(
              controller: widget.freeTextCtrls[ctrlKey],
              enabled: true,
              decoration: InputDecoration(
                labelText: 'Please specify',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: kBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: kAccent, width: 2),
                ),
              ),
              onChanged: (txt) {
                final next = List<Map<String, dynamic>>.from(selected);
                final idx = next.indexWhere((x) => x['optionId'] == opt.id);
                if (idx >= 0) {
                  next[idx] = {
                    ...next[idx],
                    'optionId': opt.id,
                    'requiresFreeText': true,
                    'freeText': txt,
                  };
                  widget.onAnswerChanged(next);
                }
              },
            ),
          ),
      ],
    );
  }

  Widget _maybeFreeTextForSingleChoice() {
    if (widget.answer is! Map) return const SizedBox.shrink();

    final a = widget.answer as Map;
    if (a['requiresFreeText'] != true) return const SizedBox.shrink();

    final optId = (a['optionId'] ?? '').toString().trim();
    if (optId.isEmpty) return const SizedBox.shrink();

    final ctrlKey = '${widget.question.questionId}__${optId}';
    final ctrl = widget.getFreeTextController(ctrlKey);

    if (ctrl.text.isEmpty && a['freeText'] != null) {
      ctrl.text = a['freeText'].toString();
    }

    return Padding(
      padding: const EdgeInsets.only(left: 32, bottom: 8),
      child: TextField(
        controller: ctrl,
        enabled: true,
        decoration: InputDecoration(
          labelText: 'Please specify',
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: kBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: kAccent, width: 2),
          ),
        ),
        onChanged: (txt) => widget.onAnswerChanged({...a, 'freeText': txt}),
      ),
    );
  }
}
