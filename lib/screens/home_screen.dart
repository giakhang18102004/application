import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/firebase_service.dart';
import '../models/device_state.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0F0C29), Color(0xFF302B63), Color(0xFF24243E)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Consumer<FirebaseService>(
            builder: (context, service, _) {
              return _buildBody(context, service);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, FirebaseService service) {
    final state = service.state;
    return CustomScrollView(
      slivers: [
        _buildAppBar(state),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              const SizedBox(height: 8),
              if (state.overheat) _buildOverheatBanner(state.temperature),
              _buildSectionTitle('⚡ ĐIỀU KHIỂN RELAY'),
              const SizedBox(height: 12),
              _buildRelayControls(context, service, state),
              const SizedBox(height: 8),
              if (!state.overheat) _buildQuickActions(context, service),
              const SizedBox(height: 20),
              _buildSectionTitle('📊 DỮ LIỆU CẢM BIẾN'),
              const SizedBox(height: 12),
              _buildSensorRow(state),
              const SizedBox(height: 24),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildOverheatBanner(double temp) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [Color(0xFF7F0000), Color(0xFFCC0000)],
        ),
        border: Border.all(color: const Color(0xFFFF4757), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF4757).withValues(alpha: 0.4),
            blurRadius: 16,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        children: [
          const Text('🔥', style: TextStyle(fontSize: 28)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CẢNH BÁO QUÁ NHIỆT!',
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: Colors.white,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Nhiệt độ ${temp.toStringAsFixed(1)}°C — Relay bị khoá tự động.\nRelay sẽ mở lại khi nhiệt độ ≤ 42°C.',
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    color: Colors.white70,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  SliverAppBar _buildAppBar(DeviceState state) {
    return SliverAppBar(
      backgroundColor: Colors.transparent,
      expandedHeight: 100,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
        title: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Smart Home Control',
              style: GoogleFonts.outfit(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: state.online ? const Color(0xFF00FF87) : Colors.red,
                    boxShadow: [
                      BoxShadow(
                        color: state.online
                            ? const Color(0xFF00FF87).withValues(alpha: 0.5)
                            : Colors.red.withValues(alpha: 0.5),
                        blurRadius: 6,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  state.online ? 'ESP32 Online' : 'ESP32 Offline',
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    color: state.online
                        ? const Color(0xFF00FF87)
                        : Colors.redAccent,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.outfit(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: Colors.white54,
        letterSpacing: 1.5,
      ),
    );
  }

  Widget _buildRelayControls(
    BuildContext context,
    FirebaseService service,
    DeviceState state,
  ) {
    final relayConfigs = [
      {'key': 'relay1', 'icon': '💡', 'name': 'Relay 1'},
      {'key': 'relay2', 'icon': '🔌', 'name': 'Relay 2'},
      {'key': 'relay3', 'icon': '🌀', 'name': 'Relay 3'},
      {'key': 'relay4', 'icon': '🔥', 'name': 'Relay 4'},
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final crossAxisCount = width >= 1200
            ? 4
            : width >= 800
            ? 3
            : width >= 480
            ? 2
            : 1;
        final mainAxisExtent = width >= 1200
            ? 150.0
            : width >= 800
            ? 145.0
            : 140.0;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisExtent: mainAxisExtent,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: 4,
          itemBuilder: (context, i) {
            final cfg = relayConfigs[i];
            final key = cfg['key']!;
            final isOn = state.relays[key] ?? false;
            return _RelayCard(
              icon: cfg['icon']!,
              name: cfg['name']!,
              isOn: isOn,
              locked: state.overheat,
              onToggle: state.overheat
                  ? null
                  : (val) => service.toggleRelay(key, val),
            );
          },
        );
      },
    );
  }

  Widget _buildQuickActions(BuildContext context, FirebaseService service) {
    return Row(
      children: [
        Expanded(
          child: _ActionButton(
            label: 'Tắt tất cả',
            icon: Icons.power_settings_new,
            color: const Color(0xFFFF4757),
            onTap: service.allOff,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionButton(
            label: 'Bật tất cả',
            icon: Icons.wb_sunny,
            color: const Color(0xFFFFBE00),
            onTap: service.allOn,
          ),
        ),
      ],
    );
  }

  Widget _buildSensorRow(DeviceState state) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _SensorCard(
                icon: '🌡️',
                label: 'Nhiệt độ',
                value: '${state.temperature.toStringAsFixed(1)}°C',
                color: const Color(0xFFFF6B6B),
                progress: state.temperature / 60,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SensorCard(
                icon: '💧',
                label: 'Độ ẩm',
                value: '${state.humidity.toStringAsFixed(1)}%',
                color: const Color(0xFF74B9FF),
                progress: state.humidity / 100,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _SensorCard(
          icon: '☀️',
          label: 'Ánh sáng',
          value: '${state.lightPercent}%  (RAW: ${state.lightRaw})',
          color: const Color(0xFFFDCB6E),
          progress: state.lightPercent / 100,
          isWide: true,
        ),
      ],
    );
  }
}

// ─────────────── Relay Card ───────────────
class _RelayCard extends StatelessWidget {
  final String icon;
  final String name;
  final bool isOn;
  final bool locked;
  final ValueChanged<bool>? onToggle;

  const _RelayCard({
    required this.icon,
    required this.name,
    required this.isOn,
    this.locked = false,
    this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: locked
            ? LinearGradient(
                colors: [
                  Colors.grey.withValues(alpha: 0.15),
                  Colors.grey.withValues(alpha: 0.08),
                ],
              )
            : isOn
            ? const LinearGradient(
                colors: [Color(0xFF6C63FF), Color(0xFF3B3DA6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : LinearGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.08),
                  Colors.white.withValues(alpha: 0.04),
                ],
              ),
        border: Border.all(
          color: locked
              ? Colors.red.withValues(alpha: 0.4)
              : isOn
              ? const Color(0xFF6C63FF)
              : Colors.white.withValues(alpha: 0.12),
          width: 1.5,
        ),
        boxShadow: (!locked && isOn)
            ? [
                BoxShadow(
                  color: const Color(0xFF6C63FF).withValues(alpha: 0.4),
                  blurRadius: 20,
                  spreadRadius: 1,
                ),
              ]
            : [],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: locked ? null : () => onToggle?.call(!isOn),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      locked ? '🔒' : icon,
                      style: const TextStyle(fontSize: 26),
                    ),
                    Switch.adaptive(
                      value: isOn && !locked,
                      onChanged: locked ? null : onToggle,
                      activeThumbColor: Colors.white,
                      activeTrackColor: const Color(0xFF00D2FF),
                      inactiveThumbColor: Colors.white38,
                      inactiveTrackColor: Colors.white12,
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  name,
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: locked ? Colors.white38 : Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  locked
                      ? 'Bị khoá (quá nhiệt)'
                      : (isOn ? 'Đang bật' : 'Đã tắt'),
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    color: locked
                        ? Colors.redAccent.withValues(alpha: 0.8)
                        : isOn
                        ? const Color(0xFF00D2FF)
                        : Colors.white38,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────── Sensor Card ───────────────
class _SensorCard extends StatelessWidget {
  final String icon;
  final String label;
  final String value;
  final Color color;
  final double progress;
  final bool isWide;

  const _SensorCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.progress,
    this.isWide = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withValues(alpha: 0.07),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 30)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    color: Colors.white54,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: GoogleFonts.outfit(
                    fontSize: isWide ? 16 : 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    backgroundColor: Colors.white12,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                    minHeight: 4,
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

// ─────────────── Action Button ───────────────
class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.4)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.outfit(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
