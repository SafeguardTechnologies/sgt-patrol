import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/theme.dart';
import '../providers/gemini_provider.dart';
import '../providers/detection_provider.dart';
import '../models/threat_fusion_engine.dart';

class IntelligenceScreen extends StatefulWidget {
  const IntelligenceScreen({super.key});

  @override
  State<IntelligenceScreen> createState() => _IntelligenceScreenState();
}

class _IntelligenceScreenState extends State<IntelligenceScreen> {
  static const _intelUrl = 'http://localhost:8766/intelligence';
  static const _missionUrl = 'http://localhost:8766/mission_data';

  Timer? _timer;
  Timer? _tick;

  Map<String, dynamic>? _report;
  Map<String, dynamic>? _mission;

  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _load());
    // Drives the "seconds since last AI assessment" readout so the AI CORE
    // strip decays visibly if Gemini stops sending.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  Future<Map<String, dynamic>?> _get(String url) async {
    final client = HttpClient();
    try {
      final request = await client.getUrl(Uri.parse(url));
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();

      if (response.statusCode != 200) {
        throw Exception('Server returned ${response.statusCode}');
      }

      final decoded = jsonDecode(body);
      if (decoded is! Map) {
        throw Exception('Invalid response');
      }
      return Map<String, dynamic>.from(decoded);
    } finally {
      client.close();
    }
  }

  Future<void> _load() async {
    try {
      final report = await _get(_intelUrl);

      // mission_data is additive. An older intelligence_server.py that does
      // not expose it must not break the rest of the screen.
      Map<String, dynamic>? mission;
      try {
        mission = await _get(_missionUrl);
      } catch (_) {
        mission = null;
      }

      if (!mounted) return;
      setState(() {
        _report = report;
        _mission = mission;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Intelligence API unavailable';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final gemini = context.watch<GeminiProvider>();
    final detection = context.watch<DetectionProvider>();

    final report = _report;
    final behavioural = report?['behavioural'] as Map<String, dynamic>? ?? {};
    final hotspots = (report?['hotspots'] as List?)?.cast<Map>() ?? const [];
    final episodes = (report?['top_episodes'] as List?)?.cast<Map>() ?? const [];
    final counts =
        (report?['class_counts'] as Map?)?.cast<String, dynamic>() ?? const {};

    final assessmentAge = gemini.lastUpdate == null
        ? null
        : DateTime.now().difference(gemini.lastUpdate!).inSeconds;

    final assessmentFresh = assessmentAge != null && assessmentAge <= 10;

    // Fused across AlertEngine/detector-side signals (loitering,
    // relationship-engine following/pursuit) AND Gemini's own scene
    // assessment — escalates on corroboration between independent
    // sources rather than any one source alone. See
    // models/threat_fusion_engine.dart.
    final recommendation = ThreatFusionEngine.evaluate(
      gemini: gemini,
      detection: detection,
    );

    return Scaffold(
      backgroundColor: SGTColors.navyDeep,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          color: SGTColors.blueMuted,
          backgroundColor: SGTColors.surface,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'INCIDENT INTELLIGENCE',
                          style: TextStyle(
                            fontSize: 12,
                            letterSpacing: 1.6,
                            fontWeight: FontWeight.w600,
                            color: SGTColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Live AI assessment and captured mission data',
                          style: TextStyle(
                            fontSize: 10,
                            color: SGTColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _LivePill(
                    live: gemini.isConnected && assessmentFresh,
                    label: gemini.isConnected
                        ? (assessmentFresh ? 'AI LIVE' : 'AI STALE')
                        : 'AI OFFLINE',
                  ),
                  IconButton(
                    onPressed: _load,
                    icon: const Icon(Icons.refresh_outlined, size: 18),
                    color: SGTColors.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              _AiCoreStrip(
                perceiveActive: detection.isConnected,
                perceiveLabel:
                    detection.isConnected ? 'feed live' : 'no feed',
                analyseActive: detection.isConnected,
                analyseLabel:
                    '${gemini.peopleCount + gemini.vehicleCount} objects',
                assessActive: assessmentFresh,
                assessLabel: assessmentAge == null
                    ? 'waiting'
                    : '${assessmentAge}s ago',
                respondActive: gemini.lastUpdate != null,
                respondLabel: recommendation.short,
              ),
              const SizedBox(height: 14),

              _SceneAssessmentCard(
                gemini: gemini,
                fresh: assessmentFresh,
              ),
              const SizedBox(height: 12),

              _RecommendationCard(recommendation: recommendation),
              const SizedBox(height: 18),

              const _SectionTitle(
                title: 'MISSION DATA CAPTURED',
                subtitle: 'What this mission writes to the operational record',
              ),
              const SizedBox(height: 10),
              _MissionDataCard(mission: _mission),
              const SizedBox(height: 18),

              const _SectionTitle(
                title: 'AI LEARNING LOOP',
                subtitle: 'Operating today, and what it feeds next',
              ),
              const SizedBox(height: 10),
              _LearningLoopCard(mission: _mission),
              const SizedBox(height: 22),

              Container(height: 0.5, color: SGTColors.border),
              const SizedBox(height: 18),

              const _SectionTitle(
                title: 'HISTORICAL BEHAVIOURAL INTELLIGENCE',
                subtitle: 'Patrol activity patterns across the site',
              ),
              const SizedBox(height: 12),

              if (_error != null)
                const _StatusCard(
                  title: 'INTELLIGENCE OFFLINE',
                  body:
                      'Start intelligence_server.py while the detector is running.',
                  icon: Icons.cloud_off_outlined,
                ),

              if (_loading && report == null)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),

              if (report != null) ...[
                _AssessmentCard(
                  status: '${behavioural['site_status'] ?? 'UNKNOWN'}',
                  summary:
                      '${report['intelligence_summary'] ?? 'No summary available.'}',
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        label: 'LOITERING',
                        value: '${behavioural['loitering_events'] ?? 0}',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MetricCard(
                        label: 'AVG RISK',
                        value: '${behavioural['average_risk'] ?? 0}',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MetricCard(
                        label: 'PEAK RISK',
                        value: '${behavioural['maximum_risk'] ?? 0}',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                const _SectionTitle(
                  title: 'RECURRING HOTSPOTS',
                  subtitle: 'Repeated behavioural activity',
                ),
                const SizedBox(height: 10),

                if (hotspots.isEmpty)
                  const _EmptyCard(text: 'No recurring hotspots identified.')
                else
                  ...hotspots.take(5).toList().asMap().entries.map(
                    (entry) {
                      final index = entry.key + 1;
                      final h = entry.value;
                      return _HotspotCard(index: index, hotspot: h);
                    },
                  ),

                const SizedBox(height: 18),

                const _SectionTitle(
                  title: 'TOP EPISODES',
                  subtitle: 'Highest behavioural severity',
                ),
                const SizedBox(height: 10),

                if (episodes.isEmpty)
                  const _EmptyCard(text: 'No behavioural episodes identified.')
                else
                  ...episodes.take(5).toList().asMap().entries.map(
                    (entry) {
                      final index = entry.key + 1;
                      return _EpisodeCard(
                        index: index,
                        episode: entry.value,
                      );
                    },
                  ),

                const SizedBox(height: 18),

                const _SectionTitle(
                  title: 'DETECTION MIX',
                  subtitle: 'Events recorded in the patrol log',
                ),
                const SizedBox(height: 10),
                _DetectionMix(counts: counts),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Fused-recommendation colour mapping
// ---------------------------------------------------------------------------
//
// ThreatFusionEngine (models/threat_fusion_engine.dart) is plain Dart with
// no Flutter dependency, so the level -> Color mapping lives here instead,
// same separation the old _Recommendation/_recommend() pair didn't have
// (colour was baked into the model there). Kept as a top-level function
// rather than an extension so this file doesn't need to re-export a
// Flutter-aware extension on a model class other files also import.

Color _fusedLevelColor(FusedThreatLevel level) {
  switch (level) {
    case FusedThreatLevel.escalate:
      return SGTColors.danger;
    case FusedThreatLevel.verify:
    case FusedThreatLevel.watch:
      return SGTColors.warning;
    case FusedThreatLevel.observe:
      return SGTColors.blueMuted;
    case FusedThreatLevel.standby:
      return SGTColors.textSecondary;
  }
}

class _LivePill extends StatelessWidget {
  final bool live;
  final String label;

  const _LivePill({required this.live, required this.label});

  @override
  Widget build(BuildContext context) {
    final color = live ? SGTColors.online : SGTColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: live ? SGTColors.onlineBg : SGTColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color, width: 0.6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 8,
          letterSpacing: 1.0,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _AiCoreStrip extends StatelessWidget {
  final bool perceiveActive;
  final String perceiveLabel;
  final bool analyseActive;
  final String analyseLabel;
  final bool assessActive;
  final String assessLabel;
  final bool respondActive;
  final String respondLabel;

  const _AiCoreStrip({
    required this.perceiveActive,
    required this.perceiveLabel,
    required this.analyseActive,
    required this.analyseLabel,
    required this.assessActive,
    required this.assessLabel,
    required this.respondActive,
    required this.respondLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SGTColors.surface,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: SGTColors.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.psychology_outlined,
                  size: 15, color: SGTColors.blueMuted),
              SizedBox(width: 7),
              Text(
                'AI CORE',
                style: TextStyle(
                  fontSize: 9,
                  letterSpacing: 1.2,
                  color: SGTColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              _CoreStage(
                name: 'PERCEIVE',
                detail: perceiveLabel,
                active: perceiveActive,
              ),
              const _CoreArrow(),
              _CoreStage(
                name: 'ANALYSE',
                detail: analyseLabel,
                active: analyseActive,
              ),
              const _CoreArrow(),
              _CoreStage(
                name: 'ASSESS',
                detail: assessLabel,
                active: assessActive,
              ),
              const _CoreArrow(),
              _CoreStage(
                name: 'RESPOND',
                detail: respondLabel,
                active: respondActive,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CoreStage extends StatelessWidget {
  final String name;
  final String detail;
  final bool active;

  const _CoreStage({
    required this.name,
    required this.detail,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? SGTColors.online : SGTColors.textMuted;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        decoration: BoxDecoration(
          color: active ? SGTColors.onlineBg : SGTColors.navyLight,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: active ? SGTColors.online : SGTColors.border,
            width: 0.5,
          ),
        ),
        child: Column(
          children: [
            Text(
              name,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 8,
                letterSpacing: 0.7,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              detail,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 8,
                color: SGTColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoreArrow extends StatelessWidget {
  const _CoreArrow();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 3),
      child: Icon(
        Icons.chevron_right,
        size: 13,
        color: SGTColors.textMuted,
      ),
    );
  }
}

class _SceneAssessmentCard extends StatelessWidget {
  final GeminiProvider gemini;
  final bool fresh;

  const _SceneAssessmentCard({required this.gemini, required this.fresh});

  @override
  Widget build(BuildContext context) {
    final people = gemini.peopleCount;
    final vehicles = gemini.vehicleCount;

    // Absence is a finding, not an empty slot. These strings are the whole
    // reason the one-person demo reads as honest rather than thin.
    final secondary = (gemini.concern == 'NONE')
        ? 'None detected'
        : gemini.concern.replaceAll('_', ' ');
    final secondaryColor =
        gemini.concern == 'NONE' ? SGTColors.online : SGTColors.warning;

    final interaction = people < 2
        ? 'None, subject alone in frame'
        : gemini.interaction.replaceAll('_', ' ');

    final riskColor = gemini.riskLevel == 'HIGH'
        ? SGTColors.danger
        : gemini.riskLevel == 'MEDIUM'
            ? SGTColors.warning
            : SGTColors.online;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SGTColors.surface,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: SGTColors.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'AI SCENE ASSESSMENT',
                style: TextStyle(
                  fontSize: 9,
                  letterSpacing: 1.2,
                  color: SGTColors.textMuted,
                ),
              ),
              const Spacer(),
              Text(
                'CONFIDENCE ${(gemini.confidence * 100).round()}%',
                style: const TextStyle(
                  fontSize: 8,
                  letterSpacing: 0.8,
                  color: SGTColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MetricCard(label: 'PEOPLE', value: '$people'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricCard(label: 'VEHICLES', value: '$vehicles'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricCard(
                  label: 'RISK',
                  value: gemini.riskLevel,
                  valueColor: riskColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Row(label: 'Activity', value: gemini.activityLevel),
          _Row(
            label: 'Secondary threat',
            value: secondary,
            valueColor: secondaryColor,
          ),
          _Row(label: 'Interaction', value: interaction),
          const SizedBox(height: 10),
          Container(height: 0.5, color: SGTColors.border),
          const SizedBox(height: 10),
          Text(
            fresh
                ? gemini.summary
                : '${gemini.summary}  (last received assessment)',
            style: const TextStyle(
              fontSize: 11,
              height: 1.45,
              color: SGTColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _Row({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 9,
              color: SGTColors.textMuted,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 10,
                color: valueColor ?? SGTColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  final FusedRecommendation recommendation;

  const _RecommendationCard({required this.recommendation});

  @override
  Widget build(BuildContext context) {
    final color = _fusedLevelColor(recommendation.level);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SGTColors.surfaceRaised,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome_outlined,
                size: 15,
                color: color,
              ),
              const SizedBox(width: 7),
              const Text(
                'AI RECOMMENDATION',
                style: TextStyle(
                  fontSize: 9,
                  letterSpacing: 1.2,
                  color: SGTColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            recommendation.headline,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            recommendation.detail,
            style: const TextStyle(
              fontSize: 10,
              height: 1.4,
              color: SGTColors.textSecondary,
            ),
          ),
          if (recommendation.corroboratingSources.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: recommendation.corroboratingSources
                  .map((s) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: SGTColors.navyLight,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: SGTColors.border, width: 0.5),
                        ),
                        child: Text(
                          s.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 7,
                            letterSpacing: 0.6,
                            color: SGTColors.textSecondary,
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _MissionDataCard extends StatelessWidget {
  final Map<String, dynamic>? mission;

  const _MissionDataCard({required this.mission});

  @override
  Widget build(BuildContext context) {
    final m = mission;

    final total = m?['total_events'];
    final labelled = m?['labelled_events'];
    final classes = m?['distinct_classes'];
    final spanHours = m?['span_hours'];
    final dbSize = m?['db_size_mb'];
    final aiAssessments = m?['ai_assessment_count'];
    final relationshipEvents = m?['relationship_event_count'];
    final plateMatches = m?['stolen_vehicle_match_count'];

    final persisted = (m?['persisted'] as List?)?.cast<String>() ?? const [];
    final notPersisted =
        (m?['not_persisted'] as List?)?.cast<String>() ?? const [];

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: SGTColors.surface,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: SGTColors.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PERSISTED',
            style: TextStyle(
              fontSize: 8,
              letterSpacing: 1.0,
              color: SGTColors.online,
            ),
          ),
          const SizedBox(height: 7),
          if (m == null)
            const Text(
              'Mission data endpoint unavailable. Start intelligence_server.py.',
              style: TextStyle(fontSize: 9, color: SGTColors.textMuted),
            )
          else ...[
            _Row(
              label: 'Detection events',
              value: '$total logged',
            ),
            _Row(
              label: 'Operator-labelled',
              value: '$labelled of $total',
            ),
            _Row(
              label: 'Object classes',
              value: '$classes distinct',
            ),
            _Row(
              label: 'Record span',
              value: '$spanHours hours',
            ),
            _Row(
              label: 'Database on disk',
              value: '$dbSize MB',
            ),
            if (aiAssessments != null)
              _Row(
                label: 'AI scene assessments',
                value: '$aiAssessments logged',
              ),
            if (relationshipEvents != null && (relationshipEvents as int) > 0)
              _Row(
                label: 'Relationship events',
                value: '$relationshipEvents logged',
              ),
            if (plateMatches != null && (plateMatches as int) > 0)
              _Row(
                label: 'Stolen vehicle matches',
                value: '$plateMatches logged',
                valueColor: SGTColors.danger,
              ),
          ],
          const SizedBox(height: 12),
          Container(height: 0.5, color: SGTColors.border),
          const SizedBox(height: 10),
          const Text(
            'NOT YET PERSISTED',
            style: TextStyle(
              fontSize: 8,
              letterSpacing: 1.0,
              color: SGTColors.textMuted,
            ),
          ),
          const SizedBox(height: 7),
          if (notPersisted.isEmpty)
            const _Row(
              label: 'Nothing outstanding',
              value: '',
              valueColor: SGTColors.textMuted,
            )
          else
            ...notPersisted.map(
              (item) => _Row(
                label: item,
                value: 'live only',
                valueColor: SGTColors.textMuted,
              ),
            ),
          const _Row(
            label: 'Video',
            value: 'streamed, not recorded',
            valueColor: SGTColors.textMuted,
          ),
        ],
      ),
    );
  }
}

class _LearningLoopCard extends StatelessWidget {
  final Map<String, dynamic>? mission;

  const _LearningLoopCard({required this.mission});

  @override
  Widget build(BuildContext context) {
    final labelled = mission?['labelled_events'];
    final total = mission?['total_events'];
    final rate = mission?['label_rate_pct'];

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: SGTColors.surface,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: SGTColors.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              _LoopChip(label: 'MISSION', active: true),
              _LoopChip(label: 'DATA', active: true),
              _LoopChip(label: 'VALIDATION', active: true),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: const [
              _LoopChip(label: 'LABELLED', active: false),
              _LoopChip(label: 'MODEL DEV', active: false),
              _LoopChip(label: 'BETTER INTEL', active: false),
            ],
          ),
          const SizedBox(height: 11),
          if (mission != null)
            Text(
              'Operator verdicts recorded against $labelled of $total events '
              '($rate%). Every verdict is a training label captured by '
              'operating, not by annotation.',
              style: const TextStyle(
                fontSize: 10,
                height: 1.45,
                color: SGTColors.textSecondary,
              ),
            ),
          const SizedBox(height: 7),
          const Text(
            'Solid stages are operating today. Muted stages are roadmap.',
            style: TextStyle(fontSize: 9, color: SGTColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _LoopChip extends StatelessWidget {
  final String label;
  final bool active;

  const _LoopChip({required this.label, required this.active});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: active ? SGTColors.navy : SGTColors.navyLight,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: active ? SGTColors.blueMuted : SGTColors.border,
            width: 0.5,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 8,
            letterSpacing: 0.7,
            fontWeight: FontWeight.w600,
            color: active ? SGTColors.textPrimary : SGTColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _AssessmentCard extends StatelessWidget {
  final String status;
  final String summary;

  const _AssessmentCard({
    required this.status,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    final isElevated = status == 'ELEVATED' || status == 'HIGH';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SGTColors.surface,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: isElevated ? SGTColors.warning : SGTColors.border,
          width: 0.6,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.shield_outlined,
                size: 17,
                color: isElevated ? SGTColors.warning : SGTColors.online,
              ),
              const SizedBox(width: 8),
              const Text(
                'SITE ASSESSMENT',
                style: TextStyle(
                  fontSize: 9,
                  letterSpacing: 1.2,
                  color: SGTColors.textMuted,
                ),
              ),
              const Spacer(),
              Text(
                status,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: isElevated ? SGTColors.warning : SGTColors.online,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            summary,
            style: const TextStyle(
              fontSize: 11,
              height: 1.45,
              color: SGTColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _MetricCard({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
      decoration: BoxDecoration(
        color: SGTColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: SGTColors.border, width: 0.5),
      ),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: valueColor ?? SGTColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 8,
              letterSpacing: 1.0,
              color: SGTColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionTitle({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 10,
            letterSpacing: 1.4,
            color: SGTColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 9,
            color: SGTColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _HotspotCard extends StatelessWidget {
  final int index;
  final Map hotspot;

  const _HotspotCard({
    required this.index,
    required this.hotspot,
  });

  @override
  Widget build(BuildContext context) {
    final level = '${hotspot['level'] ?? 'LOW'}';
    final color = level == 'HIGH'
        ? SGTColors.danger
        : level == 'ELEVATED'
            ? SGTColors.warning
            : SGTColors.blueMuted;

    final centre = hotspot['approx_center_px'];
    final location = centre is List && centre.length >= 2
        ? '(${centre[0]}, ${centre[1]})'
        : 'Unknown';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: SGTColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: SGTColors.border, width: 0.5),
      ),
      child: Row(
        children: [
          Text(
            '#$index',
            style: const TextStyle(
              fontSize: 10,
              color: SGTColors.textMuted,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$level HOTSPOT',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: color,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${hotspot['events'] ?? 0} events  •  avg ${hotspot['average_risk'] ?? 0}  •  peak ${hotspot['peak_risk'] ?? 0}',
                  style: const TextStyle(
                    fontSize: 9,
                    color: SGTColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            location,
            style: const TextStyle(
              fontSize: 8,
              color: SGTColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _EpisodeCard extends StatelessWidget {
  final int index;
  final Map episode;

  const _EpisodeCard({
    required this.index,
    required this.episode,
  });

  @override
  Widget build(BuildContext context) {
    final level = '${episode['level'] ?? 'LOW'}';
    final color = level == 'HIGH'
        ? SGTColors.danger
        : level == 'ELEVATED'
            ? SGTColors.warning
            : SGTColors.blueMuted;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: SGTColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: SGTColors.border, width: 0.5),
      ),
      child: Row(
        children: [
          Text(
            '#$index',
            style: const TextStyle(
              fontSize: 10,
              color: SGTColors.textMuted,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$level  •  ${episode['events'] ?? 0} events  •  ${episode['duration_s'] ?? 0}s  •  peak ${episode['peak_risk'] ?? 0}',
              style: TextStyle(
                fontSize: 9,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetectionMix extends StatelessWidget {
  final Map<String, dynamic> counts;

  const _DetectionMix({required this.counts});

  @override
  Widget build(BuildContext context) {
    final entries = counts.entries.toList()
      ..sort((a, b) => (b.value as num).compareTo(a.value as num));

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SGTColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: SGTColors.border, width: 0.5),
      ),
      child: Column(
        children: entries.take(7).map((entry) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    entry.key.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 8,
                      letterSpacing: 0.8,
                      color: SGTColors.textSecondary,
                    ),
                  ),
                ),
                Text(
                  '${entry.value}',
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: SGTColors.textPrimary,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final String title;
  final String body;
  final IconData icon;

  const _StatusCard({
    required this.title,
    required this.body,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SGTColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: SGTColors.border, width: 0.5),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: SGTColors.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 9,
                    letterSpacing: 1.0,
                    color: SGTColors.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 9,
                    color: SGTColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final String text;

  const _EmptyCard({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SGTColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: SGTColors.border, width: 0.5),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 9,
          color: SGTColors.textMuted,
        ),
      ),
    );
  }
}
