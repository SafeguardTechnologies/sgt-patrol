import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/theme.dart';
import '../providers/drone_provider.dart';
import '../widgets/gcs_control_panel.dart';
import 'login_screen.dart';
import '../providers/gcs_client_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<OperatorSession>();
    final drone = context.watch<DroneProvider>();
    final gcs = context.watch<GcsClientProvider>();

    return Scaffold(
      backgroundColor: SGTColors.navyDeep,
      appBar: AppBar(
        backgroundColor: SGTColors.navyDeep,
        elevation: 0,
        titleSpacing: 20,
        title: const Text(
          'SYSTEM CONFIGURATION',
          style: TextStyle(
            fontFamily: 'Google Sans',
            fontSize: 12,
            fontWeight: FontWeight.w500,
            letterSpacing: 1.5,
            color: SGTColors.textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
        children: [
          const _SectionLabel('0.1 OPERATOR PROFILE'),
          _SettingsCard(
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: SGTColors.surfaceRaised,
                    border: Border.all(
                      color: SGTColors.border,
                      width: 1,
                    ),
                  ),
                  child: const Icon(
                    Icons.person_outline,
                    size: 20,
                    color: SGTColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (session.operatorName ?? 'UNKNOWN OPERATOR').toUpperCase(),
                        style: const TextStyle(
                          fontFamily: 'Google Sans',
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.6,
                          color: SGTColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'ID: ${session.operatorId?.toUpperCase() ?? "NONE"}',
                        style: const TextStyle(
                          fontFamily: 'Google Sans',
                          fontSize: 9,
                          color: SGTColors.textMuted,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
                const _StatusDot(),
              ],
            ),
          ),

          const SizedBox(height: 20),

          const _SectionLabel('0.2 AIRCRAFT TELEMETRY'),
          _SettingsCard(
            child: Column(
              children: [
                const _InfoRow(
                  icon: Icons.flight_outlined,
                  label: 'AIRCRAFT DESIGNATION',
                  value: 'ARGUS-01',
                ),
                const SizedBox(height: 12),
                const _InfoRow(
                  icon: Icons.qr_code_2_outlined,
                  label: 'SERIAL IDENTIFIER',
                  value: 'SGT-ARGUS001',
                ),
                const SizedBox(height: 12),
                _InfoRow(
                  icon: Icons.link_outlined,
                  label: 'MAVLINK STATUS',
                  value: gcs.isConnected ? 'ONLINE' : 'DISCONNECTED',
                  valueColor: gcs.isConnected ? SGTColors.textPrimary : SGTColors.danger,
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          const _SectionLabel('0.3 CORE PLATFORM'),
          _SettingsCard(
            child: Column(
              children: [
                const _InfoRow(
                  icon: Icons.security_outlined,
                  label: 'OPERATING SYSTEM',
                  value: 'SAFEGUARD OS / SECURE',
                ),
                const SizedBox(height: 12),
                _InfoRow(
                  icon: Icons.shield_outlined,
                  label: 'SYSTEM HEALTH',
                  value: gcs.isConnected ? 'OPTIMAL' : 'CHECK HARDWARE LINK',
                  valueColor: gcs.isConnected ? SGTColors.textPrimary : SGTColors.danger,
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          const _SectionLabel('0.4 GCS OVERRIDE BUS'),
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: SGTColors.surfaceRaised,
              border: Border.all(color: SGTColors.textPrimary, width: 1),
            ),
            child: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, size: 16, color: SGTColors.danger),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'DIRECT HARDWARE ACCESS: Commands act on aircraft via gcs_web.py.',
                    style: TextStyle(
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
          _SettingsCard(
            child: const GcsControlPanel(),
          ),

          const SizedBox(height: 24),

          GestureDetector(
            onTap: () => _confirmSignOut(context),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: SGTColors.surfaceRaised,
                border: Border.all(
                  color: SGTColors.textPrimary,
                  width: 1,
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.logout, size: 15, color: SGTColors.danger),
                  SizedBox(width: 8),
                  Text(
                    'TERMINATE OPERATOR SESSION',
                    style: TextStyle(
                      fontFamily: 'Google Sans',
                      fontSize: 9,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1.0,
                      color: SGTColors.danger,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          const Center(
            child: Text(
              'SAFEGUARD TECHNOLOGIES / ARGUS SYSTEMS CORE',
              style: TextStyle(
                fontFamily: 'Google Sans',
                fontSize: 8,
                letterSpacing: 1.0,
                color: SGTColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: SGTColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: SGTColors.border, width: 1),
        ),
        title: const Text(
          'TERMINATE OPERATOR SESSION?',
          style: TextStyle(
            fontFamily: 'Google Sans',
            color: SGTColors.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            letterSpacing: 1.0,
          ),
        ),
        content: const Text(
          'Operator credentials will be cleared. Re-authentication will be required to command ARGUS assets.',
          style: TextStyle(
            fontFamily: 'Google Sans',
            color: SGTColors.textSecondary,
            fontSize: 11,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('CANCEL', style: TextStyle(fontFamily: 'Google Sans', color: SGTColors.textMuted, fontSize: 10)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('SIGN OUT', style: TextStyle(fontFamily: 'Google Sans', color: SGTColors.danger, fontSize: 10, fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      context.read<OperatorSession>().signOut();
    }
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'Google Sans',
          fontSize: 8,
          fontWeight: FontWeight.w500,
          letterSpacing: 1.2,
          color: SGTColors.textMuted,
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final Widget child;

  const _SettingsCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SGTColors.surface,
        border: Border.all(
          color: SGTColors.border,
          width: 1,
        ),
      ),
      child: child,
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: SGTColors.textMuted),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: 'Google Sans',
              fontSize: 9,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.6,
              color: SGTColors.textMuted,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Google Sans',
            fontSize: 10,
            fontWeight: FontWeight.w400,
            letterSpacing: 0.4,
            color: valueColor ?? SGTColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 5,
      height: 5,
      decoration: const BoxDecoration(
        color: SGTColors.textPrimary,
        shape: BoxShape.circle,
      ),
    );
  }
}