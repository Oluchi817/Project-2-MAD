import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';

import '../models/ai_suggestion_model.dart';
import '../models/itinerary_item.dart';

class GeminiAiService {
  /// Privacy boundary: strips UIDs, emails, and user names before calling Gemini
  Map<String, dynamic> buildRedactedPayload({
    required List<ItineraryItem> items,
    required double maxBudget,
    required String weatherSummary,
    required String goal,
  }) {
    return {
      'goal': goal,
      'maxBudget': maxBudget,
      'weather': weatherSummary,
      'items': items
          .map(
            (i) => {
              'id': i.id,
              'title': i.title,
              'startMinutes': i.startMinutes,
              'durationMinutes': i.durationMinutes,
              'cost': i.cost,
            },
          )
          .toList(),
    };
  }

  Future<List<AiSuggestionPlan>> generatePlans({
    required List<ItineraryItem> items,
    required double maxBudget,
    required String weatherSummary,
    required String goal,
  }) async {
    final model = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-2.5-flash',
    );
    final redacted = buildRedactedPayload(
      items: items,
      maxBudget: maxBudget,
      weatherSummary: weatherSummary,
      goal: goal,
    );

    final prompt =
        '''
You are a travel itinerary optimizer. Given this anonymized trip JSON:
${jsonEncode(redacted)}
Return ONLY valid JSON array with 3 plans (plan_a, plan_b, plan_c). Each object must have:
"id", "label", "itemIds" (array of strings), "packingAdditions" (array of strings), "totalCost" (number), "activityCount" (int), "rationale" (string).
''';

    final response = await model
        .generateContent([Content.text(prompt)])
        .timeout(const Duration(seconds: 12));

    final text = response.text ?? '[]';
    final cleanJson = text
        .replaceAll('```json', '')
        .replaceAll('```', '')
        .trim();
    final List<dynamic> decoded = jsonDecode(cleanJson);

    return decoded
        .map(
          (e) => AiSuggestionPlan.fromMap(
            Map<String, dynamic>.from(e),
            e['id'] ?? 'plan_a',
          ),
        )
        .toList();
  }
}
