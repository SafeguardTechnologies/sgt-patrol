// lib/models/threat_fusion_engine.dart
//
// Combines the three intelligence sources that currently run in complete
// isolation from each other:
//   1. AlertEngine (zone/time rules on raw detections, incl. loitering
//      and the new relationship_events from detector.py, patch 01)
//   2. GeminiProvider (per-frame semantic scene assessment)
//   3. DetectionProvider's active alerts (what's actually on screen now)
//
// This REPLACES intelligence_screen.dart's standalone `_recommend()`
// function, which only ever looked at GeminiProvider in isolation. The
// core idea: corroboration across independent sources is stronger signal
// than any one source alone, and that correlation currently has nowhere
// to happen in the codebase.
//
// This is a plain Dart model class — no Flutter/Provider dependency — so
// it's trivially unit-testable. Wire it in intelligence_screen.dart by
// constructing one each build() from the three watched providers, same
// place the old _recommend(gemini) call was.

import '../providers/gemini_provider.dart';
import '../providers/detection_provider.dart';

enum FusedThreatLevel { standby, observe, watch, verify, escalate }

class FusedRecommendation {
  final FusedThreatLevel level;
  final String short;       // for the AI CORE strip's RESPOND stage
  final String headline;
  final String detail;
  final List<String> corroboratingSources; // e.g. ["Gemini", "Relationship engine"]

  const FusedRecommendation({
    required this.level,
    required this.short,
    required this.headline,
    required this.detail,
    required this.corroboratingSources,
  });
}

class ThreatFusionEngine {
  /// Evaluate all three sources together. Deliberately conservative: two
  /// independent sources agreeing is what moves this to `escalate` or
  /// `verify` — a single source firing alone behaves the same as today
  /// (Gemini-only or AlertEngine-only), it just never OVER-escalates on
  /// its own say-so alone unless that source is already safety-critical
  /// (panic, fire, red-zone — those still bypass everything, same as
  /// AlertEngine's own rule).
  static FusedRecommendation evaluate({
    required GeminiProvider gemini,
    required DetectionProvider detection,
  }) {
    final geminiConcern = gemini.lastUpdate != null &&
        gemini.concern != 'NONE' &&
        gemini.concern != 'UNKNOWN';
    final geminiHighRisk = gemini.riskLevel == 'HIGH';

    final hasCriticalAlert = detection.hasCritical;
    final hasRelationshipAlert = detection.activeAlerts.any(
      (a) => a.className == 'behaviour' &&
          (a.label.contains('PURSUIT') || a.label.contains('FOLLOWING')),
    );
    final hasLoiteringAlert = detection.activeAlerts.any(
      (a) => a.className == 'loitering',
    );

    // Safety-critical detector-side signals always win, regardless of
    // what Gemini thinks — mirrors AlertEngine's own rule that scenario
    // triggers (panic/fire/red-zone) are never softened.
    if (hasCriticalAlert) {
      return const FusedRecommendation(
        level: FusedThreatLevel.escalate,
        short: 'escalate',
        headline: 'Critical alert active',
        detail: 'A critical-tier detector alert is active. Operator '
            'confirmation required before dispatch.',
        corroboratingSources: ['Detection pipeline'],
      );
    }

    // Two independent sources agreeing — this is the actual fusion step
    // that didn't exist before.
    final sources = <String>[];
    if (hasRelationshipAlert) sources.add('Relationship engine');
    if (geminiConcern || geminiHighRisk) sources.add('Gemini');
    if (hasLoiteringAlert) sources.add('Loitering tracker');

    if (sources.length >= 2) {
      return FusedRecommendation(
        level: FusedThreatLevel.escalate,
        short: 'escalate',
        headline: 'Multiple independent signals agree',
        detail:
            '${sources.join(" and ")} independently flagged this scene. '
            'Corroborated signals — recommend escalation over either '
            'source alone.',
        corroboratingSources: sources,
      );
    }

    if (sources.length == 1) {
      return FusedRecommendation(
        level: FusedThreatLevel.verify,
        short: 'verify',
        headline: '${sources.first} flagged this scene',
        detail: 'Single-source signal — no independent corroboration yet. '
            'Review feed before escalating.',
        corroboratingSources: sources,
      );
    }

    if (gemini.lastUpdate == null) {
      return const FusedRecommendation(
        level: FusedThreatLevel.standby,
        short: 'standby',
        headline: 'Awaiting first AI assessment',
        detail: 'No scene assessment has been received yet.',
        corroboratingSources: [],
      );
    }

    if (gemini.peopleCount >= 2) {
      return const FusedRecommendation(
        level: FusedThreatLevel.watch,
        short: 'watch',
        headline: 'Multiple people in frame',
        detail: 'More than one person visible. No corroborating pattern '
            'signal yet — maintain overwatch.',
        corroboratingSources: ['Gemini'],
      );
    }

    return const FusedRecommendation(
      level: FusedThreatLevel.observe,
      short: 'observe',
      headline: 'Continue aerial observation',
      detail: 'No escalation trigger present across any source.',
      corroboratingSources: [],
    );
  }
}