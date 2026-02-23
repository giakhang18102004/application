class DeviceState {
  final Map<String, bool> relays;
  final double temperature;
  final double humidity;
  final int lightRaw;
  final int lightPercent;
  final bool online;
  final bool overheat;

  const DeviceState({
    this.relays = const {
      'relay1': false,
      'relay2': false,
      'relay3': false,
      'relay4': false,
    },
    this.temperature = 0.0,
    this.humidity = 0.0,
    this.lightRaw = 0,
    this.lightPercent = 0,
    this.online = false,
    this.overheat = false,
  });

  DeviceState copyWith({
    Map<String, bool>? relays,
    double? temperature,
    double? humidity,
    int? lightRaw,
    int? lightPercent,
    bool? online,
    bool? overheat,
  }) {
    return DeviceState(
      relays: relays ?? this.relays,
      temperature: temperature ?? this.temperature,
      humidity: humidity ?? this.humidity,
      lightRaw: lightRaw ?? this.lightRaw,
      lightPercent: lightPercent ?? this.lightPercent,
      online: online ?? this.online,
      overheat: overheat ?? this.overheat,
    );
  }
}
