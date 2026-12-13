import 'package:flutter_test/flutter_test.dart';
import 'package:tropica_guide/services/ai_evaluator.dart';

void main() {
  test('Test T6: Baseline planner achieves 100% feasible-plan rate across 10 synthetic trips', () {
    final summary = AiEvaluator.evaluateBaselineAcrossFixtures();

    expect(summary.totalTrips, 10);
    expect(summary.feasiblePlanRate, 1.0);
    expect(summary.avgCoverage, greaterThan(0));
  });
}
