import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:trax_guest_portal/controller/global_controllers/guest_controllers/guest_session_controller.dart';
import 'package:trax_guest_portal/models/demographic_response_model.dart';
import 'package:trax_guest_portal/models/host_questions.dart';
import 'package:trax_guest_portal/services/cloud_functions_services.dart';

/// Controller for editing demographic responses
class GuestDemographicsEditController extends GetxController {
  final isLoading = false.obs;
  final isSaving = false.obs;

  // Session controller
  final _guestSession = Get.find<GuestSessionController>();
  final CloudFunctionsService _cloud = Get.find<CloudFunctionsService>();

  // 🆕 Guest ID for editing (can be main guest or companion)
  String? _editingGuestId;
  
  // Flag to prevent re-initialization
  bool _isInitialized = false;

  // 🆕 Active question for UI focus
  final activeQuestionId = RxnString();

  // 🆕 Validation tracking
  final validationErrors = <String, String>{}.obs;
  final showValidation = false.obs;
  final validationTrigger = 0.obs;
  String? _firstErrorQuestionId;
  String? get firstErrorQuestionId => _firstErrorQuestionId;

  // 🆕 Text controllers for questions
  final Map<String, TextEditingController> textControllers = {};
  final Map<String, TextEditingController> freeTextControllers = {};

  // Helper to get effective guest ID
  String? get _effectiveGuestId {
    return _editingGuestId ?? _guestSession.effectiveGuestId(_guestSession.guest.value);
  }

  // 🆕 Current response - now gets from session using guestId
  DemographicResponseModel? get demographicsResponse {
    final guestId = _effectiveGuestId;
    if (guestId == null) return null;
    return _guestSession.getDemographicsResponseForGuest(guestId);
  }

  // Demographics questions
  final demographicQuestions = <DemographicQuestion>[].obs;

  // Form answers (map of questionId -> answer)
  final formAnswers = <String, dynamic>{}.obs;

  /// 🆕 Initialize with optional guestId (for companion editing)
  void initialize({String? guestId}) {
    // Check if we're editing a different guest
    final isDifferentGuest = _editingGuestId != null && _editingGuestId != guestId;
    
    // Prevent re-initialization on widget rebuilds for the SAME guest
    if (_isInitialized && !isDifferentGuest) {
      print('⚠️ Controller already initialized for same guest, skipping...');
      return;
    }
    
    // If different guest, clear previous state
    if (isDifferentGuest) {
      print('🔄 Switching to different guest, clearing state...');
      _clearState();
    }
    
    _editingGuestId = guestId;
    _isInitialized = true;
    _loadDemographicsQuestions();
  }
  
  /// Clear all state when switching guests
  void _clearState() {
    demographicQuestions.clear();
    formAnswers.clear();
    isLoading.value = false;
    isSaving.value = false;
  }


  /// Load demographic questions from Firestore
  Future<void> _loadDemographicsQuestions() async {
    try {
      isLoading.value = true;

      // First try to get questionSetId from existing response
      String? questionSetId = demographicsResponse?.demographicQuestionSetId;
      
      // If no response or no questionSetId in response, get from event
      if (questionSetId == null || questionSetId.isEmpty) {
        questionSetId = _guestSession.event.value?.selectedDemographicQuestionSetId;
        print('📋 Using question set from event: $questionSetId');
      }
      
      if (questionSetId == null || questionSetId.isEmpty) {
        print('⚠️ No demographics question set found in response or event');
        return;
      }

      print('📋 Loading questions for set: $questionSetId');

      final response = await _cloud.callBackendAction(
        'getDemographicQuestions',
        payload: <String, dynamic>{'questionSetId': questionSetId},
      );
      final rawQuestions = (response['questions'] as List?) ?? const [];

      demographicQuestions.value = rawQuestions
          .whereType<Map>()
          .map((entry) {
            final data = Map<String, dynamic>.from(entry);
            final id = (data['id'] ?? '').toString();
            final parent = (data['parentQuestionId'] ?? '').toString().trim();
            final trigger = (data['triggerOptionId'] ?? '').toString().trim();

            return DemographicQuestion(
              id: id,
              questionId: (data['questionId'] ?? id).toString(),
              questionSetId: (data['questionSetId'] ?? '').toString(),
              questionText: (data['questionText'] ?? '').toString(),
              questionType: (data['questionType'] ?? 'text').toString(),
              userId: (data['userId'] ?? '').toString(),
              displayOrder: (data['displayOrder'] is num)
                  ? (data['displayOrder'] as num).toInt()
                  : int.tryParse('${data['displayOrder']}') ?? 0,
              isRequired: data['isRequired'] == true,
              isDisabled: data['isDisabled'] == true,
              createdDate: null,
              modifiedDate: null,
              parentQuestionId: parent.isEmpty ? null : parent,
              triggerOptionId: trigger.isEmpty ? null : trigger,
            );
          })
          .toList();

      print('✅ Loaded ${demographicQuestions.length} questions');

      // Initialize form answers from current response
      _initializeFormAnswers();

    } catch (e) {
      print('❌ Error loading demographic questions: $e');
    } finally {
      isLoading.value = false;
    }
  }

