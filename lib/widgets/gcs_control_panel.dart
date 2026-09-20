import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/theme.dart';
import '../providers/gcs_client_provider.dart';

class GcsControlPanel extends StatefulWidget {
  const GcsControlPanel({super.key});

  @override
  State<GcsControlPanel> createState() => _GcsControlPanelState();
}

class _GcsControlPanelState extends State<GcsControlPanel> {
  final _altController = TextEditingController(text: '20');
  final _headingController = TextEditingController(text: '0');
  final _motorController = TextEditingController(text: '0');
  final _throttleController = TextEditingController(text: '8');

  bool _busy = false;

  @override
  void dispose() {
    _altController.dispose();
    _headingController.dispose();
    _motorController.dispose();
    _throttleController.dispose();
    super.dispose();
  }

  Future<void> _run(Future<String?> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    final err = await action();
    if (mounted) {
      setState(() => _busy = false);
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err), backgroundColor: SGTColors.surfaceRaised),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final gcs = context.watch<GcsClientProvider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'GCS HARDWARE LINK',
          style: TextStyle(
            fontFamily: 'Google Sans',
            fontSize: 9,
            color: SGTColors.textMuted,
            letterSpacing: 1.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),

        _TelemetryGrid(gcs: gcs),
        const SizedBox(height: 10),
        _LinkHealthRow(gcs: gcs),
        const SizedBox(height: 12),