  /// Initialize form answers from current response
  void _initializeFormAnswers() {
    if (demographicsResponse == null) return;

    for (final answer in demographicsResponse!.answers) {
      formAnswers[answer.questionId] = answer.answer;
    }

    print('📝 Initialized ${formAnswers.length} form answers');
  }

  /// Update answer for a specific question
  void updateAnswer(String questionId, dynamic answer) {
    formAnswers[questionId] = answer;
    // Clear validation error when answer changes
    validationErrors.remove(questionId);
  }

  /// Save demographics responses
  Future<bool> saveResponses() async {
    if (!_validateForm()) {
      return false;
    }

    try {
      isSaving.value = true;

      // Build answers list - include ALL questions
      final answers = <DemographicAnswer>[];
      for (final question in demographicQuestions) {
        final rawAnswer = formAnswers[question.questionId];
        
        // Format the answer based on question type
        final formattedAnswer = _formatAnswerForFirestore(
          rawAnswer,
          question.questionType,
        );
        
        answers.add(DemographicAnswer(
          questionId: question.questionId,
          questionText: question.questionText,
          type: question.questionType,
          isRequired: question.isRequired,
          answer: formattedAnswer,
        ));
      }

      // Get the effective guest ID
      final guestId = _effectiveGuestId;
      if (guestId == null) {
        print('❌ No guest ID available for saving');
        return false;
      }

      // Get question set ID from response or event
      final questionSetId = demographicsResponse?.demographicQuestionSetId ?? 
                            _guestSession.event.value?.selectedDemographicQuestionSetId;

      DemographicResponseModel updatedResponse;
      
      if (demographicsResponse != null) {
        // Update existing response - use the existing responseId
        print('📝 Updating existing response with ID: ${demographicsResponse!.responseId}');
        updatedResponse = demographicsResponse!.copyWith(
          answers: answers,
        );
      } else {
        // Create new response
        final guest = _guestSession.guest.value;
        final event = _guestSession.event.value;
        final invitationId = _guestSession.currentInvitationId;
        
        updatedResponse = DemographicResponseModel(
          responseId: '', // Will be set by Firestore
          eventId: event?.eventId ?? '',
          guestId: guestId,
          guestEmail: guest?.email ?? '',
          guestName: guest?.name,
          invitationId: invitationId ?? '',
          organisationId: event?.organisationId,
          demographicQuestionSetId: questionSetId,
          answers: answers,
          createdAt: DateTime.now(),
          isCompanion: guest?.isCompanion ?? false,
        );
      }

      // Update in session controller (which will save to Firestore)
      await _guestSession.updateDemographicsResponse(updatedResponse);

      print('✅ Demographics responses saved successfully');
      return true;

    } catch (e) {
      print('❌ Error saving demographics responses: $e');
      return false;
    } finally {
      isSaving.value = false;
    }
  }
  
  /// Format answer based on question type for Firestore storage
  dynamic _formatAnswerForFirestore(dynamic rawAnswer, String questionType) {
    // Handle null or empty cases
    if (rawAnswer == null) {
      // Return appropriate empty value based on type
      switch (questionType) {
        case 'short_answer':
        case 'paragraph':
          return '';
        case 'checkboxes':
          return <Map<String, dynamic>>[];
        case 'dropdown':
        case 'multiple_choice':
          return null;
        default:
          return null;
      }
    }
    
    // For text types, return as string
    if (questionType == 'short_answer' || questionType == 'paragraph') {
      return rawAnswer is String ? rawAnswer : rawAnswer.toString();
    }
    
    // For dropdown/multiple_choice, ensure proper map structure
    if (questionType == 'dropdown' || questionType == 'multiple_choice') {
      if (rawAnswer is Map) {
        return {
          'optionId': rawAnswer['optionId'] ?? '',
          'value': rawAnswer['value'] ?? '',
          'label': rawAnswer['label'] ?? rawAnswer['text'] ?? '',
          'requiresFreeText': rawAnswer['requiresFreeText'] ?? false,
          if (rawAnswer['freeText'] != null && rawAnswer['freeText'].toString().isNotEmpty)
            'freeText': rawAnswer['freeText'],
        };
      }
      // If answer is a String (optionId only - legacy), return null
      // The widget should now always pass a full map
      return null;
    }
    
    // For checkboxes, ensure proper list of maps structure
    if (questionType == 'checkboxes') {
      if (rawAnswer is List) {
        return rawAnswer.map((item) {
          if (item is Map) {
            return {
              'optionId': item['optionId'] ?? '',
              'value': item['value'] ?? '',
              'label': item['label'] ?? item['text'] ?? '',
              'requiresFreeText': item['requiresFreeText'] ?? false,
              if (item['freeText'] != null && item['freeText'].toString().isNotEmpty)
                'freeText': item['freeText'],
            };
          }
          return item;
        }).toList();
      }
      return <Map<String, dynamic>>[];
    }
    
    return rawAnswer;
  }

  /// Set active question
  void setActiveQuestion(String questionId) {
    activeQuestionId.value = questionId;
  }

  /// Get text controller for a question
  TextEditingController getTextController(String questionId) {
    if (!textControllers.containsKey(questionId)) {
      final answer = formAnswers[questionId];
      final initialText = answer is String ? answer : '';
      textControllers[questionId] = TextEditingController(text: initialText);
    }
    return textControllers[questionId]!;
  }

  /// Get free text controller for an option
  TextEditingController getFreeTextController(String key) {
    if (!freeTextControllers.containsKey(key)) {
      freeTextControllers[key] = TextEditingController();
    }
    return freeTextControllers[key]!;
  }

  /// Validate form before saving with detailed error messages
  bool _validateForm() {
    validationErrors.clear();
    _firstErrorQuestionId = null;
    showValidation.value = true;
    
    bool isValid = true;

    for (final question in demographicQuestions) {
      if (question.isRequired) {
        final answer = formAnswers[question.questionId];
        String? error;

        if (answer == null) {
          error = 'This field is required';
        } else if (answer is String && answer.trim().isEmpty) {
          error = 'This field is required';
        } else if (answer is List && answer.isEmpty) {
          error = 'Please select at least one option';
        } else if (answer is Map) {
          // Check if requiresFreeText and freeText is empty
          if (answer['requiresFreeText'] == true) {
            final freeText = answer['freeText']?.toString().trim() ?? '';
            if (freeText.isEmpty) {
              error = 'Please provide additional details';
            }
          }
        }

        if (error != null) {
          validationErrors[question.questionId] = error;
          if (_firstErrorQuestionId == null) {
            _firstErrorQuestionId = question.questionId;
          }
          isValid = false;
        }
      }
    }

    if (!isValid) {
      validationTrigger.value++;
    }

    return isValid;
  }

  /// Cancel editing and go back
  void cancel(BuildContext context) {
    context.pop();
  }
  
  @override
  void onClose() {
    // Dispose all controllers
    for (var controller in textControllers.values) {
      controller.dispose();
    }
    for (var controller in freeTextControllers.values) {
      controller.dispose();
    }
    textControllers.clear();
    freeTextControllers.clear();
    
    // Clear state when controller is disposed
    _clearState();
    _isInitialized = false;
    _editingGuestId = null;
    super.onClose();
  }
}