        if (!gcs.isGateOpen)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: SGTColors.surfaceRaised,
              border: Border.all(color: SGTColors.textPrimary, width: 1),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, size: 15, color: SGTColors.danger),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'SAFETY GATE BLOCKED: ${gcs.gateReason?.toUpperCase() ?? "DISARMED / UNKNOWN"}',
                    style: const TextStyle(
                      fontFamily: 'Google Sans',
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: SGTColors.danger,
                    ),
                  ),
                ),
              ],
            ),
          ),

        const Text(
          'FLIGHT RECOVERY / DIRECT OVERRIDE',
          style: TextStyle(
            fontFamily: 'Google Sans',
            fontSize: 9,
            color: SGTColors.textMuted,
            letterSpacing: 1.0,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _ModeChip(
              label: 'RTL',
              danger: true,
              busy: _busy,
              onTap: () => _run(() => gcs.setMode('RTL')),
            ),
            _ModeChip(
              label: 'LAND',
              danger: true,
              busy: _busy,
              onTap: () => _run(() => gcs.setMode('LAND')),
            ),
            _ModeChip(
              label: 'BRAKE',
              busy: _busy,
              onTap: () => _run(() => gcs.setMode('BRAKE')),
            ),
            _ModeChip(
              label: 'LOITER',
              busy: _busy,
              onTap: () => _run(() => gcs.setMode('LOITER')),
            ),
            _ModeChip(
              label: 'ALT HOLD',
              busy: _busy,
              onTap: () => _run(() => gcs.setMode('ALT_HOLD')),
            ),
          ],
        ),
        const SizedBox(height: 14),

        const Text(
          'ACTUATORS / GROUND CHECK',
          style: TextStyle(
            fontFamily: 'Google Sans',
            fontSize: 9,
            color: SGTColors.textMuted,
            letterSpacing: 1.0,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _ActionChip(
                label: gcs.armed ? 'DISARM MOTORS' : 'ARM MOTORS',
                enabled: !_busy && gcs.serverReachable,
                onTap: () => _run(() => gcs.armed ? gcs.disarm() : gcs.arm()),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ActionChip(
                label: 'TAKEOFF (20M)',
                enabled: !_busy && gcs.serverReachable && gcs.armed,
                onTap: () => _run(() => gcs.takeoff(20)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        const Text(
          'GUIDED TARGETING / REQUIRES ARM',
          style: TextStyle(
            fontFamily: 'Google Sans',
            fontSize: 9,
            color: SGTColors.textMuted,
            letterSpacing: 1.0,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        _ActionChip(
          label: 'SWITCH MODE -> GUIDED',
          enabled: !_busy && gcs.serverReachable,
          onTap: () => _run(() => gcs.setMode('GUIDED')),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _NumberField(
                controller: _altController,
                suffix: 'M',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: _ActionChip(
                label: 'COMMAND ALTITUDE',
                enabled: !_busy && gcs.serverReachable && gcs.armed,
                onTap: () {
                  final alt = double.tryParse(_altController.text);
                  if (alt == null) return;
                  _run(() => gcs.goToAltitude(alt));
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _NumberField(
                controller: _headingController,
                suffix: 'DEG',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: _ActionChip(
                label: 'YAW TO HEADING',
                enabled: !_busy && gcs.serverReachable && gcs.armed,
                onTap: () {
                  final hdg = double.tryParse(_headingController.text);
                  if (hdg == null) return;
                  _run(() => gcs.yawTo(hdg));
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        const Text(
          'MOTOR TEST / PROPS OFF',
          style: TextStyle(
            fontFamily: 'Google Sans',
            fontSize: 9,
            color: SGTColors.danger,
            letterSpacing: 1.0,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        if (!gcs.motorTestEnabled)
          Text(
            'MOTOR TEST DISABLED SERVER-SIDE',
            style: const TextStyle(
              fontFamily: 'Google Sans',
              fontSize: 9,
              color: SGTColors.textMuted,
              letterSpacing: 0.5,
            ),
          )
        else ...[
          Row(
            children: [
              Expanded(
                child: _NumberField(
                  controller: _motorController,
                  suffix: '# (0=ALL)',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _NumberField(
                  controller: _throttleController,
                  suffix: '%',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _ActionChip(
            label: 'RUN MOTOR TEST (2S)',
            enabled: !_busy && gcs.serverReachable,
            onTap: () {
              final motor = int.tryParse(_motorController.text) ?? 0;
              final pct = double.tryParse(_throttleController.text) ?? 8;
              if (motor < 0 || motor > gcs.motorCount) return;
              if (pct <= 0 || pct > 100) return;
              _run(() => gcs.motorTest(
                    motor: motor,
                    throttlePct: pct,
                    seconds: 2,
                  ));
            },
          ),
        ],
      ],
    );
  }
}

class _TelemetryGrid extends StatelessWidget {
  final GcsClientProvider gcs;
  const _TelemetryGrid({required this.gcs});

  @override
  Widget build(BuildContext context) {
    final tiles = [
      _Tile('MODE', gcs.mode ?? 'NONE'),
      _Tile(
        'ARM STATE',
        gcs.armed ? 'ARMED' : 'DISARMED',
        valueColor: gcs.armed ? SGTColors.danger : SGTColors.textPrimary,
      ),
      _Tile(
        'ALT AGL',
        gcs.relAltitude != null
            ? '${gcs.relAltitude!.toStringAsFixed(1)} M'
            : 'NONE',
      ),
      _Tile(
        'GROUND SPD',
        gcs.groundspeed != null
            ? '${gcs.groundspeed!.toStringAsFixed(1)} M/S'
            : 'NONE',
      ),
      _Tile(
        'BATTERY',
        gcs.voltage != null
            ? '${gcs.voltage!.toStringAsFixed(1)} V'
            : 'NONE',
      ),
      _Tile(
        'SATS / HDOP',
        gcs.satellites != null
            ? '${gcs.satellites} / ${gcs.hdop?.toStringAsFixed(1) ?? "NONE"}'
            : 'NONE',
      ),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: tiles.map((t) => SizedBox(width: 105, child: t)).toList(),
    );
  }
}

class _Tile extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _Tile(this.label, this.value, {this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: SGTColors.surfaceRaised,
        border: Border.all(color: SGTColors.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Google Sans',
              fontSize: 8,
              color: SGTColors.textMuted,
              letterSpacing: 0.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Google Sans',
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: valueColor ?? SGTColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkHealthRow extends StatelessWidget {
  final GcsClientProvider gcs;
  const _LinkHealthRow({required this.gcs});

  @override
  Widget build(BuildContext context) {
    String fmt(double v) => v.toStringAsFixed(0);
    return Text(
      'MSGS: ${gcs.serverReachable ? fmt(gcs.msgRate) : "0"}/S   '
      'HB: ${gcs.serverReachable ? fmt(gcs.hbRate) : "0"}/S   '
      'DROP: ${gcs.badRate.toStringAsFixed(0)}/S   '
      'RTT: ${gcs.ackMs != null ? "${gcs.ackMs!.toStringAsFixed(0)} MS" : "NONE"}',
      style: const TextStyle(
        fontFamily: 'Google Sans',
        fontSize: 9,
        color: SGTColors.textMuted,
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  final String label;
  final bool danger;
  final bool busy;
  final VoidCallback onTap;

  const _ModeChip({
    required this.label,
    this.danger = false,
    required this.busy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = danger ? SGTColors.danger : SGTColors.textPrimary;
    final borderColor = danger ? SGTColors.textPrimary : SGTColors.border;

    return GestureDetector(
      onTap: busy ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: SGTColors.surfaceRaised,
          border: Border.all(color: borderColor.withOpacity(busy ? 0.3 : 1), width: 1),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Google Sans',
            fontSize: 9,
            letterSpacing: 0.8,
            fontWeight: FontWeight.w500,
            color: color.withOpacity(busy ? 0.3 : 1),
          ),
        ),
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  const _ActionChip({
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enabled ? SGTColors.surfaceRaised : SGTColors.surface,
          border: Border.all(
            color: enabled ? SGTColors.textPrimary : SGTColors.border,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Google Sans',
            fontSize: 9,
            letterSpacing: 0.8,
            fontWeight: FontWeight.w500,
            color: enabled ? SGTColors.textPrimary : SGTColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  final TextEditingController controller;
  final String suffix;

  const _NumberField({required this.controller, required this.suffix});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: SGTColors.surface,
        border: Border.all(color: SGTColors.border, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              style: const TextStyle(
                fontFamily: 'Google Sans',
                fontSize: 12,
                color: SGTColors.textPrimary,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 6),
              ),
            ),
          ),
          Text(
            suffix,
            style: const TextStyle(
              fontFamily: 'Google Sans',
              fontSize: 10,
              color: SGTColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}